# 小账本 — 改造说明

本目录是 [Veri Fin](https://github.com/LumiDesk/verifin) 的本地改造分支，仅用于个人自用。

- 上游版本：Veri Fin `1.20.17`（`pubspec.yaml` 中 `1.20.17+187`）
- 上游提交：`ef38742b02bc9ad7818cc3f9f1d0f0fc15fbe7c5`
- 许可证：GNU GPL v3.0 or later（见 `LICENSE`），本分支同样遵循 GPL-3.0-or-later

## 改了什么

1. **独立包名**
   - `applicationId` 改为 `top.talyra42.verifin.online`，与官方 Veri Fin 使用不同包名，
     可与官方版并存安装，数据互相隔离。
   - `MainActivity.kt` 的 Kotlin package 仍为 `top.talyra42.verifin`（历史原因，不影响包名）。

2. **桌面名称**
   - `android:label` 由 `VeriFin` 改为 `小账本`。

3. **「今天没记账才提醒」**
   - 开启「每日提醒」后多出一个开关：当天已经记过一笔就不再提醒。
   - 闹钟从「系统重复闹钟」改成「一次性闹钟」，每次应用活跃时重新评估并排下一次。

4. **首页出行清单**
   - 作为可配置的普通首页卡片，支持增删条目、按逻辑日（默认凌晨 4 点切换）标记完成、
     整天重置。不置顶，不实现桌面小组件。
   - 备份 schema 升级到 v5，清单配置随备份导入导出；旧版备份导入时初始化默认清单。

5. **构建期关闭应用内检查更新**
   - 构建命令传 `--dart-define=UPDATE_CHECK=false`，设置页不再显示"检查更新"入口。

## 保留的能力

支出 / 收入 / 转账、多账本、多账户与多币种、分类与标签、预算、周期记账、退款、
图片附件、统计看板、首页小组件、快捷磁贴、本地提醒、应用锁（PIN / 指纹）、
本地加密备份与恢复、CSV / 账单导入导出、AI 记账与查询、WebDAV 备份与恢复。

## 构建

环境：Flutter 3.47.x、JDK 21、Android SDK 36、NDK 28.2.13676358、CMake 3.22.1。

```bash
flutter pub get
flutter build apk --release --flavor github \
  --target-platform android-arm64 \
  --dart-define=UPDATE_CHECK=false
```

产物：`build/app/outputs/flutter-apk/app-github-release.apk`

## 签名

`android/app/verifin-release.jks` 来自上游仓库（上游公开的发布签名），
本分支未替换、未重新生成。因此构建出的 APK 与官方 Veri Fin 使用同一签名，
但因包名不同，两者可并存安装，互不覆盖。
