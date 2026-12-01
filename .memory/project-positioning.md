---
name: project-positioning
description: rustdesk-snug 是基于上游 Snug 的本地项目，目标是接入 RustDesk；保留上游来源、许可和历史记录
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-13T14:11:55.715Z
---

- 本地项目名、SwiftPM 包名和目录均为 `rustdesk-snug`。RustDesk 已接入开发版的授权桌面会话检测和诊断，显示及触屏能力待验收，见 `docs/remotes/rustdesk.md`。macOS 应用 `rustdesk-snug.app`，应用标识 `local.rustdesk-snug`，命令行 `./rustdesk-snug`。Git 与应用发布地址为 https://github.com/TangSY/rustdesk-snug，上游 Snug 使用 `upstream`。

## 上游记录

- 源自 aoyamashou/UUyc-companion（MIT，2026-10 停更）。11-12 主人决定彻底承接：自己定名字、路线、发版，不是下游，不以给上游提 PR 为目标；`upstream` 远端只作参照
- 版权与致谢必须保留：LICENSE 里 AoyamaShou 的版权行原样留着；README 和「关于」页写明来源；PermissionFlow、FreeDisplay、Better Remote 等照样致谢。已在原项目 issue #18 告知作者，作者有意见就按其调整
- 上游项目名 Snug，应用标识 `com.zephyr4123.snug`，仓库 github.com/zephyr4123/snug
- **改动尺度**：2.0 之前没有用户，已做完全面重构，不兼容原版数据（只提示退出旧版）。2.0.0 于 11-13 公开发布，之后改 `config.json`、`phone-screen.json`、`zoom.json` 的格式要带迁移（红线 6）；代码本身照旧「不好就重写、该删就删」，不为改动小去打补丁

相关：[[project-release]]
