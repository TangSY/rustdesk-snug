<div align="center">

**简体中文** · [English](README.en.md) · [日本語](README.ja.md)

<img src="Assets/AppIcon/AppIcon-1024.png" width="128" alt="rustdesk-snug 图标">

# rustdesk-snug

**Make Your Remote Mac Native on Any Device**

远程 Mac 的显示与操作增强<br>每台设备专属屏幕 · 触摸与桌面两种模式 · App 资源库

<p>已支持的远控<br><a href="https://github.com/rustdesk/rustdesk"><b>RustDesk</b></a>&emsp;&emsp;<a href="https://uuyc.163.com/"><img src="https://dl.zephyrxiang.com/snug/media/remote-uu.7b92201d.png" width="40" align="absmiddle" alt=""> <b>UU远程</b></a>&emsp;&emsp;<a href="https://github.com/kunkundi/crossdesk"><img src="https://dl.zephyrxiang.com/snug/media/remote-crossdesk.0ffdb226.png" width="40" align="absmiddle" alt=""> <b>CrossDesk</b></a>&emsp;&emsp;<a href="https://www.asklink.com"><img src="https://dl.zephyrxiang.com/snug/media/remote-asklink.3cf3e6ce.png" width="40" align="absmiddle" alt=""> <b>连连控</b></a></p>

