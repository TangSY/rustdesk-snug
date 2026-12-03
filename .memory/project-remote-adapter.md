# RustDesk 适配

macOS 通过 `Sources/Remotes/RustDesk` 对接原版 RustDesk。Logic 验证会话和捕获信号，System 查询授权桌面会话、核验本机进程以及读取捕获日志。应用入口在 `Sources/RustDeskSnug/App/Remotes.swift`。

捕获屏未知时暂停需要屏幕归属的操作。手势范围、取证步骤、已验证版本见 [RustDesk 适配说明](../docs/remotes/rustdesk.md)。

Windows 10 2004+ / Windows 11 x64 伴侣开发版要求两端支持 Snug 视口协议 v1，当前补丁基于 RustDesk 1.5.3。画布尺寸通过本机命名管道交给伴侣，由 IddCx 虚拟显示器驱动应用，伴侣等 Windows 活动模式与目标吻合后开放移入窗口。见 [Windows 构建与验收](../windows/README.md)和 [视口补丁](../windows/rustdesk/README.md)。
