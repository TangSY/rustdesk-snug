# macOS 被控端验收

在被控 Mac 与手机或安卓模拟器上测试原版 RustDesk。Windows 实机测试按 [Windows 验收](../windows/README.md#windows-验收)执行。每次验收记下两端版本、当前显示器和结果。工具用法见 [实验台](../cli/lab/README.md)，已有记录见 [RustDesk 适配](remotes/rustdesk.md#153-联调)。

## 准备

1. 在 Mac 安装原版 RustDesk，启动 rustdesk-snug 开发版，授予辅助功能权限，启用一块测试手机屏。要测试截图时另行开启截图与录屏权限。
2. 控制端可用手机，使用安卓模拟器时先运行 `rustdesk-snug dev lab emu setup`。用 `rustdesk-snug dev lab emu install <apk>` 安装原版 RustDesk。需要配自建中继时，在模拟器内输入授权用于测试的配置。
3. 可用 `rustdesk-snug dev lab events --user-data 100` 记录已核验的会话进程发来的输入样本。终端需要辅助功能或输入监控权限。手势会移动 Mac 的真实鼠标。

## 验证

| 场景 | 核对内容 |
| :--- | :--- |
| 连接和批准 | 批准前计数为零，批准后自动建立已启用的虚拟屏 |
| 选屏 | RustDesk 工具栏能选择新屏，`rustdesk-snug dev remote-check rustdesk` 识别对应的捕获屏 |
| 资源库 | 依次打开两个测试窗口，切换后原窗口归位。启用手势并选择触屏模式时，资源库中单指可滚动 |
| 截图 | 使用无敏感内容的测试窗口。截取、裁剪后核对本机剪贴板，切出虚拟屏时未完成的截图不应覆盖剪贴板 |
| 重连与断开 | 等待期内重连保留同一块屏。彻底断开后窗口归位，按会话创建的屏被移除 |

用 `rustdesk-snug dev lab emu shot <名称>` 复核控制端画面。出现黑屏时，可以停止项目模拟器，再用 `rustdesk-snug dev lab emu boot --software` 对照。Mac 端用 `rustdesk-snug dev lab screens` 复核显示器，用 `~/Library/Logs/rustdesk-snug.log` 复核会话和窗口恢复。
