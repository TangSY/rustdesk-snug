---
name: project-positioning
description: rustdesk-snug 是基于上游 Snug 的本地项目，目标是接入 RustDesk；保留上游来源、许可和历史记录
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-13T14:11:55.715Z
---

- 本地项目只适配 RustDesk。macOS 版通过原版 RustDesk 的授权入站桌面会话创建虚拟屏，捕获屏确认后启动相应交互。诊断与验证记录见 `docs/remotes/rustdesk.md`。项目仓库为 TangSY/rustdesk-snug，上游 Snug 通过 `upstream` 跟踪。
- Windows x64 被控端为开发版。IddCx 驱动 INF 从 Windows 10 2004（19041）起提供安装段，Windows 11 21H2（22000）起使用系统 UMDF 安装段。控制端和被控端均需支持 Snug 视口协议，当前补丁基于 RustDesk 1.5.3，被控端还需伴侣和独立 IddCx 驱动。驱动加载、转向、手机出画和异常退出后恢复待 Windows 10／11 实机验收。构建和验收入口为 [Windows 指南](../windows/README.md)。
- 三语 README 说明当前支持范围，[双平台文档索引](../docs/remotes/README.md) 汇总使用、开发和验证入口。

## 上游记录

- 源自 aoyamashou/UUyc-companion（MIT，2026-10 停更）。11-12 主人决定彻底承接：自己定名字、路线、发版，不是下游，不以给上游提 PR 为目标；`upstream` 远端只作参照
- 版权与致谢必须保留：LICENSE 里 AoyamaShou 的版权行原样留着；README 和「关于」页写明来源；PermissionFlow、FreeDisplay、Better Remote 等照样致谢。已在原项目 issue #18 告知作者，作者有意见就按其调整
- 上游项目名 Snug，应用标识 `com.zephyr4123.snug`，仓库 github.com/zephyr4123/snug
- **改动尺度**：2.0 之前没有用户，已做完全面重构，不兼容原版数据（只提示退出旧版）。2.0.0 于 11-13 公开发布，之后改 `config.json`、`phone-screen.json`、`zoom.json` 的格式要带迁移（红线 6）；代码本身照旧「不好就重写、该删就删」，不为改动小去打补丁

相关：[[project-release]]
