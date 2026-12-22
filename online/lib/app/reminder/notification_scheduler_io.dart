import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'reminder_settings.dart';
import '../logging/app_logger.dart';
import '../../l10n/app_localizations.dart';

/// 移动平台的本地通知实现（`flutter_local_notifications` + `timezone`）。
/// 每日在用户设定时刻发一条记账提醒。**用精确闹钟**（`exactAllowWhileIdle`）：
/// inexact 调度在 Doze / 国产 ROM 后台限制下常被系统无限推迟、根本不显示，是历史上
/// 「设了提醒却收不到」的根因；精确闹钟在休眠下也能准时触发。无精确权限时回退 inexact。
class NotificationScheduler {
  NotificationScheduler({this.logger});

  static const int _reminderId = 1001;
  static const int _rollingDays = 7;
  static const int _testId = 1002;
  static const String _channelId = 'verifin_daily_reminder';
  static const String _channelName = '记账提醒';
  static const String _channelDescription = '每日记账提醒通知';

  final AppLogger? logger;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _timezoneReady = false;

  bool get supported => Platform.isAndroid || Platform.isIOS;

  Future<void> init() async {
    if (_initialized || !supported) {
      return;
    }
    await _ensureTimezone();
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
      ),
    );
    _initialized = true;
  }

  Future<void> _ensureTimezone() async {
    if (_timezoneReady) {
      return;
    }
    tz_data.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
      // 只有成功解析到本地时区才算就绪；否则保持未就绪以便下次 apply 重试。
      // 若在此把 _timezoneReady 置真，早期通道未就绪等瞬时失败会让 tz.local
      // 永久停在 UTC，导致提醒按 UTC 时刻触发（如 UTC+8 的 21:00 变成次日 05:00）。
      _timezoneReady = true;
    } catch (error) {
      logger?.warning('获取本地时区失败，本次回退 UTC: $error', source: 'reminder');
    }
  }

  Future<bool> requestPermission() async {
    if (!supported) {
      return false;
    }
    await init();
    try {
      if (Platform.isAndroid) {
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await android?.requestNotificationsPermission();
        // 精确闹钟权限：Android 12 需用户在系统页授权；13+ 用 USE_EXACT_ALARM
        // 自动授予。失败/被拒不阻断——apply 会回退到 inexact 调度。
        try {
          await android?.requestExactAlarmsPermission();
        } catch (error) {
          logger?.warning('请求精确闹钟权限失败，回退非精确调度: $error', source: 'reminder');
        }
        return granted ?? true;
      }
      if (Platform.isIOS) {
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? false;
      }
    } catch (error) {
      logger?.warning('请求通知权限失败: $error', source: 'reminder');
      return false;
    }
    return false;
  }

  /// 按配置排下一次提醒。
  ///
  /// [hasEntryToday] 只在 [ReminderSettings.onlyWhenNoEntry] 为真时生效：
  /// 当天已有记录就不再提醒，直接把下一次排到明天。
  Future<void> apply(
    ReminderSettings settings, {
    AppLocalizations? l10n,
    bool hasEntryToday = false,
  }) async {
    if (!supported) {
      return;
    }
    await init();
    await cancel();
    if (!settings.enabled) {
      return;
    }
    final skipToday = settings.onlyWhenNoEntry && hasEntryToday;
    final details = _details(l10n);
    if (!settings.onlyWhenNoEntry) {
      // 情形一：固定每日提醒 —— 用重复闹钟（matchDateTimeComponents.time），
      // 由系统自己每天触发，不依赖应用存活。
      final scheduled = _nextInstanceOf(
        settings.hour,
        settings.minute,
        skipToday: false,
      );
      final ok = await _schedule(
        id: _reminderId,
        when: scheduled,
        details: details,
        l10n: l10n,
        mode: AndroidScheduleMode.exactAllowWhileIdle,
        repeating: true,
      );
      if (!ok) {
        await _schedule(
          id: _reminderId,
          when: scheduled,
          details: details,
          l10n: l10n,
          mode: AndroidScheduleMode.inexactAllowWhileIdle,
          repeating: true,
        );
      }
      return;
    }
    // 情形二：仅「今天没记账才提醒」—— 滚动排布未来 7 个独立日历日的一次性闹钟，
    // 避免用户连续多日不打开应用导致提醒在首日触发后永久中断。
    final dates = rollingOneShotDates(
      now: tz.TZDateTime.now(tz.local),
      hour: settings.hour,
      minute: settings.minute,
      skipToday: skipToday,
      days: _rollingDays,
    );
    for (var i = 0; i < dates.length; i++) {
      final id = _reminderId + i;
      final ok = await _schedule(
        id: id,
        when: dates[i],
        details: details,
        l10n: l10n,
        mode: AndroidScheduleMode.exactAllowWhileIdle,
        repeating: false,
      );
      if (!ok) {
        await _schedule(
          id: id,
          when: dates[i],
          details: details,
          l10n: l10n,
          mode: AndroidScheduleMode.inexactAllowWhileIdle,
          repeating: false,
        );
      }
    }
  }

  /// 生成滚动多日的一次性触发时刻（供单测与平台调度共用）。
  static List<tz.TZDateTime> rollingOneShotDates({
    required tz.TZDateTime now,
    required int hour,
    required int minute,
    required bool skipToday,
    int days = _rollingDays,
  }) {
    final startOffset = (!skipToday &&
            tz.TZDateTime(now.location, now.year, now.month, now.day, hour, minute)
                .isAfter(now))
        ? 0
        : 1;
    return List<tz.TZDateTime>.generate(
      days,
      (i) => tz.TZDateTime(
        now.location,
        now.year,
        now.month,
        now.day + startOffset + i,
        hour,
        minute,
      ),
    );
  }

  Future<bool> _schedule({
    required int id,
    required tz.TZDateTime when,
    required NotificationDetails details,
    required AppLocalizations? l10n,
    required AndroidScheduleMode mode,
    required bool repeating,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: l10n?.reminderTitle ?? _channelName,
        body: l10n?.reminderNotifBody ?? '别忘了记录今天的收支～',
        scheduledDate: when,
        notificationDetails: details,
        androidScheduleMode: mode,
        matchDateTimeComponents:
            repeating ? DateTimeComponents.time : null,
      );
      return true;
    } catch (error) {
      logger?.warning('排程记账提醒失败(id=$id, mode=$mode): $error', source: 'reminder');
      return false;
    }
  }

  NotificationDetails _details(AppLocalizations? l10n) => NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      l10n?.reminderTitle ?? _channelName,
      channelDescription: l10n?.reminderChannelDesc ?? _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    ),
    iOS: const DarwinNotificationDetails(),
  );

  /// 立即发一条测试通知：用于让用户当场确认「通知到底能不能显示」，把权限/渠道
  /// 问题与「定时不触发」问题区分开。
  Future<bool> showTest({AppLocalizations? l10n}) async {
    if (!supported) {
      return false;
    }
    try {
      await init();
      await _plugin.show(
        id: _testId,
        title: l10n?.reminderTitle ?? _channelName,
        body: l10n?.reminderTestBody ?? '这是一条测试通知——能看到它就说明通知功能正常。',
        notificationDetails: _details(l10n),
      );
      return true;
    } catch (error) {
      logger?.warning('发送测试通知失败: $error', source: 'reminder');
      return false;
    }
  }

  Future<void> cancel() async {
    if (!supported) {
      return;
    }
    for (var i = 0; i < _rollingDays; i++) {
      try {
        await _plugin.cancel(id: _reminderId + i);
      } catch (error) {
        logger?.warning('取消记账提醒失败(id=${_reminderId + i}): $error', source: 'reminder');
      }
    }
  }

  /// 计算下一次 hour:minute 的本地时区时刻（今天已过则顺延到明天）。
  ///
  /// [skipToday] 为真时表示「今天已经记过账、今天这条不必再响」，即使当前时刻
  /// 仍早于 hour:minute 也直接顺延到明天。
  ///
  /// 顺延按「日历日 +1」构造而非 `add(Duration(days: 1))`——[tz.TZDateTime] 的
  /// 加法同样是绝对 24 小时，跨夏令时切换会把提醒推到次日的 hour±1。
  tz.TZDateTime _nextInstanceOf(int hour, int minute, {bool skipToday = false}) {
    final now = tz.TZDateTime.now(tz.local);
    final scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!skipToday && scheduled.isAfter(now)) {
      return scheduled;
    }
    return tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day + 1,
      hour,
      minute,
    );
  }
}
