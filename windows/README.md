# RustDesk Windows 11 x64 被控端

**开发版，待 Windows 实机验收。** Windows 端由 rustdesk-snug 伴侣、独立 IddCx 虚拟显示器驱动和支持 Snug 视口协议的 RustDesk 组成。控制端与被控端均需支持该协议。现有补丁的构建基线为 RustDesk 1.5.3，其他版本的补丁移植和兼容性待验证。

已验证伴侣和驱动 DLL 的交叉构建、视口协议及 Flutter 画布计算。驱动签名和加载、手机出画、转向及断线归位仍需实机验证。[Windows 伴侣构建](../.github/workflows/windows.yml)产出 `rustdesk-snug-windows-x64.zip` 测试包，内含伴侣程序。驱动和适配版 RustDesk 分别构建和安装。

## 连接与选屏

1. 解压测试包，以标准用户启动 `rustdesk-snug-windows.exe`，用适配版 RustDesk 连入并获准控制桌面。控制端收到第一帧后上报远程画布的像素尺寸，伴侣按比例建立虚拟屏。
2. 在 RustDesk 工具栏选新屏，点「打开 App 资源库」，选中运行中的窗口并点「移入并铺满」。
3. 手机转向或桌面控制端改变远程画布大小后，伴侣按新尺寸调整显示器。退出伴侣或断开超过重连等待期后，伴侣归位窗口并撤屏。

自动建屏需要一个已授权的桌面控制会话。多路桌面会话并存时，伴侣无法取得用于建屏的画布尺寸。

macOS 使用原版 RustDesk，参见 [macOS 使用与兼容性](../docs/remotes/rustdesk.md)。

## 构建与安装

1. 在 Windows 装有 Rust 和 Visual Studio C++ x64 工具链的终端运行 `./windows/build.ps1`。ZIP 输出到 `.rustdesk-snug/windows/`。
2. 驱动构建需要 Windows SDK、WDK 和带 WDK 集成的 Visual Studio 开发者终端。使用 `./windows/build.ps1 -Driver` 获取驱动构建产物，用受目标 Windows 信任的驱动签名流程为驱动包签名。驱动使用独立的 `Root\RustDeskSnugIdd` 设备标识。首次安装在 Windows 上用已安装 WDK 的管理员终端运行 `devcon.exe install <已签名的 INF 路径> Root\RustDeskSnugIdd`。
3. 构建 [适配的 RustDesk](rustdesk/README.md)，安装 Windows 被控端到默认安装路径（通常为 `C:\Program Files\RustDesk\rustdesk.exe`），再在手机或桌面设备上安装适配版控制端。

## Windows 验收

使用 Windows 11 x64 真机或能加载该驱动的虚拟机，以及安装适配版 RustDesk 的手机。Windows 上使用 RustDesk 安装版服务，并以标准用户运行伴侣。核对以下流程：

1. 等待连接批准时，Windows 显示设置中没有 RustDesk Snug 虚拟屏。批准后多出一块扩展屏，原主屏保持原样。
2. 在 RustDesk 工具栏选虚拟屏，确认手机收到画面。点「打开 App 资源库」，选择一个在实体屏上的窗口并点「移入并铺满」，检查窗口在虚拟屏上铺满。
3. 将手机从竖屏转为横屏，再转回竖屏，核对 Windows 的显示模式和远程画面都随之变化。打开手机软键盘时应保持虚拟屏尺寸，关闭后重新按画布布局。
4. 切换窗口中的文档使标题改变。断开 RustDesk，等待 15 秒重连期结束，确认虚拟屏撤回、窗口回到之前的位置和尺寸。再连接一次，核对退出伴侣时也能立即归位和撤屏。
5. 使用原版 RustDesk 控制端，核对普通桌面连接可用。用适配版重连时开启「仅查看」，确认系统没有新建虚拟屏。

## 驱动源码

`driver/` 从 Microsoft Windows Driver Samples 的 Indirect Display Driver 样例修改，遵循同目录 [MS-PL 许可证](driver/LICENSE)。驱动通过 IddCx 发布或更新一块独立虚拟显示器，控制句柄关闭时撤回。 [Microsoft 样例](https://github.com/microsoft/Windows-driver-samples/tree/d5569c08aa2818c6240744bb47a00f67f20fdb54/video/IndirectDisplay)
