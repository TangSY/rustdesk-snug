# RustDesk 双平台指南

rustdesk-snug 安装在被控端。先按被控端的操作系统选择指南，再确认控制端所需的 RustDesk 版本。

| 被控端 | 使用与兼容性 | 开发与验证 |
| --- | --- | --- |
| macOS 14+ | [原版 RustDesk 使用说明](rustdesk.md) · [已知限制](../limitations.md#macos) | [工作原理](../how-it-works.md) · [端到端测试](../end-to-end.md) · [构建与发布](../development.md) |
| Windows 10 2004+ / Windows 11 x64 开发版 | [组件安装与实机验收](../../windows/README.md) · [已知限制](../limitations.md#windows) | [视口协议与 RustDesk 补丁](../../windows/rustdesk/README.md) · [自动打包与发布](../development.md#自动构建与发布) |

## 维护资料

- [产品与交互约定](../PRODUCT.md)
- [macOS 界面原型与设计令牌](../../design/README.md)
- [macOS 新窗口跟随设计记录](../follow-new-window.md)
- [macOS 安卓模拟器实验台](../../cli/lab/README.md)
- [macOS 应用图标](../../Assets/AppIcon/README.md)

## 适配层边界

macOS 的会话、捕获和输入证据由 `Sources/Remotes/RustDesk` 处理，核心通过适配器接口使用结果。登记入口位于 `Sources/RustDeskSnug/App/Remotes.swift`。运行 `./rustdesk-snug dev check` 可检查依赖边界、目标登记与适配器契约，并运行构建和测试。

Windows 实现在 `windows/`。适配版 RustDesk 通过独立的本机命名管道提供画布尺寸，伴侣使用这一数据调度驱动显示器和窗口。
