# 小账本（xiaozhangben）项目规范

本文件用于根目录下的维护与协作约定；具体 Flutter 业务代码、数据库 Schema 与单测细节，请以 [`online/AGENTS.md`](online/AGENTS.md) 为准。

## 核心规则

1. **目录保持纯 ASCII（`xiaozhangben`）**：Windows 下 Android SDK / NDK / Gradle 对非 ASCII 中文路径兼容性差，禁止把目录改成包含中文字符的路径。
2. **禁止明文密码与个人基础设施入库**：WebDAV 地址/密码、VPS IP、AI API Key 与本机代理配置绝不能写入源码或跟踪文档。
3. **保护 `GeneratedPluginRegistrant.java`**：完整路径为 `online/android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`。任何清理操作都必须跳过该文件；构建 Release 包时避免传入 `--no-pub` 以便 Flutter 自动按 Release 模式维护该文件。
4. **验证方式**：修改 Dart/Android 代码后，必须在 `online/` 内执行 `flutter analyze --no-pub` 与 `flutter test --no-pub`。
5. **UTF-8 无 BOM**：编辑文档或代码时严格保持 UTF-8 无 BOM。
