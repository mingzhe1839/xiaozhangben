import 'dart:convert';

/// 记账提醒配置：是否开启 + 每日提醒的时分 + 是否只在当天没记账时才提醒。
/// 存 KV（`verifin.reminder.v1`），不进 JSON 备份（设备本地偏好）。
class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.hour = 21,
    this.minute = 0,
    this.onlyWhenNoEntry = false,
  });

  /// 是否开启每日记账提醒。
  final bool enabled;

  /// 提醒时刻（24 小时制）。
  final int hour;
  final int minute;

  /// 只在「当天还没有任何记账」时才提醒。
  ///
  /// 开启后不再使用系统级重复闹钟（`matchDateTimeComponents: time`），改为只排
  /// **下一次**触发；应用每次记账、回前台、改配置时都会重新评估一次：
  /// 今天已有记录 → 取消今天这条、直接排到明天。
  ///
  /// 这个取舍是刻意的：判断「今天记没记账」需要读本地数据库，系统闹钟在应用被杀/
  /// 从未打开时唤醒不了 Dart 代码。所以只在应用活着的时候判断，而「今天记过账」
  /// 这件事必然发生在应用内——那一次就能立刻把当天提醒撤掉。
  final bool onlyWhenNoEntry;

  static const ReminderSettings disabled = ReminderSettings();

  ReminderSettings copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    bool? onlyWhenNoEntry,
  }) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      onlyWhenNoEntry: onlyWhenNoEntry ?? this.onlyWhenNoEntry,
    );
  }

  /// 展示用的 `HH:mm` 文案。
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// 从 [from] 起下一次触发时刻：今天该时刻若已过则顺延到明天。
  ///
  /// 顺延按「日历日 +1」构造而非 `add(Duration(days: 1))`——后者是绝对 24 小时，
  /// 跨夏令时切换会把提醒推到次日的 hour±1，用户设 21:00 却在 20:00/22:00 响。
  DateTime nextFireTime(DateTime from) {
    final candidate = DateTime(from.year, from.month, from.day, hour, minute);
    if (candidate.isAfter(from)) {
      return candidate;
    }
    return DateTime(from.year, from.month, from.day + 1, hour, minute);
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
    'enabled': enabled,
    'hour': hour,
    'minute': minute,
    'onlyWhenNoEntry': onlyWhenNoEntry,
  };

  factory ReminderSettings.fromJson(Map<String, dynamic> json) {
    final rawHour = (json['hour'] as num?)?.toInt() ?? 21;
    final rawMinute = (json['minute'] as num?)?.toInt() ?? 0;
    return ReminderSettings(
      enabled: json['enabled'] as bool? ?? false,
      hour: rawHour.clamp(0, 23),
      minute: rawMinute.clamp(0, 59),
      onlyWhenNoEntry: json['onlyWhenNoEntry'] as bool? ?? false,
    );
  }

  String encode() => jsonEncode(toJson());

  static ReminderSettings decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return disabled;
    }
    try {
      final json = jsonDecode(raw);
      if (json is Map<String, dynamic>) {
        return ReminderSettings.fromJson(json);
      }
    } catch (_) {
      // 解析失败按未开启处理。
    }
    return disabled;
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.hour == hour &&
      other.minute == minute &&
      other.onlyWhenNoEntry == onlyWhenNoEntry;

  @override
  int get hashCode => Object.hash(enabled, hour, minute, onlyWhenNoEntry);
}
