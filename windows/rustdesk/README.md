# Windows 被控端的 RustDesk 视口协商

适配版 RustDesk 将控制端画布尺寸传给 Windows 伴侣，用于创建和调整虚拟屏。自动建屏要求控制端和 Windows 被控端均支持 Snug 视口协议 v1。协商依据是协议能力，RustDesk 应用版本号不参与判断。被控端的 [系统要求](../README.md#系统要求)与 [实机验收](../README.md#windows-验收)见伴侣指南。

## 应用补丁与构建

`viewport-1.5.3.patch` 的构建基线为 RustDesk `1.5.3`，对应提交 `95cca3f661f635b3cc85c04935fe8d96d8f432ef`。在该提交的干净源码目录运行：

```bash
git apply --check /path/to/rustdesk-snug/windows/rustdesk/viewport-1.5.3.patch
git apply /path/to/rustdesk-snug/windows/rustdesk/viewport-1.5.3.patch
flutter_rust_bridge_codegen --rust-input src/flutter_ffi.rs --dart-output flutter/lib/generated_bridge.dart --c-output flutter/macos/Runner/bridge_generated.h
cp flutter/macos/Runner/bridge_generated.h flutter/ios/Runner/bridge_generated.h
```

按 RustDesk 的 `.github/workflows/bridge.yml` 准备对应版本的生成工具，再走其 Windows、Android 或 iOS 构建流程。RustDesk 改动随 RustDesk 的许可证交付。

画布尺寸的回归测试位于 RustDesk 的 `flutter/test/snug_viewport_test.dart`，可在其 `flutter` 目录运行 `flutter test test/snug_viewport_test.dart`。

## 协商与本机查询

手机和桌面控制端在收到第一帧后开始上报，手机转向或桌面远程窗口缩放后发送新尺寸，并定期刷新。手机端按远程画布的布局取尺寸，软键盘显示期间沿用打开前的尺寸。只在对端声明 `snug_viewport_version: 1` 时发送。Windows 被控端只在获准控制的桌面会话中接收。多个桌面会话并存、会话断开或超时后，本机 IPC 返回空。伴侣通过 Windows 显示拓扑确认虚拟屏尺寸。控制端仍在 RustDesk 工具栏选屏，手机实际出画以端到端验收为准。报文包含画布宽高，省略设备型号、账号和屏幕内容。

Windows 伴侣通过独立的本机命名管道 `\\.\pipe\RustDesk\query_snug_viewport` 发起 `SnugViewport` 只读查询。被控端只接受来自同一桌面会话的连接，每次连接处理一条查询。响应的 `c` 为 `null` 或 `{"session":74,"width":1080,"height":2160}`。
