---
name: project-phone-screen
description: 实测坑（代码注释和 docs 没写的）：系统按「这组屏幕」记模式；真机自测只从访达重开正式版；ColorSync；资源库与关窗的 App 实测
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-12-02T05:55:20.129Z
---

**RustDesk 更新后**：运行 `./rustdesk-snug dev remote-check rustdesk 4`，核对版本、会话和捕获来源。步骤见 [RustDesk 适配说明](../docs/remotes/rustdesk.md)。

**系统按「这组屏幕」记模式**（#13）：WindowServer 给每组屏各记一份模式，组合一变就套用并写进永久配置（`/Library/Preferences/com.apple.windowserver.displays.plist`）。机制和修法见 how-it-works「不影响其他屏幕」
- 显示器睡着时释放的虚拟屏要等唤醒才下线（可能拖几小时），睡着时改模式会失败
- 只用 `.forSession` 设回，磁盘上那组仍是旧值、下次登录又回去；用 `.permanently` 提交一个和当前相同的模式就会写进永久配置（实测）
- 镜像组里的从属屏不单独管（PR #43，2.7.4）：`Screens.standalone()`；本机只有内建屏，镜像没实测，等作者在 2.7.4 上验证撤屏后
- 睡着时撤屏、唤醒后设回只有单测：锁屏下按 Snug 的按钮不可靠。要测就写个直接调 ScreenSet 的小程序，别靠界面按钮

**悬停提示残留（#46，报告人 11-28 自己关了，没复现）**：本机实验里普通 App 的提示在挪窗口、warp 指针、加撤虚拟屏、撤掉正悬停的屏时都会自己收掉；挪外接屏时指针不动、内容平移，会在指针下冒出新提示。程序坞标签、菜单栏提示由系统画，没测成。测试 App 要 activate 才出提示

**真机自测**
- **正式版只让访达开**：`osascript -e 'tell application "Finder" to open (POSIX file "/Applications/Snug.app" as alias)'`。别用 `open -a` 或直接执行：LaunchServices 会把发起者的环境变量交给 Snug，再传给从屏上打开的 App（11-15、11-16 两次把 `CLAUDE_CODE_*` 带进主人的 Ghostty）。查法 `ps -E -ww -o command= -p <pid> | tr ' ' '\n' | grep CLAUDE_CODE`
- 运行 `./rustdesk-snug dev app` 生成 `.rustdesk-snug/build/rustdesk-snug.app`。仅测试屏幕布局时可使用 `--preview-screens`。用 RustDesk 验收连入建屏时，从访达正常打开开发包，再从手机连接。
- 测录屏等权限要从访达开测试版（从终端起会算在终端名下）；授权弹「退出并重新打开」时选「稍后」，否则重开的是「应用程序」里那份
- 手动打开会弹设置窗口（标题是停留的那一页：通用、屏幕、触控），用辅助功能点 `first button of window "<页名>" whose subrole is "AXCloseButton"` 关掉
- 测试前确认 Mac 是否锁屏或正在使用。锁屏时辅助功能读不到窗口，需要等待解锁。需要操作窗口时优先用辅助功能设值或 `CGEvent.postToPid`。
- 辅助功能的坑：SwiftUI 设置页开关 AXPress 没反应，要提窗口再点；面板窗口序号跟着焦点变，按横坐标选；手机屏 App 列表懒加载，可见区外的行位置是 (0,982) 0×0；`tell application "TextEdit"` 会卡在自动化授权，一律走 System Events；别点桌面墙纸（会触发「显示桌面」）；别把自己的终端窗口放上屏
- 辅助功能要关掉沙箱跑（沙箱里窗口全报成应用自己，和锁屏时一样）；菜单栏图标在应用的 AXExtrasMenuBar 下，AXPress 能弹出菜单。按进程发的合成鼠标、滚动事件（`CGEvent.postToPid`，带窗口号）进不了 Snug 的面板，锁不锁屏都一样（11-27），屏上要点就用辅助功能；全局事件会挪主人的光标
- 截不了屏（终端没录屏权限，关掉沙箱也不行）：界面用辅助功能读树（草稿区写个 `AXUIElementCopyAttributeValue` 递归打印的小程序），露没露、谁压谁用 `CGWindowListCopyWindowInfo(.optionOnScreenOnly)`（不要权限，按前后顺序）。全局键盘事件只在确认焦点在 Snug 的面板上、且主人说了不用电脑时发：焦点不在就会打进主人的 Ghostty（Esc 会打断会话），先把访达点到前台兜底
- **合成按键绝不带修饰键标志**：11-24 给 Ctrl+← 的按下、松开都设了 Control+Fn，系统一直当它们按着，之后的按键全成了 Ctrl+键，Fn 还唤起了主人常驻的 Typeless 语音输入。每个事件 `flags = []`，发前发后查 `CGEventSource.flagsState(.hidSystemState)`，卡住就发空 flagsChanged 松开并停手；切桌面这类操作别用合成按键
- 主人日常输入法是简体拼音（`SCIM.ITABC`）。拼音在不激活 Snug 的面板里照常能用，要按真实键码打（unicode 字符串绕过输入法）
- **窗口在不在按编号查**（11-25，#63）：`CGWindowListCopyWindowInfo(.optionIncludingWindow)` 只报此刻显示着的窗口，藏起来、最小化、App 被隐藏、进出全屏那 0.5 秒都报没有；`CGWindowListCreateDescriptionFromArray` 按编号查才报「在、未显示」，只有真关、App 重建窗口、App 被杀才查不到（测试窗口 2955 次采样一次不丢）。exists 已改，随 2.9.1 发布
- 点关闭只收起来的 App（orderOut，飞书、微信、企业微信）：系统给的辅助功能列表和远程令牌都找不到这个窗口，挪不动；最小化、App 被隐藏的找得到、挪得动。AppKit 窗口 orderOut 后之前拿到的辅助功能对象永久失效（再显示也不恢复），所以别靠留对象判死活
- 进出全屏的动画：约 0.5 秒窗口不属于任何桌面空间（`SLSCopySpacesForWindows` 为空）、不显示，末尾 10～50 毫秒的读数和 orderOut 完全一样（同一空间、没排在屏上、辅助功能列表里没有），单次读数分不清，只能隔过动画再看
- 窗口实验法（草稿区不持久，要用再写）：自己写个最小宽度 1060 的测试 App（Info.plist + swiftc，用分布式通知遥控 orderOut / 最小化 / 隐藏 / 重建）；后台启动、没激活过的 App 窗口不显示，起的时候激活一次、再把焦点还回去；实验屏用身份 999000001、切档照 Snug 用短命子进程。端到端：开发版 `--preview-screens`，资源库的行用辅助功能 AXPress，底部小横条是图片，只能按坐标点（点前查修饰键）
- 焦点实测（12-01，程序在 `.snug/lab/focus/`，结论在 docs/follow-new-window.md）的坑：Chrome 脚本的 `front window` 会指到主人原有的窗口（改过主人一个标签页，已后退恢复），只认脚本自己建的窗口；主人的 Chrome 常开全屏，新窗口跟着全屏、页面弹窗开成标签页；Safari 不让脚本控制；没有 NSApplication 的进程收不到屏幕变化，屏幕列表不更新；切空间的动画里窗口服务器报的是滑动中的位置；合成点击会重置「多久没人动键鼠」
- 系统按「这组屏幕」记每个窗口的位置和大小，换排布时套回来，没放上屏的窗口也可能被改大小（11-18）
- 每个新身份第一次上线多一份 ICC，测完列给主人清
- 运行 `--probe-screens` 前按 RustDesk 诊断文档核对有没有远程会话。实验屏会让 macOS 重排显示器，等会话结束后再测。

