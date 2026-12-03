<div align="center">

[简体中文](README.md) · **English** · [日本語](README.ja.md)

<img src="Assets/AppIcon/AppIcon-1024.png" width="96" alt="rustdesk-snug icon">

# rustdesk-snug

**Virtual displays and an App Library for RustDesk hosts on macOS and Windows**

[macOS quick start](#quick-start) · [Windows development build](#windows) · [Development and testing](#development)

</div>

Connect from a phone, tablet, or computer. Select the rustdesk-snug display in the RustDesk toolbar, then use the App Library to open or switch windows.

| Host | RustDesk requirements | Displays and windows |
| --- | --- | --- |
| **macOS 14+** · Apple Silicon / Intel | Stock RustDesk on the controller and host | Creates virtual displays from presets after connection approval. Supports Touch and Desktop modes, window switching, and screenshots in Touch mode. |
| **Windows 10 2004+ / Windows 11 x64** · Development build | RustDesk with Snug viewport support on both ends, plus the companion and IddCx driver on the host | Implements display sizing from the controller viewport, resizing on rotation, and moving running windows. Driver loading and video output on a phone still need Windows end-to-end testing. |

<h2 id="download">Download and install</h2>

When a macOS installer is published, download `rustdesk-snug-<version>.dmg` from [GitHub Releases](https://github.com/TangSY/rustdesk-snug/releases), or build from source. Install [RustDesk](https://github.com/rustdesk/rustdesk) on both devices.

<h2 id="quick-start">macOS quick start</h2>

1. Open rustdesk-snug on the Mac, grant Accessibility permission when prompted (Device Control & Data Access on macOS 27 and later), and enable the phone display in 「屏幕」 (Displays). You can add displays for a tablet, a computer, or another orientation.
2. Connect from the controller and obtain desktop control permission. Select the new virtual display in the RustDesk toolbar.
3. In **Touch mode**, select a window in the App Library to fill the screen. Tap the arrow in the bottom bar to return to the library and switch windows. Enable gestures in rustdesk-snug and select Touch mode in RustDesk to scroll the App Library and device model list with one finger.
4. In **Desktop mode**, click the tab on the left edge to open the App Library and move windows to this display. Use a keyboard and mouse to work with multiple windows.

To capture the current window, enable screenshots in 「触控」 (Touch), grant screen recording permission, and tap the camera in the bottom bar. Tap the thumbnail to crop. The result goes to the Mac clipboard.

Mac apps use RustDesk input. If your phone intercepts the three-finger scroll gesture, switch RustDesk to Mouse mode, show the virtual mouse, and use its scroll arrows. See the [macOS usage and compatibility guide](docs/remotes/rustdesk.md) (Chinese) for display settings, troubleshooting, and permissions.

Enable “Keep the Dock off Snug screens” in Settings → Screens to keep the Dock on your Mac. If the Dock is on the left or right, the app adjusts the virtual display layout. A virtual display set as the main display can still show the Dock.

<h2 id="windows">Windows development build</h2>

Use patched RustDesk on the controller and Windows host. After desktop control is approved, the controller reports its viewport dimensions. The companion uses the IddCx driver to create or resize the virtual display. Select it in the RustDesk toolbar and move running windows from the App Library.

The development build targets x64 editions of Windows 10 version 2004 or later and Windows 11. The companion checks the active display mode before moving windows and can restore their placement on startup after an unexpected exit. Driver loading, video on a phone, and window restoration still need end-to-end testing on both Windows versions.

Tagged builds publish the companion ZIP and its SHA-256 checksum on the same [GitHub Release](https://github.com/TangSY/rustdesk-snug/releases). Prepare the patched RustDesk clients separately. The same release can include an IddCx driver signed with the project development certificate, which test machines must trust as described in the installation guide. See the [Windows build and acceptance guide](windows/README.md) (Chinese).

<h2 id="development">Development and testing</h2>

Build and install the macOS development app with Xcode and Swift 6.

```bash
git clone https://github.com/TangSY/rustdesk-snug.git
cd rustdesk-snug
./rustdesk-snug dev install
```

- [Known limitations and workarounds](docs/limitations.en.md)
- [Platform documentation index](docs/remotes/README.md) (Chinese)
- [macOS development and releases](docs/development.md) · [macOS end-to-end testing](docs/end-to-end.md) (Chinese)
- [Windows build and testing](windows/README.md) · [RustDesk viewport protocol and patch](windows/rustdesk/README.md) (Chinese)

<h2 id="uninstall">Uninstall on macOS</h2>

Quit rustdesk-snug from the menu bar so it can restore windows and remove virtual displays. Then move the app from Applications to the Trash. See [data and permissions](docs/development.md#数据与日志) (Chinese) for optional cleanup.

<h2 id="license">Credits and license</h2>

Based on [zephyr4123/snug](https://github.com/zephyr4123/snug). The Windows driver derives from the [Microsoft Indirect Display Driver sample](windows/README.md#驱动源码).

Upstream lists this project as a community port. Thanks to Nexmoe for the Dock integration.

[MIT](LICENSE) © 2026 AoyamaShou, © 2026 zephyr4123