[项目仓库](https://github.com/TangSY/rustdesk-snug) ![Apple Silicon · Intel](https://img.shields.io/badge/Apple%20Silicon%20%C2%B7%20Intel-%E9%80%9A%E7%94%A8-success) ![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue) [![许可证 MIT](https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-MIT-green)](LICENSE)

<p><sub>上游 Snug 的 Trendshift 记录</sub><br>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/daily?language=Swift" alt="Trendshift · Swift #1 Repository Of The Day" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/weekly?language=Swift" alt="Trendshift · Swift #1 Repository Of The Week" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/daily" alt="Trendshift #21 Repository Of The Day" width="250" height="55"></a>
</p>

[下载](#download) · [快速上手](#quick-start) · [专属屏幕](#screens) · [两种模式](#modes) · [触摸模式](#touch) · [桌面模式](#desktop) · [对比](#compare) · [限制](#limits) · [开发](#development)

<br>

<img src="https://dl.zephyrxiang.com/snug/media/hero-architecture.e4ceb0af.png" width="92%" alt="原理图：rustdesk-snug 在 Mac 上为手机、平板、电脑分别建立屏幕，经远控软件推送至各设备并铺满画面">
<p><sub>▶ <a href="https://dl.zephyrxiang.com/snug/media/phone-demo.a97e46d1.mp4">观看高清演示视频</a></sub></p>

</div>

<img src="https://dl.zephyrxiang.com/snug/media/notice-banner-zh.70ac0287.png" width="100%" alt="公告栏">

| 日期 | 公告 |
| :--- | :--- |
| **2026‑12‑02** | **新增 RustDesk 支持**：原版 [RustDesk](https://github.com/rustdesk/rustdesk) 连入 Mac 后可自动建立虚拟屏。切到该屏后可使用 App 资源库、窗口切换、截图与裁剪。触摸手势及滚动方式见 [RustDesk 使用说明](docs/remotes/rustdesk.md)。 |
| **2026‑12‑02** | ✨ **触摸 · 桌面两种模式**：每块屏幕可选触摸或桌面模式，与设备无关；iPad 接妙控键盘、手机接键盘鼠标时选用桌面模式，画面铺满无黑边，多窗口自由排布；参见[两种模式](#modes)。 |
| **2026‑11‑30** | 🆕 **新增连连控**：已支持 [连连控](https://www.asklink.com)，屏幕与 App 资源库同 UU远程；连连控的单指滑用于平移画面，滚动改为按住再拖，参见[原生手势](#原生手势)；首次使用参见[快速上手](#quick-start)。 |
| **2026‑11‑23** | 🆕 **新增 CrossDesk**：已支持免费、开源的远控软件 [CrossDesk](https://github.com/kunkundi/crossdesk)，屏幕、原生手势与 App 资源库同 UU远程；首次使用参见[快速上手](#quick-start)。 |
| **2026‑11‑18** | 💎 **致 UU远程 VIP 用户**：UU远程 自 2026 年 12 月 1 日起将多屏、虚拟屏等功能纳入 VIP。rustdesk-snug 基于虚拟屏架构，若你恰为 UU远程 VIP 用户，欢迎一试。 |
| **2026‑11‑18** | 🤝 **立场**：rustdesk-snug 为独立社区项目，与 UU远程 无商业关联。是否开通 VIP，请依自身对 UU远程 的需求决定，不必为 rustdesk-snug 专门开通。对接部分为可替换的适配层，欢迎提 PR 接入其他远控或 fork 自行适配，详见[开发](#development)。 |

> 承接自 [aoyamashou/UUyc-companion](https://github.com/aoyamashou/UUyc-companion)（UU远程伴侣，作者 AoyamaShou，MIT 许可），完整保留原作者的版权声明与提交历史。2.0 起以手机屏为核心重新设计，2.6 起扩展至平板与电脑，2.12 起每块屏幕可选触摸或桌面模式。

<br>

<h1 id="download">📥 下载</h1>

正式发布后，可从[本项目发布页](https://github.com/TangSY/rustdesk-snug/releases)下载 `rustdesk-snug-<版本>.dmg`。也可以[从源码安装](#development)。仅需在被控 Mac 安装 rustdesk-snug，控制端使用对应的远控客户端。

<details>
<summary>从「UU远程伴侣」迁移</summary>

两者同时运行会相互干扰，rustdesk-snug 启动时提示退出旧版。若曾在旧版中启用守护助手，请另行执行：

```bash
launchctl bootout gui/$(id -u)/com.corndog.uudisplay.watchdog-agent
rm ~/Library/LaunchAgents/com.corndog.uudisplay.watchdog-agent.plist
```

</details>

<br>

<h1 id="quick-start">🚀 快速上手</h1>

按所用远控操作；首次设置后，日常直接连接即可。

| 步骤 | <img src="https://dl.zephyrxiang.com/snug/media/remote-uu.7b92201d.png" width="20" align="absmiddle" alt=""> UU远程 | <img src="https://dl.zephyrxiang.com/snug/media/remote-crossdesk.0ffdb226.png" width="20" align="absmiddle" alt=""> CrossDesk | <img src="https://dl.zephyrxiang.com/snug/media/remote-asklink.3cf3e6ce.png" width="20" align="absmiddle" alt=""> 连连控 | RustDesk |
| :--- | :--- | :--- | :--- | :--- |
| 1. 远控 | Mac 与手机均安装 [UU远程](https://uuyc.163.com/) | Mac 与手机均安装 [CrossDesk](https://github.com/kunkundi/crossdesk) | Mac 与手机均安装 [连连控](https://www.asklink.com) | Mac 与手机均安装原版 [RustDesk](https://github.com/rustdesk/rustdesk) |
| 2. rustdesk-snug | 在 Mac 上安装并打开 rustdesk-snug，按欢迎页授予辅助功能权限（macOS 27 起名为「设备控制和数据访问」） | 同左 | 同左 | 同左 |
| 3. 屏幕 | 无需操作，连接后自动建立 | 在设置「屏幕」页开启「提前准备虚拟屏」，屏幕随即上线；再退出并重新打开 Mac 上的 CrossDesk | 在设置「屏幕」页开启「提前准备虚拟屏」，屏幕随即上线 | 启用默认手机屏，授权连接后自动建立 |
| 4. 手机 | 无需操作 | 鼠标模式选「绝对鼠标」（默认为「相对鼠标」） | 每次连接后，输入模式选「触控」（默认为「光标」） | 连接后选「触屏模式」，详见[触控与滚动设置](docs/remotes/rustdesk.md#本机验证) |
| 5. 连接 | 连接 Mac，在屏幕列表中选择「rustdesk-snug 手机屏」 | 连接 Mac，在悬浮菜单的「显示器」中选择「rustdesk-snug 手机屏」 | 连接 Mac，在控制面板中切换显示器，选末尾一项（列表不显示屏名） | 连接并授权后，在底部工具栏打开显示器列表，选择新建的手机屏 |
| 6. 使用 | 手机屏显示 App 资源库，轻点 App 或窗口即铺满全屏 | 同左 | 同左；滚动为按住约半秒再拖，参见[原生手势](#原生手势) | 在 App 资源库轻点窗口即可铺满 |

- **平板、电脑或横屏手机**：先在设置「屏幕」页添加对应屏幕，连接后选择该屏
- **键盘、鼠标操作**：将该屏切换为桌面模式，参见 [两种模式](#modes)
- **画质**：建议将远控画质调至最高；平板上仍偏软时，将分辨率调至「最清晰」，参见 [分辨率](#分辨率)
- **CrossDesk、连连控**：重启与重连的时机参见 [已知限制](docs/limitations.md)

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/welcome.17a77714.png" width="30%" alt="欢迎页：用法与辅助功能授权"> <img src="https://dl.zephyrxiang.com/snug/media/settings-general.c04ca618.png" width="30%" alt="设置「通用」页：开机启动、权限与软件更新"><br><sub>欢迎页 · 设置：通用</sub></p>

<br>

<h1 id="screens">📐 每台设备，专属屏幕</h1>

远控软件将整块桌面等比缩放至控制端：比例不符即留黑边，文字与控件随之缩小。rustdesk-snug 为每台控制端新增一块比例匹配的屏幕，按机型确定比例与尺寸；屏上的操作方式由[模式](#modes)决定，与设备无关。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/compare-uu-original.cf4158d1.png" width="36%" alt="UU远程 原版：整块桌面缩小显示于手机屏幕"> <img src="https://dl.zephyrxiang.com/snug/media/phone-claude-code.93e21d9d.png" width="36%" alt="rustdesk-snug：窗口铺满全屏，字号放大"><br><sub>同一内容 · 左：UU远程 原版 · 右：rustdesk-snug</sub></p>

| 屏幕 | 比例与尺寸 | 默认模式 |
| :--- | :--- | :--- |
| 手机 · 竖 / 横 | 按机型计算，避让远控工具栏，2 倍 HiDPI | 触摸 |
| 平板 · 横 / 竖 | 按机型计算，字号略大于平板原生 | 触摸 |
| 电脑 · 横 | 与控制端分辨率一致；带刘海的 MacBook 避让顶部，像素级对应 | 桌面 |

### 添加屏幕

最多 4 块，分别开关；暂不使用的屏幕关闭后，远程时不再建立。连接后在远控的屏幕列表中选择所需屏幕。

| 项目 | 说明 |
| :--- | :--- |
| 设备 | 手机、平板或电脑；决定比例与默认模式 |
| 型号 | 内置 19 个品牌的 785 款手机与 46 款平板，另含 13 款 Mac 与 9 种常见电脑分辨率；亦可自定义比例（如 9×20）或分辨率（如 1920×1080）。更换即时生效，无需重连 |
| 方向 | 竖屏或横屏，添加时选定；横竖兼用时各设一块，屏幕详情中一键添加另一方向 |
| 名字 | 显示于远控的屏幕列表，便于识别 |
| 模式 | 触摸或桌面，随时切换，参见 [两种模式](#modes) |

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-add-screen.f8d1c63d.png" width="46%" alt="添加屏幕：选定设备、方向、型号与名字"> <img src="https://dl.zephyrxiang.com/snug/media/phone-models.5507b361.png" width="30%" alt="型号页：当前机型、自定义比例与按品牌排列的机型"><br><sub>左：添加屏幕 · 右：型号按品牌排列，支持自定义比例</sub></p>

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-screens-remote.2478d370.png" width="43%" alt="rustdesk-snug 设置「屏幕」页：远程中的屏幕列表与设为主屏"> <img src="https://dl.zephyrxiang.com/snug/media/uu-screen-list.a161e201.png" width="46%" alt="UU远程 屏幕菜单：四块 rustdesk-snug 屏幕"><br><sub>左：rustdesk-snug 设置中的屏幕列表 · 右：远程时 UU远程 中的屏幕列表</sub></p>

> 无显示器的 Mac mini、Mac Studio：rustdesk-snug 屏幕取代系统默认屏幕，远程即获得按控制端分辨率建立的完整桌面。

### 分辨率

手机屏、平板屏默认按移动端字号定宽；需要一屏装下更多内容时，保持比例调高分辨率。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-resolution.7d1a561b.png" width="56%" alt="调整分辨率窗口：整屏预览、点数与清晰度、滑块"> <img src="https://dl.zephyrxiang.com/snug/media/phone-resolution.f16f53e9.png" width="25%" alt="屏上的分辨率页：预览、点数与清晰度、滑块"><br><sub>左：设置中的调整窗口（iPad 横屏）· 右：屏上的分辨率页</sub></p>

- **先预览，后生效**：拖动滑块仅改变预览；点「应用」约 0.5 秒生效，屏幕不掉线
- **最清晰**：滑块标出推送像素与控制端屏幕一致的一档；低于此档画面略软，高于此档仅增加内容
- **入口**：设置中屏幕详情的「分辨率 · 调整…」，或触摸模式屏幕上的「屏幕设置」；每块屏幕、横竖屏分别保存，更换型号后恢复默认

### 设为主屏

可选，默认不启用；位于设置「屏幕」页底部。所选屏幕常驻并作为 Mac 的主屏，UU远程、连连控每次连接即进入此屏，菜单栏、程序坞与原主屏窗口一并迁入。

- **影响**：程序坞、新开的窗口、系统提示与锁屏登录框均显示于此屏，本机不可见；远程时锁屏，可在控制端解锁。适用于未接显示器或以远程为主的 Mac
- **取消**：设置中改回「不改」、菜单栏「取消设为主屏」，或此屏「屏幕设置」中的「取消主屏」；回到 Mac 本机使用前请先取消
- **远程结束**：此屏及屏上的窗口原样保留，下次连接接续使用；取消设为主屏或退出 rustdesk-snug 后，窗口归位，主屏与排布自动还原

常驻的原因参见 [工作原理](docs/how-it-works.md#设为主屏)。

<br>

<h1 id="modes">🔀 两种模式</h1>

每块屏幕可选「触摸」或「桌面」模式，与设备无关：触摸模式面向手指操作，桌面模式面向键盘、鼠标与触控板。

| | ✋ 触摸 | 🖥 桌面 |
| :--- | :--- | :--- |
| 使用场景 | 手机竖握、横握；平板以手指或触控笔操作 | 电脑远程；iPad 接妙控键盘；手机、平板接键盘鼠标 |
| 窗口 | 单个窗口铺满整块屏幕 | 画面铺满、无黑边；多个窗口自由排布，保持原有大小 |
| 操作 | 支持触摸手势，各远控的操作见[原生手势](#原生手势) | 点按与拖动按鼠标处理，不转换手势 |
| 字号 | 终端与代码编辑器可单独调整，手机上默认放大 | 不调整，可在 App 中按 ⌘+ / ⌘− 缩放 |
| App 资源库 | 屏幕首页 | 左边缘小竖条打开 |
| 截图 | 支持 | 不支持 |
| 默认用于 | 手机、平板 | 电脑 |

- **随用法切换**：未选择时按设备类别；同一台 iPad，手指操作用触摸，接上妙控键盘改用桌面
- **三处切换，即时生效**：设置中的屏幕详情、触摸模式屏幕上的「屏幕设置」、桌面模式 App 资源库顶部；无需重新连接，切换前屏幕上的窗口先行还原

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-screen-settings.9617ffca.png" width="30%" alt="屏幕设置：模式、型号、分辨率与退出此屏幕"> <img src="https://dl.zephyrxiang.com/snug/media/settings-screen-detail.00631a7c.png" width="46%" alt="设置中的屏幕详情：型号、方向、分辨率与模式"><br><sub>左：触摸模式屏幕上的「屏幕设置」· 右：设置中的屏幕详情</sub></p>

<br>

<h1 id="touch">✋ 触摸模式</h1>

单个窗口铺满屏幕，触屏操作转换为 iPhone 手势；App 资源库为屏幕首页。

**使用场景**：手机竖握、横握；平板以手指或触控笔操作；外出等不便携带键盘鼠标的场合。

### App 资源库

在移动端管理 Mac 上的 App：查找、打开、切换、新建、关闭与退出，无需回到电脑前。

- **运行中**：每个运行中的 App 一张卡片，窗口列于其下；无论位于哪块屏幕、哪个桌面空间，全屏或最小化，均可在此找到
- **全部**：本机全部 App 的图标网格；轻点未运行的 App 即打开
- **搜索**：匹配 App 名称与窗口标题，支持中文、英文、拼音全拼与首字母，如「bwl」对应「备忘录」
- **左右两栏**：横屏手机与平板上，左栏为 App，右栏为所选 App 的窗口

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-library-running.222fe1ef.png" width="30%" alt="运行中：每个 App 一张卡片，窗口列于其下"> <img src="https://dl.zephyrxiang.com/snug/media/phone-library-all.97e5e2a0.png" width="30%" alt="全部：本机全部 App 的图标网格"> <img src="https://dl.zephyrxiang.com/snug/media/phone-library-search.379c0db4.png" width="30%" alt="搜索：输入 bwl 找到备忘录"><br><sub>运行中 · 全部 · 拼音首字母搜索</sub></p>

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-landscape-library.6c891790.png" width="52%" alt="横屏手机：App 资源库左栏为 App，右栏为所选 App 的窗口"> <img src="https://dl.zephyrxiang.com/snug/media/tablet-landscape-library.dabd1b2a.png" width="41%" alt="平板横屏：App 资源库左栏为 App，右栏为所选 App 的窗口"><br><sub>左右两栏 · 横屏手机 · 平板</sub></p>

| 操作 | 方式 |
| :--- | :--- |
| 打开 | 轻点窗口即铺满全屏；轻点 App，打开其最近使用的窗口 |
| 新建 | 轻点 App 卡片上的「新窗口」，按屏宽打开 |
| 关闭、退出 | 窗口右侧的关闭按钮、App 卡片上的「退出」，再次轻点确认；10 秒未退出时可强制退出；「是否存储」对话框显示于当前屏幕 |
| 返回 | 底部指示条返回 App 资源库；左上角「‹ App 名」返回当前窗口 |
| 屏幕设置 | 右上角「屏幕设置」：模式、型号、分辨率；底部「退出此屏幕」，窗口归位、屏幕移除，下次远程恢复 |

### 窗口铺满

所选窗口铺满整块屏幕，另选窗口时原窗口自动归位。适用于任意 App，不绑定特定 AI：终端中的 Claude Code、ChatGPT 桌面版中的 Codex，体验与电脑前一致。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/ipad-landscape-vscode.7524622f.png" width="56%" alt="iPad 横屏：VS Code 铺满全屏，字号放大"> <img src="https://dl.zephyrxiang.com/snug/media/ipad-portrait-safari.22fa3ccc.png" width="27%" alt="iPad 竖屏：Safari 铺满全屏"><br><sub>iPad · 横屏 · 竖屏</sub></p>

**设有最小宽度的 App**：先按屏宽铺开；无法再缩窄时，屏幕切换至恰好容纳的分辨率，等比缩放、完整显示，点按位置准确。此类窗口文字略小，可双指放大。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-chatgpt.a28ef053.png" width="36%" alt="ChatGPT 桌面版中的 Codex 铺满 rustdesk-snug 手机屏"> <img src="https://dl.zephyrxiang.com/snug/media/phone-fit-settings.4e526ad6.png" width="36%" alt="设有最小宽度的系统设置完整铺满手机屏"><br><sub>左：ChatGPT 桌面版中的 Codex（文件链接已打码）· 右：设有最小宽度的系统设置，仍完整铺满</sub></p>

### 原生手势

远控移动端多沿用触控板的手势逻辑；rustdesk-snug 在触摸模式的屏幕上按触屏习惯重新映射，本机触控板与鼠标不受影响。

| 触屏操作 | UU远程 原版 | rustdesk-snug · UU远程、CrossDesk | rustdesk-snug · 连连控 | rustdesk-snug · RustDesk |
| :--- | :--- | :--- | :--- | :--- |
| 单指滑动 | 鼠标拖拽，易误选文字 | 页面滚动，松手保留惯性 | 不可用：连连控用于平移画面 | rustdesk-snug 列表内惯性滚动，Mac App 内为鼠标拖拽 |
| 长按后拖动 | 鼠标拖拽 | 拖选文字 | 页面滚动，松手保留惯性 | 连接 Mac 时，客户端省略长按后的移动事件 |
| 长按松开 | 普通点击 | 右键菜单 | 右键菜单（按住约 1 秒） | 达到长按阈值即发送右键 |

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-demo.2cee4e81.webp" width="30%" alt="实机演示：打开窗口、弹出键盘输入命令、恢复会话、单指滚动、返回列表"> <img src="https://dl.zephyrxiang.com/snug/media/phone-context-menu.997dd70f.png" width="30%" alt="长按调出右键菜单"><br><sub>单指滚动 · 长按调出右键菜单</sub></p>

手机端须选：CrossDesk「绝对鼠标」，连连控「触控」；参见 [快速上手](#quick-start)。

- **RustDesk** 手机端选「触屏模式」，并打开 rustdesk-snug 的「手势」，即可单指滚动 rustdesk-snug 列表。在 Mac App 内，若三指滑被手机系统占用，切到「鼠标模式」并开启「显示虚拟鼠标」，用悬浮滚轮的上下箭头滚动。

### 字号放大

- **自动放大**：Ghostty、终端、iTerm2、VS Code、Cursor、Zed 铺满时自动放大，按 App 分别记忆；窗口卡片上 A− / A+ 随时调整
- **手机、平板两档**：手机默认放大 2 级，平板默认不放大；电脑屏幕使用触摸模式时按平板计。默认级数在设置「触控」页调整
- **其他 App**：rustdesk-snug 不代为调整，原位置写明原因及自行缩放的方法

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-zoom-note.8949968f.png" width="30%" alt="无法调整字号的 App：原位置写明原因与自行缩放的方法"> <img src="https://dl.zephyrxiang.com/snug/media/phone-zoom-why.c583b276.png" width="30%" alt="调整字号：各类 App 调整或不调整的原因"><br><sub>左：无法调整时写明原因与方法 · 右：「为什么？」逐类说明</sub></p>

### 截图

在设置「触控」页开启后，底部指示条左侧显示相机键：轻点即截取铺满屏幕的窗口原画，存入 Mac 剪贴板，不受远程画质压缩影响；左下角缩略图轻点进入裁剪。默认关闭；开启需另行授予「录屏与系统录音」权限（macOS 14 为「屏幕录制」）。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-screenshot-thumbnail.3dfb4e94.png" width="30%" alt="截图后左下角显示缩略图"> <img src="https://dl.zephyrxiang.com/snug/media/phone-screenshot-crop.0bd33902.png" width="30%" alt="裁剪：拖动四角或四边收窄选区"><br><sub>左：截图后显示缩略图 · 右：轻点进入裁剪</sub></p>

<br>

<h1 id="desktop">🖥 桌面模式</h1>

画面铺满控制端屏幕，去除远控画面上下、左右的黑边，文字更大、更清晰；多个窗口自由排布，键盘、鼠标与触控板照常使用。

**使用场景**：电脑远程；iPad 接妙控键盘；手机、平板接蓝牙键盘鼠标。

### 去黑边、字更大

远控原版将整块桌面缩小显示于控制端，留有黑边，文字随之变小。rustdesk-snug 屏幕按控制端确定比例与尺寸，以 2 倍 HiDPI 渲染：画面铺满、无黑边，文字放大而不失清晰。电脑屏幕与控制端分辨率一致，带刘海的 MacBook 避让顶部区域，像素级对应，文字与本机一致。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/macbook-uu-original.4c593493.png" width="46%" alt="MacBook Air 上的 UU远程 原版：4K 屏画面上下留黑边，文字缩小"> <img src="https://dl.zephyrxiang.com/snug/media/macbook-snug.32bf15ab.png" width="46%" alt="MacBook Air 上的 rustdesk-snug 桌面模式：同一窗口铺满，文字与本机一致"><br><sub>同一窗口 · 左：UU远程 原版 · 右：rustdesk-snug 桌面模式</sub></p>

> 电脑远程去黑边源自 Snug 的前身 [UUyc-companion](https://github.com/aoyamashou/UUyc-companion)（UU远程伴侣，作者 AoyamaShou）。Snug 沿用这一能力，改为新增屏幕：原有屏幕保持不变，主屏默认不变。

### App 资源库

屏幕左边缘的小竖条，轻点即开；远端无法看到其他屏幕、无法拖动窗口时，以此切换与移入窗口。

- **按位置分组**：运行中的窗口分为「此屏幕」「其他位置」「无窗口」三组，组名即操作：切换、移到此屏幕、打开；其他位置的窗口写明所在屏幕
- **一键还原**：移入的窗口在「此屏幕」一组中还原至原处
- **顶部**：写明屏幕名称与模式，一键切换到触摸模式；全部、搜索同触摸模式

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/desktop-library-panel.e3156ec6.png" width="38%" alt="桌面模式 App 资源库：左边缘小竖条打开，窗口按所在位置分组，一键切换、移到此屏幕、还原"><br><sub>桌面模式：左边缘小竖条打开 App 资源库</sub></p>

<br>

<h1 id="compare">🆚 与其他方案的对比</h1>

| 方案 | 局限 | rustdesk-snug |
| :--- | :--- | :--- |
| **AI 助手的远程控制** | 如 Claude Remote Control、ChatGPT 中的 Codex，仅限自家 AI 的会话 | 适用于任意终端与 App，参见 [窗口铺满](#窗口铺满) |
| **UU远程 自带终端** | 运行于 UU远程 自身的 tmux，独立于本机终端，无法接续电脑上进行中的工作 | 直接使用 Mac 现有的终端窗口 |
| **显示器欺骗器、虚拟屏工具** | 单一比例，换设备即留黑边；无触屏手势与窗口管理 | 每台设备专属屏幕；触摸模式配原生手势，两种模式均配 App 资源库 |

<br>

<h1 id="isolation">🔒 隔离与还原</h1>

- **远程结束即还原**：窗口归位、字号复原，rustdesk-snug 屏幕随之移除；设为主屏的屏幕、提前准备的屏幕保留
- **仅改动 rustdesk-snug 屏幕**：不关闭任何屏幕，不改动其他窗口；未切换至 rustdesk-snug 屏幕时，远控与原版一致；主屏默认不变
- **先记录，后改动**：预先记录窗口原始位置与字号，rustdesk-snug 意外退出后亦可还原；在移动端直接关闭的窗口，App 下次以 rustdesk-snug 屏幕尺寸打开时自动归位并复原字号
- **撤屏前清场**：在 rustdesk-snug 屏幕上直接打开的窗口，撤屏前移至主屏
- **无响应时保持原状**：App 暂无响应时不强行移动窗口，并在屏上说明原因
- **不收集数据**：除检查更新外不连接任何服务器；截图仅存入本机剪贴板，不留存

<br>

<h1 id="limits">🚧 已知限制</h1>

依赖 macOS 未公开接口，系统大版本更新后可能失效。rustdesk-snug 为非官方软件，与 RustDesk、UU远程、CrossDesk、连连控及其开发者均无关，远控更新后部分功能可能受影响。各远控的识屏方式、手势差异等其余限制及对应办法，参见 [已知限制](docs/limitations.md)。

<br>

<h1 id="development">🔧 开发</h1>

**从源码构建**（需要 Xcode 与 Swift 6）

```bash
git clone https://github.com/TangSY/rustdesk-snug.git
cd rustdesk-snug && ./rustdesk-snug dev install
```

开发、发布与运营统一由命令行 `rustdesk-snug` 完成：命令按分组组织，各分组自带说明；生成的文件统一存放于 `.rustdesk-snug/`，不纳入版本控制。

```
rustdesk-snug
├── dev       门禁、测试版、安装、远控兼容自检、实验台
├── release   打包、公证，发布至 GitHub 与国内源
├── ops       README 图片与视频、下载量
└── self      装上、去掉 rustdesk-snug 命令
```

```bash
./rustdesk-snug self link           # 装上 rustdesk-snug 命令，此后任意目录均可直接使用（不安装依赖，不改动 shell 配置）
rustdesk-snug dev check             # 门禁：适配层边界、命令行自检，再构建并运行全部测试
rustdesk-snug dev install           # 构建、安装并打开
rustdesk-snug dev remote-check uu   # 远控更新后的兼容自检
rustdesk-snug release ship          # 发布：门禁 → 公证 → GitHub Release 与国内源 → 两处核对
```

- 代码分三层：`RustDeskSnugCore`（纯逻辑）→ `RustDeskSnugSystem`（系统接口）→ `rustdesk-snug`（界面）。RustDesk、UU远程、CrossDesk 和连连控的适配器位于 `Sources/Remotes`。
- 正式版本可通过 GitHub Actions 签名、公证并发布，触发条件见[开发文档](docs/development.md#自动构建与发布)。
- 全部命令、发布流程、启动参数与数据位置：[开发文档](docs/development.md)
- 连接判定、窗口移动与手势翻译：[工作原理](docs/how-it-works.md)

**接入其他远控**：架构已调整就绪，核心不依赖任何一家远控，接一家新的只加它自己的适配器。欢迎提 PR 接入，或 fork 后自行接入：[接入新的远控](docs/remotes/README.md)

<br>

<h1 id="uninstall">🧹 卸载</h1>

1. 在菜单栏退出 rustdesk-snug（窗口先行还原）
2. 将「应用程序」中的 rustdesk-snug 移至废纸篓
3. 可选：删除设置与日志 `rm -rf ~/Library/Application\ Support/rustdesk-snug ~/Library/Logs/rustdesk-snug.log*`
4. 可选：在系统设置「辅助功能」中移除 rustdesk-snug；开启过截图的，一并在「录屏与系统录音」中移除

<br>

<h1 id="thanks">🙏 致谢</h1>

感谢上游 [zephyr4123/snug](https://github.com/zephyr4123/snug)。

<br>

<h1 id="stars">⭐ Star 趋势</h1>

<p align="center"><a href="https://www.star-history.com/#TangSY/rustdesk-snug&Date"><picture><source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date&theme=dark"><source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date"><img src="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date" width="80%" alt="rustdesk-snug 的 GitHub Star 数随时间的变化"></picture></a></p>

<br>

<h1 id="license">📄 许可证</h1>

[MIT](LICENSE) © 2026 AoyamaShou，© 2026 zephyr4123
