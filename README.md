<div align="center">

**简体中文** · [English](README.en.md) · [日本語](README.ja.md)

<img src="Assets/AppIcon/AppIcon-1024.png" width="96" alt="rustdesk-snug 图标">

# rustdesk-snug

**为 RustDesk 的 macOS 和 Windows 被控端提供虚拟显示器与 App 资源库**

[macOS 快速上手](#quick-start) · [Windows 开发版](#windows) · [开发与验收](#development)

</div>

用手机、平板或电脑通过 RustDesk 连入后，在工具栏选择 rustdesk-snug 虚拟屏，再从 App 资源库打开或切换窗口。

| 被控端 | RustDesk 要求 | 虚拟屏与窗口 |
| --- | --- | --- |
| **macOS 14+** · Apple Silicon / Intel | 控制端和被控端均使用原版 RustDesk | 授权连接后按预设创建虚拟屏。支持触摸与桌面模式、窗口切换和触摸模式截图。 |
| **Windows 10 2004+ / Windows 11 x64** · 开发版 | 两端均需支持 Snug 视口协议的 RustDesk。被控端另需伴侣和 IddCx 驱动 | 按控制端画布尺寸建屏，具备转向后重新调整和移入运行中窗口的实现。驱动加载和手机出画待 Windows 实机验收。 |

<h2 id="download">下载与安装</h2>

macOS 安装包发布后可在 [GitHub Releases](https://github.com/TangSY/rustdesk-snug/releases) 下载 `rustdesk-snug-<版本>.dmg`，也可从源码构建。两端均需安装 [RustDesk](https://github.com/rustdesk/rustdesk)。

<h2 id="quick-start">macOS 快速上手</h2>

1. 在被控 Mac 打开 rustdesk-snug，按提示授予「辅助功能」权限（macOS 27 起为「设备控制和数据访问」），在「屏幕」中启用手机屏。也可为平板、电脑或另一方向添加屏幕。
2. 从控制端连接并获得桌面控制授权。在 RustDesk 工具栏的显示器列表里选择新建的虚拟屏。
3. **触摸模式**下，从 App 资源库点选窗口铺满屏幕。点底部小横条中间的箭头返回资源库，再选另一个窗口。开启 rustdesk-snug 的「手势」并在 RustDesk 选「触屏模式」，即可在资源库和型号列表内单指上下滑动。
4. **桌面模式**下，点屏幕左边缘的小竖条打开资源库，将窗口移入当前屏。可保留多个窗口，使用键盘和鼠标操作。

在设置的「触控」页开启「截图」并按提示授予录屏权限后，点触摸模式底部的相机截取当前窗口。点缩略图可裁剪，结果写入 Mac 剪贴板。

Mac 应用内沿用 RustDesk 的输入。遇到手机系统占用三指手势时，切换到 RustDesk「鼠标模式」，开启「显示虚拟鼠标」，用悬浮滚轮的上下箭头滚动。屏幕配置、选屏排查和权限说明见 [macOS 使用与兼容性](docs/remotes/rustdesk.md)。

在「设置 → 屏幕」开启「程序坞不移入 Snug 屏幕」，可让程序坞留在 Mac 上。程序坞位于左侧或右侧时，应用会调整虚拟屏排列。设为主屏的虚拟屏仍可显示程序坞。

<h2 id="windows">Windows 开发版</h2>

使用适配版 RustDesk 的控制端和 Windows 被控端。批准桌面控制后，控制端上报远程画布尺寸，Windows 伴侣通过 IddCx 驱动建立或调整虚拟屏。用户在 RustDesk 工具栏选屏，再从 App 资源库移入运行中的窗口。

开发版面向 Windows 10 2004 及以上和 Windows 11 x64。伴侣先确认 Windows 显示模式生效，再开放移入窗口。异常退出后可由伴侣重新启动时归位。驱动加载、手机出画和归位待两代 Windows 实机验收。

带版本标签的构建会在同一个 [GitHub Release](https://github.com/TangSY/rustdesk-snug/releases) 提供伴侣 ZIP 和 SHA-256 校验文件。适配版 RustDesk 需单独准备。同一版本可提供 IddCx 开发签名驱动，测试机需按安装指南信任项目证书。参见 [Windows 构建与验收](windows/README.md)。

<h2 id="development">开发与验收</h2>

在 macOS 上安装 Xcode 和 Swift 6 后，可构建并安装开发版。

```bash
git clone https://github.com/TangSY/rustdesk-snug.git
cd rustdesk-snug
./rustdesk-snug dev install
```

- [已知限制与处理办法](docs/limitations.md)
- [双平台文档索引](docs/remotes/README.md)
- [macOS 开发、构建与发布](docs/development.md) · [macOS 端到端验收](docs/end-to-end.md)
- [Windows 构建与验收](windows/README.md) · [RustDesk 视口协议与补丁](windows/rustdesk/README.md)

<h2 id="uninstall">卸载 macOS 版</h2>

先从菜单栏退出 rustdesk-snug，让应用归位窗口并撤屏，再将「应用程序」中的 rustdesk-snug 移至废纸篓。若需清除本机数据和权限，见 [卸载与数据位置](docs/development.md#数据与日志)。

<h2 id="license">致谢与许可证</h2>

基于上游 [zephyr4123/snug](https://github.com/zephyr4123/snug)。Windows 驱动源自 [Microsoft Indirect Display Driver 样例](windows/README.md#驱动源码)。

上游已将本项目收录到社区移植名单。感谢 Nexmoe 提供程序坞适配。

[MIT](LICENSE) © 2026 AoyamaShou，© 2026 zephyr4123