**程序坞搬家实测**（12-02，结论在 how-it-works「程序坞不移入」）：合成 `mouseMoved` 投 HID 层、停在屏最下面一行就能复现，约 0.27 秒搬过去，不用真手机。程序坞在哪块屏看 Dock 进程第 20 层那扇铺满整屏的窗口，`CoreDockGetRect` 会给旧值。在外接屏左下角压不动，推测是触发区只在程序坞那一段宽度内，不代表没有触发条件。改程序坞位置要 `killall Dock`，重启后它可能落到别的屏；测完 `defaults delete com.apple.dock orientation`，再把它搬回来。设主屏的实测要主人点头（会把主屏上的窗口换到 Snug 屏）：先列窗口，测试配置里写 `mainScreen` 加 `keepScreensReady` 直接起测试版，不过确认框；退出测试版时 Snug 自己摆回排布、撤屏，测完对一遍窗口（12-03 这样测过，全部复原）。**侧边**（12-03）：程序坞放左右两侧时落在紧贴主屏那条侧边的屏上（上下错开也算；主屏上下方的、隔空当的接不走），2.12.1 当时漏看了「改到左侧后程序坞已在 Snug 屏上」。换方向用 `CoreDockSetOrientationAndPinning`（同系统设置、不重启程序坞）；`UserDefaults(suiteName: "com.apple.dock")` 的 KVO 收得到别的进程改方向，要先读一次再订阅。CG 摆屏只在叠上时改位置，留空当照样接受。zsh 里 `$var` 不按空格拆参数，传坐标用 `${=var}`

**ColorSync**：每块屏用固定身份（`ScreenConfig.serials`，新屏从 `AppConfig.serialBase` 起），实验屏用 999_000_001 起。colorsyncd 占 CPU 时先数 `/Library/ColorSync/Profiles/Displays/` 下 Snug 的 ICC 有没有变多。删 `.icc` 只给清单和命令，主人自己 sudo

**屏幕与 App 实测**
- 命令行进程读不到它启动后才出现的虚拟屏的模式，每次读都要新起子进程
- 新身份第一次上线是最宽一档，之后按系统记住的那档，所以建屏后要切回目标档
- 原生全屏绕不过最小宽度；辅助功能没有「最小尺寸」属性，只能铺完读回实际大小
- 「打开文件」面板报成标准窗口，按 Cancel 只能用辅助功能；收进菜单栏的 App 不报窗口时唤回不出来；后台启动、没激活过的文本编辑「新建窗口」建出来不显示
- 「新建窗口」菜单名和快捷键照抄在 `NewWindowMenuTests`，别凭 ⌘N 猜

**窗口在 Snug 之外关掉**（#14 仍开着，等报告人验收）：App 关窗当场就存下手机屏上的样子。字号存哪：Ghostty 存窗格、关了就没；终端、iTerm2 跟窗口；VS Code、Cursor 按工作区（尺寸会被重设、缩放还在）；Zed 全 App 共用、只在内存。测 VS Code 用 `code --user-data-dir <短路径>`（socket 路径超 103 字符起不来，用 `$TMPDIR`）；Electron 要先设 `AXManualAccessibility=true`

相关：[[project-product]]、[[project-multi-screen]]
