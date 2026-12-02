# RustDesk 适配

`Sources/Remotes/RustDesk` 是当前唯一的适配器。Logic 验证会话和捕获信号，System 查询授权桌面会话、核验本机进程以及读取捕获日志。应用入口在 `Sources/RustDeskSnug/App/Remotes.swift`。

捕获屏未知时暂停需要屏幕归属的操作。手势范围、取证步骤、已验证版本见 [RustDesk 适配说明](../docs/remotes/rustdesk.md)。
