# rustdesk-snug 实验台

适配远控时用来取证的工具：拿安卓模拟器当控制端，自动连接、选屏、做手势、截画面；同时录被控 Mac 这边的信号。入口是 `rustdesk-snug dev lab`，产物在 `.rustdesk-snug/lab`，安卓 SDK 装在 `.rustdesk-snug/android-sdk`，都不进 git。

闭环流程见 [端到端验证](../../docs/end-to-end.md)。实测记录见 [RustDesk](../../docs/remotes/rustdesk.md)、[UU远程](../../docs/remotes/uu.md)、[CrossDesk](../../docs/remotes/crossdesk.md) 和 [连连控](../../docs/remotes/asklink.md) 的适配说明。

## 一次性准备

```bash
rustdesk-snug dev lab emu setup          # 下载命令行工具、模拟器、Android 15 arm64 镜像（约 3 GB），建 AVD rustdesk-snug-controller
rustdesk-snug dev lab emu boot --window  # 开窗口，人在里面装远控、登录（键盘已打开）
rustdesk-snug dev lab emu install <apk>
```

需要 Java 17 以上。终端要有「辅助功能」或「输入监控」才录得到注入的事件。

## 模拟器

坐标一律用 360×800 截图里的（截图缩略图就是这个尺寸），×3 即模拟器的 1080×2400。

| 命令 | 作用 |
| :--- | :--- |
| `emu boot` / `emu stop` | 开机（默认无窗口，并切到 adb root）/ 关机。模拟器约占 3.5 个核，不用时关掉 |
| `emu boot --software` | 用软件渲染冷启动。原版 RustDesk 安卓端在宿主 GPU 模式显示黑屏时，可用这项复测 |
| `emu shot <名>` | 截图，打印缩略图路径 |
| `emu tap x y`、`emu long x y [毫秒]`、`emu swipe x1 y1 x2 y2 [毫秒]` | 单指点按、长按、滑动（`input`，不能多指，也不能按住再移动） |
| `emu touch <手指数> x1 y1 x2 y2 <秒> [按住秒数]` | 多点触控、按住后再移动：直接往触摸屏设备写事件，每帧一次写入，实际约 20 毫秒一帧（秒数按 60 帧每秒算帧数，实际时长约 2.5 倍）。打出按下、开始移动、抬起的时刻（和 Mac 同一个钟），对 `events.txt` 用 |
| `emu open <包名/活动>`、`emu key <KEYCODE>` | 打开 App、按键 |

## 录 Mac 这边

```bash
rustdesk-snug dev lab rec start <名> <进程名>   # 如 rec start s1 AskLink
rustdesk-snug dev lab rec mark <名> <文字>      # 打时间戳记号，事后对时间线
rustdesk-snug dev lab rec stop <名>
```

`.rustdesk-snug/lab/rec/<名>/` 里：
- `capture.ndjson`：这个进程里 ScreenCaptureKit 的几类日志（列屏、开流、登记输出、开推、停、释放），和 UU、连连控的推流判定读的是同一种
- `poll.txt`：每 0.5 秒一次的电源断言、它此刻显示着的窗口、在线的显示器
- `events.txt`：它注入的鼠标事件，时刻到毫秒
- `marks.txt`：记号，时刻到毫秒

同名进程只认不带参数启动的那个（连连控的 MCP 桥 `AskLink --mcp` 也叫 AskLink）。

可单独按 `--pid <进程号>`、`--marker <8 个字符>`（CrossDesk 为 `CROSSDES`）或 `--user-data <整数>`（RustDesk 为 `100`）记录事件。末尾可指定记录秒数。移动事件的 `delta` 保留系统记录的相对位移字段。屏幕和窗口用 `lab screens`、`lab screens windows <pid>` 查看。

## 远控的 MCP

`lab mcp <工具> ['{"参数":"值"}'] …` 在同一个桥进程里按顺序调，默认连连控，`LAB_MCP` 换命令。连连控的 MCP 能发起、断开远程，查会话状态，但不能连本机自己，也没有截图和输入。

## 实测时的注意

- 往远程画面上点按、滑动会变成 Mac 上真实的鼠标事件，和人手上的触控板抢同一个光标；测手势前确认主人不在用电脑。手势放在 `--probe-screens` 建的实验屏上做（铺满屏的图案窗口，点不到别的东西），手指别滑出画面范围
- 每次换实验条件都要重新连接再看控制端的屏幕列表：有的远控列表只在连上时取一次，切屏、关开面板都不刷新
- 开发版 rustdesk-snug 建屏、挪窗口都是真的：用 `--probe-screens` 建的实验屏按 Ctrl-C（`pkill -INT`）撤
- 远控的控制面板盖在画面上时，关面板别点它右上角的关闭：11-30 连连控疑似点穿到了画面后 rustdesk-snug 屏右上角的按钮。点面板外的空白处
- 连连控安卓端：`emu open ry.asklink.mobile/org.libsdl.app.Other.SplashActivity`；「Devices」页展开分组、点这台 Mac、点「Remote Control」即连上；控制面板在画面右下角齿轮，「Current Monitor」选屏，左下角切输入模式
- 端到端（测试版 rustdesk-snug 加模拟器）的步骤见 [端到端闭环](../../docs/end-to-end.md)，连连控那一轮的结果见 [连连控适配说明](../../docs/remotes/asklink.md#验证)
