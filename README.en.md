<div align="center">

[简体中文](README.md) · **English** · [日本語](README.ja.md)

<img src="Assets/AppIcon/AppIcon-1024.png" width="128" alt="rustdesk-snug icon">

# rustdesk-snug

**Make Your Remote Mac Native on Any Device**

Display and input enhancements for remote Macs<br>A dedicated screen for every device · Touch and desktop modes · App Library

<p>Works with<br><a href="https://github.com/rustdesk/rustdesk"><b>RustDesk</b></a>&emsp;&emsp;<a href="https://uuyc.163.com/"><img src="https://dl.zephyrxiang.com/snug/media/remote-uu.7b92201d.png" width="40" align="absmiddle" alt=""> <b>UU Remote</b></a>&emsp;&emsp;<a href="https://github.com/kunkundi/crossdesk"><img src="https://dl.zephyrxiang.com/snug/media/remote-crossdesk.0ffdb226.png" width="40" align="absmiddle" alt=""> <b>CrossDesk</b></a>&emsp;&emsp;<a href="https://www.asklink.com"><img src="https://dl.zephyrxiang.com/snug/media/remote-asklink.3cf3e6ce.png" width="40" align="absmiddle" alt=""> <b>AskLink</b></a></p>

[Project repository](https://github.com/TangSY/rustdesk-snug) ![Apple Silicon · Intel](https://img.shields.io/badge/Apple%20Silicon%20%C2%B7%20Intel-Universal-success) ![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue) [![License MIT](https://img.shields.io/badge/License-MIT-green)](LICENSE)

<p><sub>Trendshift rankings for upstream Snug</sub><br>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/daily?language=Swift" alt="Trendshift · Swift #1 Repository Of The Day" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/weekly?language=Swift" alt="Trendshift · Swift #1 Repository Of The Week" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/daily" alt="Trendshift #21 Repository Of The Day" width="250" height="55"></a>
</p>

[Download](#download) · [Quick Start](#quick-start) · [Dedicated Screens](#screens) · [Two Modes](#modes) · [Touch Mode](#touch) · [Desktop Mode](#desktop) · [Comparison](#compare) · [Limitations](#limits) · [Development](#development)

<br>

<img src="https://dl.zephyrxiang.com/snug/media/hero-architecture.e4ceb0af.png" width="92%" alt="Diagram: rustdesk-snug creates a screen on the Mac for each phone, tablet, and computer, delivered through a remote desktop app to fill each device">
<p><sub>▶ <a href="https://dl.zephyrxiang.com/snug/media/phone-demo.a97e46d1.mp4">Watch the HD demo video</a></sub></p>

</div>

<img src="https://dl.zephyrxiang.com/snug/media/notice-banner-en.13941f63.png" width="100%" alt="Announcements">

| Date | Announcement |
| :--- | :--- |
| **2026‑12‑02** | **New RustDesk support**. A connection from the original [RustDesk](https://github.com/rustdesk/rustdesk) client can create a virtual screen on the Mac. Switch to it to use the App Library, window switching, and screenshot cropping. See the [RustDesk guide](docs/remotes/rustdesk.md) for touch and scrolling controls. |
| **2026‑12‑02** | ✨ **Touch and desktop modes**: each screen can use touch or desktop mode, independent of the device; desktop mode suits an iPad with a Magic Keyboard or a phone with a keyboard and mouse, filling the screen with no black bars and arranging multiple windows freely; see [Two Modes](#modes). |
| **2026‑11‑30** | 🆕 **New: AskLink**: [AskLink](https://www.asklink.com) (连连控) is now supported, with the same screens and App Library as UU Remote. AskLink uses a one-finger drag to pan its view, so scrolling becomes hold, then drag; see [Native Gestures](#native-gestures). First-time setup: [Quick Start](#quick-start). |
| **2026‑11‑23** | 🆕 **New: CrossDesk**: [CrossDesk](https://github.com/kunkundi/crossdesk), a free and open-source remote desktop app, is now supported, with the same screens, native gestures, and App Library as UU Remote. First-time setup: [Quick Start](#quick-start). |
| **2026‑11‑18** | 💎 **For UU Remote VIP members**: from December 1, 2026, UU Remote moves multi-display and virtual display features to VIP. rustdesk-snug is built on virtual displays; if you happen to be a UU Remote VIP member, give it a try. |
| **2026‑11‑18** | 🤝 **Our position**: rustdesk-snug is an independent community project with no commercial ties to UU Remote. Whether to subscribe is a decision about UU Remote itself; there is no need to subscribe just for rustdesk-snug. The remote desktop integration is a swappable adapter layer, so pull requests adding other apps are welcome, as are forks (see [Development](#development)). |

> Continued from [aoyamashou/UUyc-companion](https://github.com/aoyamashou/UUyc-companion) (UU Remote Companion by AoyamaShou, MIT License), with the original copyright notices and commit history fully preserved. Redesigned around the phone screen in 2.0; extended to tablets and computers in 2.6; touch or desktop mode selectable per screen from 2.12.

<h1 id="download">📥 Download</h1>

When a release is available, download `rustdesk-snug-<version>.dmg` from the [project releases](https://github.com/TangSY/rustdesk-snug/releases). You can also [install from source](#development). Install rustdesk-snug on the Mac being controlled. The controlling device uses the corresponding remote desktop client.

<details>
<summary>Migrating from UU Remote Companion</summary>

The two apps conflict when running together; rustdesk-snug prompts to quit the old app at launch. If its watchdog helper was enabled, also run:

```bash
launchctl bootout gui/$(id -u)/com.corndog.uudisplay.watchdog-agent
rm ~/Library/LaunchAgents/com.corndog.uudisplay.watchdog-agent.plist
```

</details>

<br>

<h1 id="quick-start">🚀 Quick Start</h1>

Follow the column for your remote desktop app; after the first setup, connect as usual.

| Step | <img src="https://dl.zephyrxiang.com/snug/media/remote-uu.7b92201d.png" width="20" align="absmiddle" alt=""> UU Remote | <img src="https://dl.zephyrxiang.com/snug/media/remote-crossdesk.0ffdb226.png" width="20" align="absmiddle" alt=""> CrossDesk | <img src="https://dl.zephyrxiang.com/snug/media/remote-asklink.3cf3e6ce.png" width="20" align="absmiddle" alt=""> AskLink | RustDesk |
| :--- | :--- | :--- | :--- | :--- |
| 1. Remote app | Install [UU Remote](https://uuyc.163.com/) on the Mac and the phone | Install [CrossDesk](https://github.com/kunkundi/crossdesk) on the Mac and the phone | Install [AskLink](https://www.asklink.com) on the Mac and the phone | Install stock [RustDesk](https://github.com/rustdesk/rustdesk) on the Mac and the phone |
| 2. rustdesk-snug | Install and open rustdesk-snug on the Mac; grant the Accessibility permission as the welcome window guides (renamed in macOS 27) | Same | Same | Same |
| 3. Screens | Nothing to do; created on connection | Turn on 「提前准备虚拟屏」 (Prepare virtual screens in advance) on the Screens page of Settings, which brings the screens online; then quit and reopen CrossDesk on the Mac | Turn on 「提前准备虚拟屏」 (Prepare virtual screens in advance) on the Screens page of Settings, which brings the screens online | Enable the default phone screen. It appears after the connection is authorized |
| 4. Phone | Nothing to do | Set the mouse mode to absolute (relative by default) | After each connection, set the input mode to touch (cursor by default) | Select Touch mode after connecting. See [touch and scrolling settings](docs/remotes/rustdesk.md#本机验证) |
| 5. Connect | Connect to the Mac and choose "rustdesk-snug 手机屏" in the screen list | Connect to the Mac and choose "rustdesk-snug 手机屏" from the displays in the floating menu | Connect to the Mac, switch displays in the control panel, and choose the last one (the list shows no screen names) | Once connected and authorized, open the display picker in the bottom toolbar and choose the new phone screen |
| 6. Use | The phone screen shows the App Library; tap an app or window to fill the screen | Same | Same; scroll by holding for about half a second, then dragging; see [Native Gestures](#native-gestures) | Tap a window in the App Library to fill the screen |

- **Tablet, computer, or landscape phone**: add the screen on the Screens page of Settings first, then choose it after connecting
- **Keyboard and mouse**: switch the screen to desktop mode; see [Two Modes](#modes)
- **Picture quality**: set the remote app's picture quality to the highest; if a tablet still looks soft, set the resolution to 「最清晰」 (Sharpest); see [Resolution](#resolution)
- **CrossDesk and AskLink**: when to restart or reconnect, see [Known Limitations](docs/limitations.en.md)

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/welcome.17a77714.png" width="30%" alt="Welcome window: how it works and the Accessibility permission"> <img src="https://dl.zephyrxiang.com/snug/media/settings-general.c04ca618.png" width="30%" alt="The General page of Settings: launch at login, permissions, and software update"><br><sub>Welcome window · Settings: General</sub></p>

<br>

<h1 id="screens">📐 A Dedicated Screen for Every Device</h1>

Remote desktop apps scale the entire desktop to fit the controlling device: mismatched proportions leave black bars and shrink text and controls. rustdesk-snug adds a screen with matching proportions for each controlling device, sized per model; how the screen is operated depends on its [mode](#modes), independent of the device.

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/compare-uu-original.cf4158d1.png" width="36%" alt="UU Remote alone: the whole desktop shrunk onto the phone"> <img src="https://dl.zephyrxiang.com/snug/media/phone-claude-code.93e21d9d.png" width="36%" alt="rustdesk-snug: the window fills the screen with larger text"><br><sub>Same content · Left: UU Remote alone · Right: rustdesk-snug</sub></p>

| Screen | Proportions and size | Default mode |
| :--- | :--- | :--- |
| Phone · portrait / landscape | Calculated per model, clear of the remote app's toolbar, 2x HiDPI | Touch |
| Tablet · landscape / portrait | Calculated per model, text slightly larger than native | Touch |
| Computer · landscape | The controlling computer's resolution; notch area on MacBooks left clear, pixel for pixel | Desktop |

### Adding Screens

Up to 4 screens, each switched on or off independently; screens switched off are not created during sessions. Once connected, choose the screen in the remote app's screen list.

| Setting | Details |
| :--- | :--- |
| Device | Phone, tablet, or computer; determines proportions and the default mode |
| Model | 785 phones and 46 tablets across 19 brands built in, plus 13 Macs and 9 common computer resolutions; custom aspect ratios (e.g. 9×20) or resolutions (e.g. 1920×1080) also supported. Changes take effect immediately, no reconnection required |
| Orientation | Portrait or landscape, chosen when the screen is added; for both orientations, one screen each, with the other orientation added in one click from the screen's details |
| Name | Shown in the remote app's screen list for easy identification |
| Mode | Touch or desktop, switchable at any time; see [Two Modes](#modes) |

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-add-screen.f8d1c63d.png" width="46%" alt="Add Screen: device, orientation, model, and name"> <img src="https://dl.zephyrxiang.com/snug/media/phone-models.5507b361.png" width="30%" alt="Model page: the current model, a custom aspect ratio, and models by brand"><br><sub>Left: Add Screen · Right: models listed by brand, with custom aspect ratios</sub></p>

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-screens-remote.2478d370.png" width="43%" alt="The Screens page of rustdesk-snug's settings during a session: the screen list and Set as main display"> <img src="https://dl.zephyrxiang.com/snug/media/uu-screen-list.a161e201.png" width="46%" alt="UU Remote's screen menu listing four rustdesk-snug screens"><br><sub>Left: the screen list in rustdesk-snug's settings · Right: the screen list in UU Remote during a session</sub></p>

> Mac mini and Mac Studio without a display: rustdesk-snug's screen replaces the system's default screen, providing a full desktop at the controlling device's resolution.

### Resolution

Phone and tablet screens default to a width sized for mobile text; to fit more on one screen, raise the resolution while keeping the aspect ratio.

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-resolution.7d1a561b.png" width="56%" alt="Adjust Resolution window: full-screen preview, size and clarity, slider"> <img src="https://dl.zephyrxiang.com/snug/media/phone-resolution.f16f53e9.png" width="25%" alt="Resolution page on the phone screen: preview, size and clarity, slider"><br><sub>Left: the adjustment window in Settings (iPad, landscape) · Right: the Resolution page on the phone screen</sub></p>

- **Preview first, then apply**: dragging the slider changes only the preview; 「应用」 (Apply) takes effect in about 0.5 s, the screen stays connected
- **Sharpest**: the slider marks the step where the streamed pixels match the controlling device's screen; below it the picture is slightly soft, above it only content is added
- **Entry points**: 「分辨率 · 调整…」 (Resolution · Adjust…) in a screen's details in Settings, or 「屏幕设置」 (Screen Settings) on a touch-mode screen; saved separately per screen and orientation, restored to the default when the model changes

### Set as Main Display

Optional, off by default; at the bottom of the Screens page in Settings. The chosen screen stays in place as the Mac's main display, and UU Remote and AskLink land on it with every connection, along with the menu bar, the Dock, and the windows from the original main display.

- **Trade-offs**: the Dock, new windows, system alerts, and the lock-screen login prompt all appear on this screen, invisible at the Mac itself; when the Mac locks during a session, it can be unlocked from the controlling device. Intended for Macs without a display or used mainly remotely
- **Turning it off**: 「不改」 (No change) in Settings, 「取消设为主屏」 (Cancel Main Display) in the menu bar, or 「取消主屏」 (Cancel Main) in this screen's Screen Settings; turn it off before working at the Mac again
- **When a session ends**: the screen and the windows on it stay as they are, ready for the next connection; turning the setting off or quitting rustdesk-snug returns the windows and restores the main display and arrangement

Why the screen stays in place: [How It Works](docs/how-it-works.md#设为主屏) (in Chinese).

<br>

<h1 id="modes">🔀 Two Modes</h1>

Each screen can use 「触摸」 (Touch) or 「桌面」 (Desktop) mode, independent of the device: touch mode is built for fingers, desktop mode for a keyboard, mouse, and trackpad.

| | ✋ Touch | 🖥 Desktop |
| :--- | :--- | :--- |
| Use cases | Phones held in portrait or landscape; tablets operated by finger or stylus | Remote control from a computer; an iPad with a Magic Keyboard; phones and tablets with a keyboard and mouse |
| Windows | One window fills the entire screen | Fills the screen with no black bars; multiple windows arranged freely at their original size |
| Input | Touch gestures vary by remote app. See [Native Gestures](#native-gestures) | Taps and drags handled as mouse input, no gesture translation |
| Text size | Adjustable for terminals and code editors; enlarged by default on phones | Unchanged; zoom within the app with ⌘+ / ⌘− |
| App Library | The screen's home page | Opened from a slim tab on the left edge |
| Screenshots | Supported | Not supported |
| Default for | Phones, tablets | Computers |

- **Switched by use**: without a choice, the mode follows the device type; the same iPad uses touch mode by finger and desktop mode once a Magic Keyboard is attached
- **Three places, immediate effect**: a screen's details in Settings, Screen Settings on a touch-mode screen, and the top of the App Library on a desktop-mode screen; no reconnection required, and windows on the screen are restored before switching

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-screen-settings.9617ffca.png" width="30%" alt="Screen Settings: mode, model, resolution, and Exit This Screen"> <img src="https://dl.zephyrxiang.com/snug/media/settings-screen-detail.00631a7c.png" width="46%" alt="A screen's details in Settings: model, orientation, resolution, and mode"><br><sub>Left: Screen Settings on a touch-mode screen · Right: a screen's details in Settings</sub></p>

<br>

<h1 id="touch">✋ Touch Mode</h1>

One window fills the screen, with touch input translated into iPhone gestures; the App Library is the screen's home page.

**Use cases**: phones held in portrait or landscape; tablets operated by finger or stylus; away from the desk without a keyboard and mouse.

### App Library

The Mac's apps managed from a mobile device: find, open, switch, create, close, and quit, without returning to the desk.

- **Running** (「运行中」): one card per running app, with its windows listed beneath; every window found here, on any display or Space, full-screen or minimized
- **All** (「全部」): a grid of every app on the Mac; tapping an app that isn't running launches it
- **Search**: app names and window titles, in Chinese, English, full pinyin, or pinyin initials; "bwl" finds Notes (「备忘录」)
- **Two columns**: on landscape phones and tablets, apps on the left, the selected app's windows on the right

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-library-running.222fe1ef.png" width="30%" alt="Running: one card per app, with its windows beneath"> <img src="https://dl.zephyrxiang.com/snug/media/phone-library-all.97e5e2a0.png" width="30%" alt="All: a grid of every app on the Mac"> <img src="https://dl.zephyrxiang.com/snug/media/phone-library-search.379c0db4.png" width="30%" alt="Search: bwl finds Notes"><br><sub>Running · All · Pinyin-initial search</sub></p>

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-landscape-library.6c891790.png" width="52%" alt="Landscape phone: apps on the left, the selected app's windows on the right"> <img src="https://dl.zephyrxiang.com/snug/media/tablet-landscape-library.dabd1b2a.png" width="41%" alt="Tablet in landscape: apps on the left, the selected app's windows on the right"><br><sub>Two columns · Landscape phone · Tablet</sub></p>

| Action | How |
| :--- | :--- |
| Open | Tap a window to fill the screen; tap an app to open its most recently used window |
| New | Tap 「新窗口」 (New Window) on the app's card; opens at the screen's width |
| Close, quit | The close button next to a window, or 「退出」 (Quit) on the app's card, then tap again to confirm; force quit available after 10 seconds; the save prompt appears on the current screen |
| Back | The bottom indicator bar returns to the App Library; "‹ App name" in the top-left corner returns to the current window |
| Screen Settings | Screen Settings at the top right: mode, model, resolution; 「退出此屏幕」 (Exit This Screen) at the bottom returns the windows and removes the screen, restored next session |

### Full-Screen Windows

The selected window fills the entire screen; choosing another returns the previous window to its place. Works with any app, with no tie to a particular AI: Claude Code in a terminal and Codex in the ChatGPT desktop app behave exactly as they do at the desk.

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/ipad-landscape-vscode.7524622f.png" width="56%" alt="iPad in landscape: VS Code fills the screen with larger text"> <img src="https://dl.zephyrxiang.com/snug/media/ipad-portrait-safari.22fa3ccc.png" width="27%" alt="iPad in portrait: Safari fills the screen"><br><sub>iPad · Landscape · Portrait</sub></p>

**Apps with a minimum width**: fitted to the screen's width first; when the app refuses to shrink further, the screen switches to a resolution just wide enough, scaled proportionally and shown in full, with taps landing precisely. Text in such windows is slightly smaller; pinch to zoom.

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-chatgpt.a28ef053.png" width="36%" alt="Codex in the ChatGPT desktop app, filling the rustdesk-snug phone screen"> <img src="https://dl.zephyrxiang.com/snug/media/phone-fit-settings.4e526ad6.png" width="36%" alt="System Settings, which enforces a minimum width, filling the phone screen completely"><br><sub>Left: Codex in the ChatGPT desktop app (file links redacted) · Right: System Settings, despite its minimum width, filling the screen</sub></p>

### Native Gestures

Remote desktop mobile clients mostly follow trackpad gesture conventions; on touch-mode screens, rustdesk-snug remaps them to touchscreen conventions, leaving the Mac's own trackpad and mouse unaffected.

| Touch | UU Remote alone | rustdesk-snug · UU Remote, CrossDesk | rustdesk-snug · AskLink | rustdesk-snug · RustDesk |
| :--- | :--- | :--- | :--- | :--- |
| One-finger swipe | Mouse drag, prone to accidental text selection | Scrolling, with momentum | Unavailable: AskLink uses it to pan its view | Momentum scrolling in rustdesk-snug lists. Mouse drag in Mac apps |
| Long-press, then drag | Mouse drag | Text selection | Scrolling, with momentum | The client omits drag movements after a long press when connected to a Mac |
| Long-press, then release | Regular click | Context menu | Context menu (hold for about 1 second) | Right-click as soon as the long-press threshold is reached |

- **RustDesk** supports one-finger scrolling in rustdesk-snug lists with Touch mode and rustdesk-snug gestures enabled. If the phone intercepts three-finger gestures, switch to Mouse mode, enable the virtual mouse, and use its up and down scroll arrows inside Mac apps.

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-demo.2cee4e81.webp" width="30%" alt="Live demo: opening a window, typing commands on the pop-up keyboard, resuming a session, one-finger scrolling, returning to the list"> <img src="https://dl.zephyrxiang.com/snug/media/phone-context-menu.997dd70f.png" width="30%" alt="Long-press context menu"><br><sub>One-finger scrolling · Long-press context menu</sub></p>

Required phone settings: absolute mouse mode in CrossDesk, touch input mode in AskLink; see [Quick Start](#quick-start).

### Text Enlargement

- **Automatic**: Ghostty, Terminal, iTerm2, VS Code, Cursor, and Zed enlarged when filling the screen, remembered per app; A− / A+ on the window card for adjustment at any time
- **Phone and tablet tiers**: enlarged 2 steps by default on phones, not enlarged on tablets; computer screens in touch mode count as tablets. Default steps set on the Touch page (「触控」) of Settings
- **Other apps**: not adjusted by rustdesk-snug; the reason and how to zoom manually shown in place

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-zoom-note.8949968f.png" width="30%" alt="An app whose text size cannot be adjusted: the reason and how to zoom manually, shown in place"> <img src="https://dl.zephyrxiang.com/snug/media/phone-zoom-why.c583b276.png" width="30%" alt="Text size: why each kind of app is or is not adjusted"><br><sub>Left: the reason and method shown when text cannot be adjusted · Right: 「为什么？」 (Why?) explained by app type</sub></p>

### Screenshots

Once turned on in the Touch page of Settings, a camera button appears to the left of the bottom indicator bar: one tap captures the full-screen window at native pixels to the Mac's clipboard, free of remote compression; tap the thumbnail in the bottom-left corner to crop. Off by default; requires the separate Screen & System Audio Recording permission (Screen Recording on macOS 14).

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-screenshot-thumbnail.3dfb4e94.png" width="30%" alt="A thumbnail in the bottom-left corner after a capture"> <img src="https://dl.zephyrxiang.com/snug/media/phone-screenshot-crop.0bd33902.png" width="30%" alt="Cropping: drag a corner or edge to narrow the selection"><br><sub>Left: thumbnail after a capture · Right: tap to crop</sub></p>

<br>

<h1 id="desktop">🖥 Desktop Mode</h1>

Fills the controlling device's screen, removing the black bars above, below, or beside the remote picture, with larger, sharper text; multiple windows arranged freely, with keyboard, mouse, and trackpad working as usual.

**Use cases**: remote control from a computer; an iPad with a Magic Keyboard; phones and tablets with a Bluetooth keyboard and mouse.

### No Black Bars, Larger Text

Remote desktop apps shrink the whole desktop onto the controlling device, leaving black bars and shrinking text along with it. rustdesk-snug sizes the screen to the controlling device and renders it at 2x HiDPI: the picture fills the screen with no black bars, and text is enlarged without losing sharpness. For computers, the screen matches the controlling device's resolution; the notch area on MacBooks is left clear, pixel for pixel, with text at native size.

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/macbook-uu-original.4c593493.png" width="46%" alt="UU Remote alone on a MacBook Air: the 4K display with black bars above and below, and smaller text"> <img src="https://dl.zephyrxiang.com/snug/media/macbook-snug.32bf15ab.png" width="46%" alt="rustdesk-snug in desktop mode on a MacBook Air: the same window fills the screen, with text at native size"><br><sub>Same window · Left: UU Remote alone · Right: rustdesk-snug in desktop mode</sub></p>

> Black-bar removal for computers originates from Snug's predecessor, [UUyc-companion](https://github.com/aoyamashou/UUyc-companion) (UU Remote Companion by AoyamaShou). Snug carries it forward as an added screen: existing displays remain as they are, and the main display is unchanged by default.

### App Library

A slim tab on the screen's left edge, opened with a tap; for switching and moving windows in when the remote side cannot see other screens or drag windows across.

- **Grouped by location**: running windows in three groups, 「此屏幕」 (This Screen), 「其他位置」 (Elsewhere), and 「无窗口」 (No Windows), each named for its action: switch, move to this screen, open; windows elsewhere labeled with their screen
- **One-click restore**: windows moved in restored to their original place from the This Screen group
- **Top**: the screen's name and mode, with one-click switching to touch mode; All and Search as in touch mode

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/desktop-library-panel.e3156ec6.png" width="38%" alt="The App Library in desktop mode: opened from the left-edge tab, windows grouped by location, one click to switch, move over, or restore"><br><sub>Desktop mode: the App Library from the left-edge tab</sub></p>

<br>

<h1 id="compare">🆚 Compared with Alternatives</h1>

| Approach | Limitation | rustdesk-snug |
| :--- | :--- | :--- |
| **Remote control in AI assistants** | E.g. Claude Remote Control and Codex in ChatGPT; limited to the vendor's own AI sessions | Any terminal or app; see [Full-Screen Windows](#full-screen-windows) |
| **UU Remote's built-in terminal** | Runs in UU Remote's own tmux, separate from local terminals, unable to resume work in progress on the Mac | The Mac's existing terminal windows |
| **Display emulators and virtual display tools** | One set of proportions, so black bars return with each device switch; no touch gestures or window management | A dedicated screen for every device; native gestures in touch mode, the App Library in both modes |

<br>

<h1 id="isolation">🔒 Isolation and Restoration</h1>

- **Restored when a session ends**: windows returned, text sizes restored, rustdesk-snug's screens removed; the screen set as main display and screens kept ready in advance remain
- **Only rustdesk-snug's screens affected**: no display turned off, no other window touched; outside rustdesk-snug's screens, the remote desktop app behaves exactly as before; the main display unchanged by default
- **Record first, then change**: original window positions and text sizes recorded in advance, restorable even if rustdesk-snug quits unexpectedly; a window closed directly on the mobile device returns to its place, with its text size restored, the next time the app opens it at the rustdesk-snug screen's size
- **Cleared before removal**: windows opened directly on a rustdesk-snug screen moved to the main display before the screen is removed
- **Unresponsive apps left as they are**: no forced window moves while an app is unresponsive, with the reason shown on screen
- **No data collection**: no server connections beyond update checks; screenshots go only to the Mac's clipboard and are not kept

<br>

<h1 id="limits">🚧 Known Limitations</h1>

Relies on undocumented macOS APIs and may break after a major macOS update. rustdesk-snug is an independent project. Updates to RustDesk, UU Remote, CrossDesk, or AskLink may affect some features. See [Known Limitations](docs/limitations.en.md) for display detection, gestures, and workarounds.

<br>

<h1 id="development">🔧 Development</h1>

**Build from source** (Xcode and Swift 6 required)

```bash
git clone https://github.com/TangSY/rustdesk-snug.git
cd rustdesk-snug && ./rustdesk-snug dev install
```

One command-line tool, `rustdesk-snug`, handles development, releases, and operations. Commands are organized into groups, each with its own help, and everything it generates is kept in `.rustdesk-snug/`, outside version control.

```
rustdesk-snug
├── dev       gate, test builds, install, remote-app compatibility check, lab
├── release   package, notarize, publish to GitHub and the China mirror
├── ops       README images and videos, download stats
└── self      add or remove the rustdesk-snug command
```

```bash
./rustdesk-snug self link           # add the rustdesk-snug command, usable from any directory (installs nothing, leaves shell config untouched)
rustdesk-snug dev check             # gate: adapter boundaries and a CLI self-check, then build and run all tests
rustdesk-snug dev install           # build, install, and launch
rustdesk-snug dev remote-check uu   # compatibility check after a remote app updates
rustdesk-snug release ship          # release: gate → notarize → GitHub Release and China mirror → verify both
```

- Three layers: `RustDeskSnugCore` (pure logic) → `RustDeskSnugSystem` (system interfaces) → `rustdesk-snug` (UI). The adapters for RustDesk, UU Remote, CrossDesk, and AskLink live in `Sources/Remotes`
- GitHub Actions can sign, notarize, and publish a release. See the [development guide](docs/development.md#自动构建与发布) (in Chinese) for the trigger requirements
- All commands, the release process, launch arguments, and data locations: [Development guide](docs/development.md) (in Chinese)
- Connection detection, window placement, and gesture translation: [How It Works](docs/how-it-works.md) (in Chinese)

**Supporting other remote-control apps**: the architecture is ready. The core depends on no particular remote app; adding one means adding only its own adapter. Pull requests that add another remote app are welcome, or fork and add your own: [Adding a remote app](docs/remotes/README.md)

<br>

<h1 id="uninstall">🧹 Uninstall</h1>

1. Quit rustdesk-snug from the menu bar (windows are restored first)
2. Move rustdesk-snug from Applications to the Trash
3. Optional: remove settings and logs with `rm -rf ~/Library/Application\ Support/rustdesk-snug ~/Library/Logs/rustdesk-snug.log*`
4. Optional: remove rustdesk-snug from Accessibility in System Settings, and from Screen & System Audio Recording if Screenshot was used

<br>

<h1 id="thanks">🙏 Acknowledgments</h1>

Thanks to the upstream project [zephyr4123/snug](https://github.com/zephyr4123/snug).

<br>

<h1 id="stars">⭐ Star History</h1>

<p align="center"><a href="https://www.star-history.com/#TangSY/rustdesk-snug&Date"><picture><source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date&theme=dark"><source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date"><img src="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date" width="80%" alt="GitHub stars for rustdesk-snug over time"></picture></a></p>

<br>

<h1 id="license">📄 License</h1>

[MIT](LICENSE) © 2026 AoyamaShou, © 2026 zephyr4123
