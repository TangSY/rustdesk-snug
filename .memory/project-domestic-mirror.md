---
name: project-domestic-mirror
description: 国内源 dl.zephyrxiang.com/snug/ 放安装包、应用内更新与 README 媒体；看下载量；证书 2027-01-12 到期；README 结构、截图规格、GitHub 图片代理的坑
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-30T14:20:22.841Z
---

11-13 主人定：安装包要有国内源（以后官网也从这里取，GitHub Release 照留）；README 的图片、视频也放这里，用原画质。

**国内源**
本地项目可通过 `RUSTDESK_SNUG_DOWNLOAD_BASE` 配置自己的国内源。以下为上游 Snug 的镜像与演示制作记录。

- **摆法**：`https://dl.zephyrxiang.com/snug/`，和 SpeakMore 同一个桶（桶名、地域、凭据名在不进 git 的 `.snug/machine.env`，这份记忆会公开，别写进来）。`v<版本>/` 发过不改；`latest/Snug.dmg`、`latest/update.json`（App 查更新）缓存 5 分钟、只往新版本换；`media/<名>.<指纹>.<后缀>` 放 README 媒体
- **命令**：`ship` 自动传；`mirror <版本>` 补传已公开的版本；`media <文件…>` 传媒体并打出地址。对象带 sha256 元数据，一样就跳过、不一样就拒绝
- **CDN**：防盗链关着（GitHub 图片代理才取得到）；流量上限和费用跟 SpeakMore 共用
- **下载量**（主人问了才查）：`snug ops stats`，口径和自测判定写在 `cli/tools/download_stats.py` 开头。一条命令跑完：先用 Snug 自己的腾讯云密钥把 CDN 访问日志同步进 `.snug/stats/`（`cli/tools/cdn_logs.py`，只下没缓存的和大小变了的，平时 7 秒），再算；不再碰 SpeakMore（11-30 改，见 [[feedback-project-boundaries]]）。报数只报 .dmg（11-19 按全部文件报过一次，多报约三成）
- **证书**：`dl.zephyrxiang.com` 免费证书 2027-01-12 到期，续期记在 SpeakMore 的记忆里；不换，两个项目的下载一起断
- 上传用的是主账号密钥，以后可换成只能写 `snug/` 前缀的子账号密钥（未做）

## README 维护

三语 README 同步介绍 macOS 与 Windows 被控端。安装、选屏和操作入口放在首页，下载条件、适配依赖和验证进度以 [双平台文档](../docs/remotes/README.md)为准。媒体上传与校验见 [macOS 开发文档](../docs/development.md#国内源)。

### 上游媒体记录

- **截图规格**：设为主屏不拍整屏，用设置页截图；MacBook 原版与 Snug 对比都裁掉顶部 33 点刘海；iPad 四边不裁；横屏手机裁掉左侧 UU 黑栏、留工具栏。17 Pro Max 原图裁成 `crop=1320:2595:0:273,pad=1320:2598:0:0:black`（ffmpeg，sips 裁不动），和旧图对齐
- **Mac 端截图**自己渲染：设置页 `.build/debug/Snug --render-settings <目录>`；欢迎页、关于页用正式版 `/Applications/Snug.app/Contents/MacOS/Snug --render-about <目录>`（调试版图标是文件夹、版本显示「开发版」）。欢迎页、通用页现在放在快速上手，补到 1040×1096
- **GitHub 的限制**：删 `<video>`，录屏用 animated WebP、MP4 给链接；外链图片经 camo 代理，上限约 5 MiB，原样转发不压缩
- **camo 会缓存坏图**：11-18 存成空图，11-30 存成截断的（动图只剩 4 MiB，共 5 张），推完几天后 camo 重新回源时才坏，推完验过也挡不住；我们的缓存头一年 immutable，不清就一直坏，页面上是一块空白。主人说图不见了（或推完 README）就跑 `snug ops camo`：逐张核对内容指纹，坏的 PURGE 后重取（成因和判法在 `cli/tools/camo.py` 开头）
- **动图体积**几乎全在整屏滚动的帧上，超了用 img2webp 只降滚动段的 `-q`
- **录屏打码**：Vision `boundingBox(for:)` 按字符范围定位，只糊「用户名@机器名」那一截；逐帧复查，拿原画做对照

相关：[[project-release]]
