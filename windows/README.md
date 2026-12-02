# Windows 被控端

Windows 11 x64 上的 rustdesk-snug 伴侣。使用经过适配的 RustDesk 控制端和 Windows 被控端。获得桌面控制授权后，控制端上报画布像素尺寸，伴侣按比例创建或调整专属虚拟屏。在 RustDesk 的显示器菜单选这块屏，从 App 资源库把运行中的窗口移入并铺满。手机转向后会重新布局。连接终止或退出伴侣时，伴侣归位所放置的窗口并撤屏。

## 构建组件

1. 在 Windows 装有 Rust 和 Visual Studio C++ x64 工具链的终端运行 `./windows/build.ps1`。ZIP 输出到 `.rustdesk-snug/windows/`。
2. 驱动构建需要 Windows SDK、WDK 和带 WDK 集成的 Visual Studio 开发者终端。使用 `./windows/build.ps1 -Driver` 获取驱动构建产物，用受目标 Windows 信任的驱动签名流程为驱动包签名。驱动使用独立的 `Root\RustDeskSnugIdd` 设备标识。首次安装在 Windows 上用已安装 WDK 的管理员终端运行 `devcon.exe install <已签名的 INF 路径> Root\RustDeskSnugIdd`。
3. 构建 [适配的 RustDesk](rustdesk/README.md)，安装 Windows 被控端到默认安装路径，再安装手机或桌面控制端。启动 Windows 伴侣并以 RustDesk 连入，批准桌面控制。

## Windows 验收

使用 Windows 11 x64 真机或能加载该驱动的虚拟机，以及安装适配版 RustDesk 的手机。Windows 上使用 RustDesk 安装版服务，并以标准用户运行伴侣。核对以下流程：

1. 等待连接批准时，Windows 显示设置中没有 RustDesk Snug 虚拟屏。批准后多出一块扩展屏，原主屏保持原样。
2. 在 RustDesk 工具栏选虚拟屏，确认手机收到画面。从 App 资源库选择一个在实体屏上的窗口，检查它在虚拟屏上铺满。
3. 将手机从竖屏转为横屏，再转回竖屏，核对 Windows 的显示模式和远程画面都随之变化。打开手机软键盘时应保持虚拟屏尺寸，关闭后重新按画布布局。
4. 切换窗口中的文档使标题改变。断开 RustDesk，等过 15 秒重连窗口，确认虚拟屏撤回、窗口回到之前的位置和尺寸。再连接一次，核对退出伴侣时也能立即归位和撤屏。
5. 使用原版 RustDesk 控制端，核对普通桌面连接可用。用适配版重连时开启「仅查看」，确认系统没有新建虚拟屏。

Mac 版本使用原版 RustDesk，见 [RustDesk 适配](../docs/remotes/rustdesk.md)。

## 驱动源码

`driver/` 从 Microsoft Windows Driver Samples 的 Indirect Display Driver 样例修改，遵循同目录 [MS-PL 许可证](driver/LICENSE)。驱动通过 IddCx 发布或更新一块独立虚拟显示器，控制句柄关闭时撤回。 [Microsoft 样例](https://github.com/microsoft/Windows-driver-samples/tree/d5569c08aa2818c6240744bb47a00f67f20fdb54/video/IndirectDisplay)
