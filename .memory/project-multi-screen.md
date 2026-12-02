---
name: project-multi-screen
description: macOS 多屏设计取舍、系统实测和待核对问题
metadata:
  node_type: memory
  type: project
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-30T12:00:00.000Z
---

行为以 `docs/how-it-works.md` 为准，结构见 `docs/development.md`。设计记录（取舍、V1～V12 实测表和原始数据）合并前删了：`git show 5bca1f6:docs/multi-screen.md`。

**macOS 多屏设计**。用户按需组合屏幕并选择机型。每块屏各自管理生命周期。按实际观测核对建屏、选屏与退屏行为。

**拍板**（11-17、11-18，11-24 改）：电脑屏远程时左边缘放小竖条、点开浮层，菜单栏那项删掉、不加开关（「忘关掉，资源库就出不来了」），见 [[project-ui-redesign]]；竖屏沿用 540；手机横屏扣左右；平板铺满、按 1.24 倍定基准、默认放大 2 级；有刘海的 MacBook 扣顶上 33 点；最多 4 块；崩溃后不按账摆排布（系统自己摆得对）。

**实测结论**（代码里看不出来）：
- 2 倍门槛按屏自己的方向算：长边 ≥ 800、短边 ≥ 525 点；同一块屏登记相差太大的档，小的不能用；最宽一档要排第一，屏才上线
- 同一身份改名系统仍认作同一块屏；四块同开每块 0.1 秒上线
- 虚拟屏挨着内建屏排，触控板会把指针推到看不见的虚拟屏上

**没做完、没查的**：
- 复审低危没修：设回主屏失败且几块屏一起撤时，非主屏那块的散窗口可能被挪到要撤的主屏上（修法：clear 里直接用 homeMainArea()）
- 换排布（撤屏、设回主屏）时主线程卡 1.5～1.8 秒，没查
- 撤电脑屏清场挪不走 Ghostty 一个 1470×32 的附属窗口，没见到后果

**上游需求**。#19 键盘、#22 herdr、#24 Codex 窗口「退出时最小化、下次接着用」。

**自测**：`--preview-screens` 本机建屏、不要控制端；`--probe-screens` 建实验屏（身份 999000001～999000004）。坑见 [[project-phone-screen]]。

**How to apply:** 后续改动按 how-it-works 和代码走；回看取舍去 git 里那份设计记录。产品取舍见 [[project-product]]，无显示器的 Mac 见 [[project-headless-mac]]。
