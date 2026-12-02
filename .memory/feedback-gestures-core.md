---
name: feedback-gestures-core
description: 优先把 RustDesk 已发送的输入适配为触摸屏可以使用的手势
metadata:
  node_type: memory
  type: feedback
  originSessionId: f97709de-705a-489b-bb7a-7353b1fba51c
  modified: 2026-11-23T17:02:51.705Z
---

RustDesk 的手势适配应先核对输入事件，再实现事件能够支撑的触摸操作。用户关心单指惯性滚动、长按选择、长按松手右键和关闭按钮触发归位。

主人 11-23 强调「手势是咱们这个项目最大的亮点……如果把这个给丢了，那你这个项目就等于废了」。
**How to apply:** 用实际输入记录区分 RustDesk 发出的鼠标事件和资源库能转换的操作。原版客户端未发送的事件按实测说明。
