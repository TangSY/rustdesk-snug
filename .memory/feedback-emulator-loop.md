---
name: feedback-emulator-loop
description: 调试、验证远控相关的行为默认走安卓模拟器闭环（docs/end-to-end.md），主人只做登录、授权和真手机复核
metadata:
  type: feedback
---

调试、验证和远控有关的行为（连接判定、建屏撤屏、认屏、手势翻译），默认自己用安卓模拟器当控制端跑闭环：模拟器发操作，`snug dev lab rec` 录远控进程、`Snug.log` 和 `events --pid` 看 Snug，按同一个钟对齐、用计数下结论。做法写在 `docs/end-to-end.md`。主人只做首次登录远控账号、系统授权，和「远控没发」这类否定结论的真手机复核。

**Why:** 11-30 接连连控时这样跑，连接、重连、选屏、热插拔、十几种手势都没让主人上手，主人说这是「可以复用的很重要资产，以后需要调试的时候都可以这么去做」；以前要主人连上去一个个看。
**How to apply:** 用模拟器复现 RustDesk 的连接、选屏、点击和滚动。测输入前先确认本机可用。语义和项目入口见 [端到端验证](../docs/end-to-end.md)。
