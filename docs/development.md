# macOS 开发、构建与发布

本地项目目录和 SwiftPM 包名为 `rustdesk-snug`。在仓库根目录使用 `./rustdesk-snug`。macOS 应用包和可执行文件分别为 `rustdesk-snug.app` 和 `rustdesk-snug`，SwiftPM 界面目标为 `RustDeskSnug`。Windows 有独立构建和验收流程，见 [Windows 被控端](../windows/README.md)。

本项目的 Git 远端 `origin` 和 GitHub 发布使用 [TangSY/rustdesk-snug](https://github.com/TangSY/rustdesk-snug)。`upstream` 用于对照 Snug 源码。

macOS 应用标识为 `local.rustdesk-snug`。设置和日志分别使用 `~/Library/Application Support/rustdesk-snug/` 和 `~/Library/Logs/rustdesk-snug.log`。使用过上游应用的 Mac 首次安装时需向新应用授予权限，并在需要时开启它的登录启动。

## 命令行

开发、发版、运营都用仓库根目录的 `rustdesk-snug`：`rustdesk-snug <分组> <命令> [参数]`。`rustdesk-snug help` 列出分组，`rustdesk-snug <分组>` 列出分组里的命令。在仓库根目录直接用 `./rustdesk-snug`；运行一次 `./rustdesk-snug self link` 后，任何目录都能直接敲 `rustdesk-snug`（只在 `~/.local/bin` 放一个指向本仓库的软链，不安装依赖、不改 shell 配置，`rustdesk-snug self unlink` 即去掉）。

| 命令 | 作用 |
| :--- | :--- |
| `rustdesk-snug dev check` | 门禁。先查 [RustDesk 适配层边界](remotes/README.md#适配层边界)与命令行自身（语法、各分组的帮助、模块变量的写法），再构建全部产物、运行全部测试（Swift Testing，以及 `cli/tools/` 中的 Python 单测），任一步骤失败即以非零状态退出 |
| `rustdesk-snug dev app` | 生成测试版 `.rustdesk-snug/build/rustdesk-snug.app`（通用二进制）并签名 |
| `rustdesk-snug dev install` | 生成 App、安装至「应用程序」并打开；正在运行的 rustdesk-snug 会先正常退出，窗口先行归位 |
| `rustdesk-snug dev remote-check rustdesk [小时]` | RustDesk 兼容自检（只读）。回看最近几小时的本机会话记录，默认 4 小时 |
| `rustdesk-snug dev lab <命令>` | 实验台：安卓模拟器当控制端、录被控 Mac 的信号，见 [实验台](../cli/lab/README.md)；怎么用它闭环验证见 [端到端闭环](end-to-end.md) |
| `rustdesk-snug release dist` | 生成可分发的 `.rustdesk-snug/dist/<版本>/rustdesk-snug-<版本>.dmg`：Developer ID 签名，App 与 dmg 分别公证并装订票据；再将公证后的 App 打成应用内更新用的 `rustdesk-snug-<版本>.pack` |
| `rustdesk-snug release ship` | 从本机发布：前置检查 → check → dist → 生成 `update.json` → 上传并校验 GitHub Release 草稿 → 公开并核对下载地址，配置国内源时一并上传和核对 |
| `rustdesk-snug release mirror <版本>` | 将 GitHub 上已公开的版本补传至国内源：安装包从 GitHub 下载，校验一致后上传；有应用内更新文件的版本一并补传 |
| `rustdesk-snug ops media <文件…>` | 将 README 使用的图片与视频上传至国内源并输出地址；视频仅重新封装（不重新编码），并去除录制时间、地点等元数据 |
| `rustdesk-snug ops camo` | README 的图在 GitHub 上显示为空白时：经 GitHub 图片代理（camo）逐张核对内容指纹，坏的清掉 camo 的缓存重取；成因与判法见 `cli/tools/camo.py` 开头 |
| `rustdesk-snug ops stats` | 统计安装包下载量（只读）：先同步国内源的 CDN 访问日志，再将 GitHub Release 与国内源分别计算后相加，扣除自测；口径见下文「国内源」中的「下载量」 |
| `rustdesk-snug self link` / `unlink` | 装上 / 去掉 `rustdesk-snug` 命令 |

**目录**：依赖单向，入口 → 分组 → 共用部件 → `common`，分组之间互不加载。

| 位置 | 内容 |
| :--- | :--- |
| `rustdesk-snug` | 入口：只做分发 |
| `cli/commands/` | 每个分组一个文件（`dev`、`release`、`ops`、`self`），各自定义 `group_main` |
| `cli/lib/` | 分组共用的部件，用 `use` 按需加载：`common`（常量、输出、本机配置、版本号）、`sign`（签名）、`app`（打 App）、`gate`（门禁）、`cos`（国内源） |
| `cli/tools/` | 独立的小程序：上传国内源的 `cos.py`、统计下载量的 `download_stats.py`（含单测）、门禁读 `Package.swift` 的 `package_targets.py` |
| `cli/lab/` | 实验台及其小工具 |

- 新增分组：在入口的 `GROUP_SUMMARY` 中登记，再写 `cli/commands/<分组>.zsh`；两边对不上时门禁报错
- 模块在函数中加载，顶层变量一律用 `typeset -g`（`readonly` 在函数中定义的是局部变量，函数返回即失效），门禁会查
- 命令参数中的相对路径按敲命令时所在的目录解析

**生成的文件**都在仓库内的 `.rustdesk-snug/`（整体不纳入版本控制）；Swift 的编译缓存仍在 SwiftPM 固定的 `.build/`。

| 位置 | 内容 |
| :--- | :--- |
| `.rustdesk-snug/build/rustdesk-snug.app` | 测试版；出包时也在这里组装 |
| `.rustdesk-snug/dist/<版本>/` | 可分发的安装包与它出自哪个提交，`ship` 中断后重跑时复用 |
| `.rustdesk-snug/machine.env` | 本机配置（见下） |
| `.rustdesk-snug/venv/` | 上传国内源用的 Python 环境，依赖锁定在 `cli/tools/cos-requirements.txt`，缺失时自动安装 |
| `.rustdesk-snug/lab/`、`.rustdesk-snug/android-sdk/` | 实验台的录制、截图、小工具与安卓 SDK |

**环境要求**：Xcode 与 Swift 6。

[macOS 构建与验收](../.github/workflows/macos.yml)在分支推送、拉取请求和手动触发时运行，使用与发布流程相同的 Xcode 26.3，执行完整门禁并构建 ad-hoc 签名的测试版。运行只需要仓库读取权限。

**签名**：钥匙串中有唯一一张「Developer ID Application」证书时自动使用；否则采用 ad-hoc 签名，此时每次重新构建后都需要重新授权辅助功能。

## 自动构建与发布

[macOS 与 Windows 构建发布](../.github/workflows/release.yml)在 `TangSY/rustdesk-snug` 运行。手动运行该工作流可验收 macOS 构建并下载 `rustdesk-snug-ad-hoc`。Windows 伴侣可单独手动运行 [Windows 伴侣构建](../.github/workflows/windows.yml)验收。

正式发布前，在仓库 **Settings → Environments → `release-signing`** 将部署来源限制为发布标签 `v*`，并配置下列环境 Secrets。在仓库的 **Settings → Secrets and variables → Actions → Variables** 配置 `APPLE_DEVELOPER_TEAM_ID`，值为签名证书所属团队的 Team ID。已经分发过本项目安装包时，后续更新须沿用原签名团队。

| Actions secret | 内容 |
| :--- | :--- |
| `APPLE_DEVELOPER_ID_P12_BASE64` | 含 Developer ID Application 证书和私钥的 `.p12`，以 Base64 编码 |
| `APPLE_DEVELOPER_ID_P12_PASSWORD` | 可选。填写导出 `.p12` 时使用的密码。空密码导出的 `.p12` 可以省略此项 |
| `APPLE_ID` | 有权为该团队提交公证的 Apple 账号登录邮箱 |
| `APPLE_APP_SPECIFIC_PASSWORD` | 在该 Apple 账号的「登录与安全 → App 专用密码」中生成的密码 |

签名任务将 `.p12` 导入临时钥匙串。空密码的 `.p12` 会先用运行器临时生成的密码重新封装。任务使用 Apple 账号、App 专用密码和 Team ID 创建公证档案，打包时先签名，再提交公证。任务结束后删除临时钥匙串及其中的档案。

1. 在本地与 `origin` 核对候选版本号是否已被使用，再更新仓库根目录的 `VERSION`，将对应提交合入 `main`。本仓库继承的 `v2.11.0` 指向上游 Snug，保留该历史标签。可用 `git tag --list v2.12.0` 和 `git ls-remote --exit-code --tags origin refs/tags/v2.12.0` 核对示例版本。本地无输出且远端查询返回 2，表示双方均无此标签。
2. 在该提交打附注标签并推送到 `origin`，例如 `git tag -a v2.12.0 -m "rustdesk-snug 2.12.0：更新说明"` 和 `git push origin v2.12.0`。标签必须与提交内的 `VERSION` 一致。Release 正文与 App 内的更新日志都取自标签说明，App 会从标题去掉「rustdesk-snug <版本>：」前缀并省略「安装」一节。
3. 发版门禁通过后，流水线在 `macos-15` 上用 Xcode 26.3 构建并公证 arm64/x86_64 通用 App 和 DMG，同时在 `windows-2025` 上测试并打包 Windows x64 伴侣。两边成功后，发布任务校验签名、公证票据及所有附件的 SHA-256，再公开同一个 GitHub Release，并核对下载地址和更新包的 HTTP 字节范围请求。写权限只交给发布任务。

GitHub Release 提供 macOS 的 `rustdesk-snug-<版本>.dmg`、`rustdesk-snug-<版本>.dmg.sha256`、`rustdesk-snug-<版本>.pack`、`update.json`，以及 Windows 的 `rustdesk-snug-windows-x64.zip` 和 `rustdesk-snug-windows-x64.zip.sha256`。Windows 附件为伴侣开发版。启用 [Windows 驱动发布配置](../windows/README.md#构建与打包) 后，工作流会同时提供 `rustdesk-snug-iddcx-x64.zip` 和对应摘要，可使用项目开发证书在流水线签名，或校验已有的外部生产签名包。组件依赖和系统要求见 [Windows 指南](../windows/README.md#系统要求)。若最后一步失败，在 Actions 选择 **Re-run failed jobs** 复用已构建的产物。草稿中已有内容相同的附件会复用。补传前后都核对完整附件清单和服务端摘要，通过后才公开。已公开的版本禁止覆盖。

多个标签可并行构建和签名，公开草稿按 GitHub Actions 发布队列依次执行。新草稿直接使用创建接口返回的 Release ID 上传附件、核对摘要和公开版本，无需等待按标签查询的列表更新。旧标签较晚完成时，仍可从该版本的 Release 下载，固定的「最新版」下载和更新地址继续指向较新的版本。

启用国内源时，在仓库 Actions variables 配置 `RUSTDESK_SNUG_DOWNLOAD_BASE`，使打包时写入 CDN 地址。GitHub 版本公开后，从配置好 COS 的机器执行 `rustdesk-snug release mirror <版本>`，补传安装包和应用内更新文件。

### 本机发布与验收

本机仍可用 `rustdesk-snug release ship` 发布到 GitHub 和已配置的国内源。签名、公证或上传前可先用 `rustdesk-snug dev check` 运行完整门禁，再用 `MAC_SIGNING_IDENTITY=- ./rustdesk-snug dev app` 核对通用测试包。配置 Developer ID 和公证档案后，`./rustdesk-snug release dist v<版本>` 可在匹配标签的干净工作区生成并校验完整发布产物，产物在 `.rustdesk-snug/dist/<版本>/`。从该目录执行 `shasum -a 256 -c SHA256SUMS` 可复核四个附件的哈希。

本机 `ship` 中断后可重新执行，出自当前提交的包会复用。生成更新清单时会重新核对更新包各块的 SHA-256。若 GitHub 草稿附件与本机产物不同，先核对产物来源；如果 GitHub Release 已公开，使用新的版本号发布变更。国内源已有且内容一致的文件会跳过。

**本机配置**存放在不纳入版本控制的 `.rustdesk-snug/machine.env`（模板为 `cli/machine.env.example`），只记录名称，不存放密钥：

| 键 | 含义 |
| :--- | :--- |
| `MAC_SIGNING_IDENTITY` | 签名证书；`-` 表示 ad-hoc |
| `MAC_NOTARY_PROFILE` | `xcrun notarytool store-credentials` 存储的公证档案名 |
| `MAC_SIGNING_TEAM_ID` | 可选，验收签名时核对的 Apple Developer Team ID |
| `GH_CONFIG_DIR` / `GITHUB_ACCOUNT` | 发布所用的 GitHub 账号 |
| `RUSTDESK_SNUG_DOWNLOAD_BASE` | 可选，CDN 的 HTTPS 基址，以 `/rustdesk-snug` 结尾 |
| `COS_BUCKET` / `COS_REGION` | 国内源所在的 COS 桶与地域 |
| `COS_CREDENTIAL` / `COS_SECRETS_LOADER` | 腾讯云密钥的凭据名与按需加载器（提供 `withkey`），上传与拉取访问日志共用；环境中已有 `TENCENTCLOUD_SECRET_ID` / `TENCENTCLOUD_SECRET_KEY` 时可留空 |

## 国内源

配置 `RUSTDESK_SNUG_DOWNLOAD_BASE` 和 COS 桶后，安装包与 README 媒体可经本项目的 CDN 分发。桶为私有，仅允许 CDN 读取。

| 路径 | 内容 | 缓存 |
| :--- | :--- | :--- |
| `v<版本>/rustdesk-snug-<版本>.dmg`、`.sha256` | 各版本安装包，发布后不再更改 | 一年 |
| `v<版本>/rustdesk-snug-<版本>.pack`、`update.json` | 应用内更新所用的分块包及其说明（见下文「应用内更新」） | 一年 |
| `latest/rustdesk-snug.dmg` | 国内源的最新版下载地址，只向更新的版本切换，下载文件名带版本号 | 5 分钟 |
| `latest/update.json` | App 启动时检查的地址，只向更新的版本切换 | 5 分钟 |
| `media/<名称>.<指纹>.<后缀>` | README 的图片与视频，内容变化时地址随之变化 | 一年 |

- 每个对象记录 sha256：重复上传时内容一致即跳过，不一致即拒绝
- 上传与拉取访问日志使用的 Python 环境位于 `.rustdesk-snug/venv`（不纳入版本控制），依赖版本锁定在 `cli/tools/cos-requirements.txt`，缺失时自动安装
- GitHub 的 README 不播放外链视频：README 中的动态演示使用动图，完整视频以链接形式提供

**下载量**（`rustdesk-snug ops stats`，同步日志位于 `cli/tools/cdn_logs.py`，计算位于 `cli/tools/download_stats.py`，单测随 `rustdesk-snug dev check` 运行）

- GitHub Release：只计 `.dmg`。`update.json`（App 检查更新）、`.sha256` 与 `.pack` 的下载数单独列出，不计入；每个版本扣除一次 `ship` 从下载地址的核对
- 国内源：读取 CDN 访问日志，按「传输字节 ÷ 安装包大小」折算为完整下载次数，同一 IP 同一天最多计一次；`latest/rustdesk-snug.dmg` 按当时最新的版本折算
- 每次运行先将下载域名的 CDN 访问日志（按小时分文件，国内与海外分开）同步到 `.rustdesk-snug/stats/logs/`，只下载未缓存或大小与 CDN 不一致的文件，需要腾讯云密钥。首次运行补齐 CDN 保留的 30 天，之后每次只下载新增的一两份；缓存长期保留，因此每月至少运行一次即可连续统计。日志含用户 IP，只存放在本机。日志最后一行超过 6 小时时会提示 CDN 日志延迟
- 自测来源：每次运行记录的本机出口（只存 IP 的 sha256，位于 `.rustdesk-snug/stats/self-ips.json`），以及用 curl 拉取版本目录下 `update.json` 或 `.pack` 的来源（仅 `ship` / `mirror` 核对时如此）。直接下载媒体或安装包的请求按常规访问统计

## 应用内更新

应用从本项目的 GitHub Release 检查更新。启用国内源时，两处发布的更新文件内容相同：

- `rustdesk-snug-<版本>.pack`：将 App 按内容切块（FastCDC，平均 128 KiB），去重后逐块 LZMA 压缩，首尾相接
- `update.json`：版本号、2.1.0 以来各版本的更新日志，以及清单（每块在包中的位置、每个文件由哪几块组成）

App 将本机已安装的 rustdesk-snug 按同样方式切块，只按字节范围从最新的包中读取本机缺少的块，因此从支持该格式的本项目旧版本可以直接升到最新版，无需逐版本的补丁。格式与打包逻辑位于 `RustDeskSnugCore/Update`，发布工具 `rustdesk-snug-release`（`Sources/RustDeskSnugRelease`）与 App 共用同一份实现：`dist` 时打包，并照清单拼装、核对签名，通过后才交出；`ship` 时生成 `update.json`。

## RustDesk 兼容自检

RustDesk 更新后，连接 Mac 并切到 rustdesk-snug 屏，再运行 `rustdesk-snug dev remote-check rustdesk`。自检核对已授权入站桌面会话、捕获屏和版本。详情见 [RustDesk 诊断](remotes/rustdesk.md#诊断)。

## 代码结构

下列目标构成 macOS 应用：

| 目标 | 内容 |
| :--- | :--- |
| `RustDeskSnugCore` | 会话、屏幕调度、分辨率、手势、截图状态、窗口还原记录、配置与更新包格式 |
| `RustDeskSnugSystem` | macOS 建屏撤屏、显示器配置、辅助功能、窗口与输入事件、截图 |
| `RemoteRustDesk` | RustDesk 会话和捕获信号的映射、兼容自检的纯逻辑 |
| `RemoteRustDeskSystem` | 核验 RustDesk 进程，读取本机 IPC 和捕获日志 |
| `Dock`、`DockSystem` | 程序坞限制与屏幕排列，由 App 调用，`DockTests` 覆盖底边与侧边布局 |
| `RustDeskSnug` | 设置、App 资源库、触摸模式和桌面模式界面、应用内更新 |

`RustDeskSnug/App/Remotes.swift` 接入 RustDesk 适配器。`RustDeskSnugRelease` 和应用共用 `RustDeskSnugCore` 的更新包实现。`RustDeskSnugCoreTests` 覆盖核心逻辑，`RemoteRustDeskTests` 覆盖 IPC、会话与捕获日志回放，`RemoteContractTests` 覆盖适配器承诺的行为。

`RustDeskSnugCore` 的目录依赖单向：`Model`（屏的身份 `ScreenID`、设备的类别和数值等纯值类型）← `Config`、`Persistence` ← `Screens`。配置怎么翻成屏的身份和比例只在 `ScreenPlan` 写一处。

屏幕调度在 `RustDeskSnugCore/Screens`，分四块，依赖单向：

| 类型 | 管什么 |
| :--- | :--- |
| `ScreenPlan` | 纯函数：按配置和远程状态算出这一刻要哪几块屏（`ScreenWish`；设为主屏的那块不在远程也要，即常驻），每块用什么模式（`ScreenBehavior`：触摸或桌面，即有没有面板、翻不翻译手势、铺不铺满、调不调字号）。模式只在这里定：拨过开关按开关，没拨过按型号的类别；下游只认它、不认类别，`DeskState` 把它发布给界面 |
| `ScreenSet` | 屏幕拓扑的唯一来源：加屏、撤屏、换档、换比例、重试、最短在线时间、设为主屏与还原排列 |
| `Desk`、`TouchDesk`、`DesktopDesk`、`DeskCore` | 一块屏上的事，按模式分两种，都实现协议 `Desk`：`TouchDesk` 铺满、换档、字号、换窗口（还原记录 `placed/<屏 id>.json`），`DesktopDesk` 只挪过来居中，可以好几个（挪过来的窗口一个一份）。两种共用的身份、状态（`DeskState`，`mode` 带各自的那部分）、排号（`DeskCore.Ticket`）、提示、按账放回在 `DeskCore`，各模式组合它、不继承。跨屏转交经 `lend` 交出 `Handover` |
| `DeskSet` | 管所有 `Desk`：在同一条 `SerialLane` 上排队，处理跨屏的事（窗口从一块屏转到另一块、退出 App 时各屏归位、撤屏前清场、在手机上退出某块屏、换模式时先放回窗口再换一种 `Desk`）；只属于一种模式的动作才认具体是哪种；留下的账交给 `LeftBehindLedger`，盯退出和关窗交给 `RequestWatcher` |

`AppController` 定期把 RustDesk 的观测交给会话层（`RemoteSession`），再按会话状态调 `ScreenPlan.wishes` 交给 `DeskSet.setWishes`（结论没变就什么都不做），界面只读 `AppState.desks`（每块屏的状态）。

设计令牌：`design/design-tokens.json` 是界面数值的唯一来源。`Sources/RustDeskSnug/UI/DesignTokens.swift`（`MacTokens`、`TouchTokens`、`MotionTokens`）由测试生成，不手改；`DesignTokensTests` 校验两边一致。改了令牌后重新生成：

```bash
RUSTDESK_SNUG_WRITE_TOKENS=1 swift test --filter DesignTokensTests
```

手势翻译分两半：`RustDeskSnugCore/Touch` 是纯状态机，一次手势只认一块范围 `TouchRegion`（位置与缩放倍数），不依赖哪块屏；`RustDeskSnugSystem` 中 `TouchTap` 负责监听线程，持有每块屏的范围，按下时按落点选定这次手势用哪一块，`TouchEvents` 负责读入与拼装事件。`AppController` 只决定范围：开着手势时，在已确认捕获的触摸模式屏内设置手势范围。裁剪期间暂停该屏的手势翻译。新增一种手势时，在状态机里加判定与 `TouchCommand`，在 `TouchEvents` 里拼装要补发的事件，再在 `TouchTap` 按命令分派处补上一支。

## 启动参数

参数有误时会打印用法。

| 参数 | 作用 |
| :--- | :--- |
| `--render-<界面> <目录>` | 将界面渲染为 PNG：`settings` / `welcome` / `about` / `menu` / `screens` / `library` / `update`（不启动监控，不改动屏幕）。`screens` 是触摸模式屏上的面板，覆盖手机竖横、平板竖横；`library` 是桌面模式的 App 资源库浮层和小竖条 |
| `--preview-screens` | 正常启动，但不等待连接即创建屏幕列表中开着的屏，无需控制端即可查看屏上的列表（**会真实创建屏幕**；设了主屏的同样会设） |
| `--dump-remote rustdesk` | 打印 RustDesk 的本机授权会话计数、捕获屏与在线显示器 |
| `--check-remote <远控> [小时]` | 远控兼容自检（`rustdesk-snug dev remote-check` 调用）：输出报告，有问题时以非零状态退出；回看默认 4 小时，最多 72 |
| `--probe-screens <规格…>` | 实测用（多屏的 V1～V12，结论见记忆 project-multi-screen）：每份规格建一块实验屏，打印各档模式与 2 倍是否可用，按 Ctrl-C 撤屏并还原排布。规格是逗号分隔的 `键=值`：`modes=宽x高+…`（必填）、`name`、`serial`（默认用 999000001 起的实验身份）、`cap=像素宽x像素高`、`pattern=on\|off`（校准图）、`main=on`（设为主屏，最多一块）。**会真实创建屏幕**，测试时随测随撤，免得指针跑到看不见的屏上 |
| `--set-mode <屏幕编号> <宽> <高>` | 辅助进程模式：将一块 rustdesk-snug 的屏切换至该档的 2 倍模式后立即退出（供主程序内部调用；高由主程序按型号的比例算好传入） |
| `--restore-mode <屏幕编号> <模式编号> <宽> <高> <像素宽> <像素高> <刷新率> session\|permanent` | 辅助进程模式：将一块屏幕设回该模式后立即退出，只对当前登录生效或连同永久配置（供主程序内部调用：创建、移除 rustdesk-snug 的屏时被系统改变模式的屏幕） |

## 数据与日志

卸载时先正常退出应用，再从「应用程序」移除 rustdesk-snug。需要清除个人设置和日志时，可在访达中定位下表路径，将应用数据目录与日志移入废纸篓。在系统设置中可移除应用的「辅助功能」（macOS 27 起为「设备控制和数据访问」）和录屏权限。

| 位置 | 内容 |
| :--- | :--- |
| `~/Library/Application Support/rustdesk-snug/config.json` | 设置，含屏幕列表 `screens`（每块的模式 `behavior` 没选过不写）、主屏 `mainScreen`。兼容 2.5 的 `phoneScreen`、`phone` 取第一块竖屏手机，也支持沿用原先那块已识别为 iPad 的竖屏。旧字段过两个大版本再停写。降级后，2.5 写盘时会丢掉 `screens`、`mainScreen`、`nextSerialBlock`，再升级只保留旧字段记录的那块屏 |
| `~/Library/Application Support/rustdesk-snug/placed/<屏 id>.json` | 各块屏上窗口的还原记录；桌面模式挪过来的窗口一个一份，`placed/<屏 id>~<pid>-<窗口号>.json`。2.5 的 `phone-screen.json` 启动时挪成 `placed/phone.json` 再按它还原；手机屏已经有账时挪成 `placed/phone-2.5.json`，一样还 |
| `~/Library/Application Support/rustdesk-snug/zoom.json` | 各 App 记忆的字号级数，手机、平板各一份 |
| `~/Library/Application Support/rustdesk-snug/left-behind.json` | 在 rustdesk-snug 之外关闭的窗口待还原的位置与字号（保留两周） |
| `~/Library/Logs/rustdesk-snug.log` | 日志 |

实现细节见 [工作原理](how-it-works.md)。
