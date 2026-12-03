# RustDesk Windows x64 被控端

Windows 端由 rustdesk-snug 伴侣、独立 IddCx 虚拟显示器驱动和支持 Snug 视口协议的 RustDesk 组成。控制端与被控端均需支持该协议。现有补丁的构建基线为 RustDesk 1.5.3，其他版本可以移植，兼容性需单独验证。

## 系统要求

| 组件 | 系统与状态 |
| --- | --- |
| Windows 伴侣 | 开发版，面向 Windows 10 和 Windows 11 x64。用标准用户运行。 |
| IddCx 虚拟显示器驱动 | INF 从 Windows 10 2004（内部版本 19041）起提供安装段，Windows 11 21H2（22000）起使用系统提供的 UMDF 安装段。Windows 10 和 Windows 11 的签名驱动加载与手机端到端联调均待实机验收。 |

[版本发布](https://github.com/TangSY/rustdesk-snug/releases)提供伴侣 ZIP 与 SHA-256 文件。若同一 Release 提供签名驱动包，可直接下载。适配版 RustDesk 需另行准备。macOS 使用原版 RustDesk，参见 [macOS 使用与兼容性](../docs/remotes/rustdesk.md)。

## 安装与连接

1. 下载 `rustdesk-snug-windows-x64.zip` 和对应的 `.sha256` 文件。用 `Get-FileHash -Algorithm SHA256 .\rustdesk-snug-windows-x64.zip` 复核摘要，再解压并进入 `app` 目录。
2. 将适配版 Windows RustDesk 安装到默认位置（通常为 `C:\Program Files\RustDesk\rustdesk.exe`），并在手机或另一台电脑安装支持 Snug 视口协议的控制端。参见 [RustDesk 补丁与构建](rustdesk/README.md)。
3. 若 Release 提供 `rustdesk-snug-iddcx-x64.zip`，按同样方法核对摘要并解压。准备通过 Windows 驱动签名验证的 `RustDeskSnugIdd.inf`、`RustDeskSnugIdd.cat` 和 `RustDeskSnugIdd.dll`。在能调用 WDK 的管理员 PowerShell 中运行：

   ```powershell
   .\manage-driver.ps1 -Action Install -PackageDirectory 'C:\path\to\signed-driver'
   ```

   安装脚本核对签名及 INF、DLL 是否属于该 CAT。首次安装使用 WDK 的 `devcon.exe` 创建独立的 `Root\RustDeskSnugIdd` 设备，已有设备使用系统的驱动匹配规则更新。安装后脚本核对 Windows 实际绑定的驱动版本。需要重启时脚本会提示，重启后用 `-Action Status -PackageDirectory <签名驱动目录>` 核对设备状态和版本。

   含 `RustDeskSnugIdd.cer` 的是项目开发证书签名包。解压并核对 Release 提供的 ZIP 摘要后，测试机管理员可先用 `Get-FileHash -Algorithm SHA256 .\RustDeskSnugIdd.cer` 核对本项目证书的 SHA-256 为 `A7CD5AB894787BC86503A1143B01756F567DACFBB598F9F3EBD2BCC34786C9AF`，再按本机策略将该证书导入「本地计算机」的「受信任的根证书颁发机构」与「受信任的发布者」，并在上述安装命令追加 `-DevelopmentCertificate`。该选项按 Authenticode 策略核对开发签名和 CAT 成员，驱动能否安装及加载仍由 Windows 决定。结束测试后可在证书管理器移除该证书。正式环境使用符合本机策略的生产签名包，并沿用上面的默认命令。
4. 回到标准用户终端，运行 `.\rustdesk-snug-windows.exe`。用适配版 RustDesk 连入并批准桌面控制。手机收到第一帧后上报远程画布尺寸。伴侣在 Windows 确认目标分辨率生效后显示「Windows 虚拟屏已就绪」。
5. 在 RustDesk 工具栏选新屏，确认手机收到虚拟屏画面。打开「App 资源库」，选中运行中的窗口并点「移入并铺满」。点「归位」或「打开 App 资源库」可恢复窗口位置，并回到窗口列表。

自动建屏需要一个已授权的桌面控制会话。多路桌面会话并存时，伴侣无法取得用于建屏的画布尺寸。

## 显示器与窗口恢复

- 驱动接受尺寸后，伴侣从 Windows 的活动显示拓扑读取显示器设备路径，核对自有虚拟屏的 PnP Container ID。只有 Windows 当前分辨率和显示器尺寸均匹配时才开放「移入并铺满」。实体主屏、复制屏和无法确认归属的屏幕不会被调整。
- 手机转向或控制端改变画布大小时，桌面线程串行更新显示与窗口。应用窗口按虚拟屏工作区铺满，并用 DWM 边框信息补偿高 DPI 下的不可见边框。
- 伴侣在移动窗口前把原位置写到当前用户的 `%LOCALAPPDATA%\RustDeskSnug\window-placement-<会话号>.json`。正常退出或断线超过 15 秒时归位并撤屏。强制结束伴侣后，重新打开伴侣会尝试恢复仍在同一桌面会话的原窗口。关闭了原窗口时，恢复记录会清除。
- `.\manage-driver.ps1 -Action Status` 查询设备状态。`.\rustdesk-snug-windows.exe --diagnose` 检查本机 RustDesk 视口管道、驱动控制接口和当前显示模式。两条诊断命令均为只读。

## 构建与打包

- 在配有 Rust 和 Visual Studio C++ x64 工具链的 Windows 终端运行 `./windows/build.ps1`。脚本测试并构建伴侣，启动生成的 EXE 检查命令入口，生成伴侣 ZIP 和 SHA-256，并核对 ZIP 中每个文件与构建产物一致。输出目录为 `.rustdesk-snug/windows/`。
- 构建驱动需要 Windows SDK、WDK 和带 WDK 集成的 Visual Studio 开发者终端。使用 `./windows/build.ps1 -Driver` 获取驱动构建产物。脚本将仓库 INF 的 `DriverVer` 日期和版本传给 StampInf，并核对生成的 x64 INF、设备标识和 CAT 文件名。使用这份生成的 INF 制作目录并签名。 [StampInf 文档](https://learn.microsoft.com/windows-hardware/drivers/devtest/stampinf-command-options)
- 将签名后的 INF、CAT 和 DLL 放在同一目录。运行 `./windows/build.ps1 -SignedDriverDirectory 'C:\path\to\signed-driver'` 生成独立的 `rustdesk-snug-iddcx-x64.zip` 和 SHA-256。`-SignTool` 可指定 WDK 签名工具路径。签名或文件校验失败时，构建会报错。
- [Windows 伴侣构建](../.github/workflows/windows.yml)自动生成伴侣 ZIP 和摘要。[版本发布工作流](../.github/workflows/release.yml)将它们和 macOS 安装包放在同一 Release。
- **项目开发签名**。在 GitHub 的 `windows-driver-signing` 环境配置 `WINDOWS_DRIVER_PFX_BASE64` 和 `WINDOWS_DRIVER_PFX_PASSWORD`，将环境限制到 `main` 和 `v*` 标签，并设置仓库变量 `RUSTDESK_SNUG_WINDOWS_DEV_SIGNING=true`。Windows 工作流构建 IddCx 驱动、签 DLL、按签名后的 DLL 生成 CAT 并签 CAT。验证签名和所有目录成员后，发布驱动 ZIP、公开证书和 ZIP 摘要，证书随 ZIP 提供。可从 `main` 手动运行发布工作流并勾选「仅预检 Windows 开发签名驱动」来核对这些产物。自签证书应保留到有效期内的后续发布；换证后测试机需重新建立信任。
- **外部生产签名**。在 GitHub Actions variables 同时设置 `RUSTDESK_SNUG_WINDOWS_DRIVER_URL` 与 `RUSTDESK_SNUG_WINDOWS_DRIVER_SHA256`。URL 使用 HTTPS，压缩包根目录包含签名后的 INF、CAT 和 DLL。此配置优先，工作流会核对下载摘要、按 Windows 驱动策略验签、核对目录成员和当前源码的驱动版本。两套配置均未启用时，只发布伴侣包。

## Windows 验收

Windows 工作流的单元测试会创建测试窗口，验证归位记录能重新打开并恢复窗口，以及窗口标记丢失后会清除过期记录。

分别在 Windows 10 22H2 和 Windows 11 x64 的真机或支持加载 IddCx 驱动的虚拟机执行。Windows 端运行已安装的 RustDesk 和标准用户伴侣，手机端使用支持 Snug 视口协议的 RustDesk。

| 验收项 | 通过条件 |
| --- | --- |
| 安装和权限 | INF、CAT、DLL 的目录签名通过。安装后只有一个健康的 Snug 根设备。标准用户能运行 `--diagnose` 并打开控制接口。 |
| 授权与等待 | 等待批准或仅查看时系统不建屏。批准控制后，伴侣先识别驱动和活动屏，再确认 Windows 的目标模式。主屏与其他虚拟屏保持原状。 |
| 手机出画 | 用 RustDesk 工具栏选新屏，确认手机实际收到该屏画面。移入一个运行中的窗口，用手机操作它。 |
| 转向与收敛 | 竖屏切横屏再切回，核对伴侣、Windows 显示设置和手机画面。快速连续转向后最终模式与最后的方向一致。弹出软键盘时虚拟屏尺寸保持不变。 |
| 归位与撤屏 | 移入窗口后改变其标题，断开并等 15 秒，核对窗口归位且虚拟屏消失。重复连接后退出伴侣，核对立即归位。 |
| 异常退出 | 记录窗口位置后移入虚拟屏，在任务管理器结束伴侣进程，再启动伴侣。确认窗口恢复原位置，再移入一次并关闭目标窗口，确认重启后不会尝试移动其他窗口。 |
| 普通 RustDesk 连接 | 使用原版 RustDesk 控制端，确认普通桌面连接可用。 |

## 驱动源码

驱动基于 Microsoft 的 Indirect Display Driver 样例，遵循 [MS-PL 许可证](driver/LICENSE)。显示器身份、驱动包核验、桌面工作线程和窗口恢复参考了两个 Windows 项目的实现。 [Microsoft 样例](https://github.com/microsoft/Windows-driver-samples/tree/d5569c08aa2818c6240744bb47a00f67f20fdb54/video/IndirectDisplay) · [snug-win](https://github.com/nicocart/snug-win/tree/653e567c2ba5920d59d1e5689ce82648eec24f24) · [snug-win-rust](https://github.com/mirakyux/snug-win-rust/tree/6a5c80ec8de101fe6ea1db07709f1d03b87a56e6)
