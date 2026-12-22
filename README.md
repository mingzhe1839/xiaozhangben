# 小账本（XiaoZhangBen）

[![License: GPL-3.0-or-later](https://img.shields.io/badge/License-GPLv3%2B-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B.svg)](https://flutter.dev/)
[![Upstream](https://img.shields.io/badge/Based%20on-Veri%20Fin%201.20.17-6366F1.svg)](https://github.com/LumiDesk/verifin)

> Personal Android ledger fork of [Veri Fin](https://github.com/LumiDesk/verifin) `1.20.17`, adding conditional daily reminders, a home packing checklist, and smoother WebDAV-only auto-backup.

基于开源记账应用 [Veri Fin](https://github.com/LumiDesk/verifin) `1.20.17+187` 定制的个人 Android 记账分支（遵循 **GPL-3.0-or-later**），包名 `top.talyra42.verifin.online`，可与官方原版并存安装。

## 相对上游的主要改造

- **独立身份与并存安装**：包名 `top.talyra42.verifin.online`，应用名「小账本」，默认关闭自动更新检查（`UPDATE_CHECK=false`）。
- **「今天没记账才提醒」**：在每日记账提醒中新增条件开关，采用**滚动 7 天一次性提醒**方案（即使多日不打开应用也不会断链），并在记账、删除当天账目、周期补记完成后实时重排。
- **首页出行清单（Packing Checklist）**：支持逻辑日自动重置、拖拽排序、清空后保持空列表；备份导出保持与上游一致的 `version: 4`（清单作为可选扩展键保存，兼容导入旧版 `version: 5`）。
- **仅 WebDAV 自动备份体验修复**：不配置本地备份目录时只要开启 WebDAV 自动上传即可配置自动备份频率与保留份数；编辑对话框支持即时启用「测试连接」并在明文 HTTP 测试前进行安全确认。
- **构建与体积优化**：支持 `--split-per-abi` 仅打包 `arm64-v8a`（剔除约 18 MB 无关 ABI 原生库）；移除仓库内硬编码本机代理，Android Lint 跳过改为显式 `-PskipAndroidLint=true`。

> 完整配置指南见 [`deliverables/安装与配置说明.md`](deliverables/%E5%AE%89%E8%A3%85%E4%B8%8E%E9%85%8D%E7%BD%AE%E8%AF%B4%E6%98%8E.md)；上游变更说明见 [`online/FORK_NOTES.md`](online/FORK_NOTES.md)。

## 快速开始（构建与测试）

```powershell
cd online
flutter pub get
flutter analyze --no-pub
flutter test --no-pub

# 打包仅 arm64-v8a 的 Release APK（不要加 --no-pub）
dart run scripts/build_apk.dart
```

> 说明：发布签名 keystore、本地 `local.properties` 及 Gradle 代理请自行在本地配置（详见 `online/android/app/build.gradle.kts`），切勿提交至版本库。

## 开源协议与致谢

- 上游项目：[LumiDesk/verifin](https://github.com/LumiDesk/verifin)（`1.20.17` / commit `ef38742b02bc9ad7818cc3f9f1d0f0fc15fbe7c5`）
- 本分支同样遵循 [GNU GPL v3.0 or later](LICENSE) 开源协议。
