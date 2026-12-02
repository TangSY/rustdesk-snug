# Known Limitations

[简体中文](limitations.md) · **English** · [日本語](limitations.ja.md)

Known limitations and workarounds for rustdesk-snug. For the technical background, see [How It Works](how-it-works.md#已知限制的技术原因) (in Chinese).

## General

| Limitation | Details |
| :--- | :--- |
| Relies on undocumented macOS APIs | May break after a major macOS update |
| Independent project | Updates to RustDesk, UU Remote, CrossDesk, or AskLink may affect some features |
| No automatic portrait–landscape rotation | One screen per orientation, switched in the remote desktop app when rotating |
| No return to the original screen on a Mac without a display | macOS provides a default screen only when no display is connected, and removes it once a Snug screen appears; exit the screen from 「屏幕设置」 (Screen Settings) on the screen, or switch it off in Settings, to restore the original picture |
| A Snug screen may occasionally remain after a session | Occurs when the system log misses the end of the stream, with the menu bar still showing the session as active (「远程中」); switch off the active screens in Settings to restore |
| VS Code and Cursor may keep the enlarged text size after a window is closed on the mobile device with a shortcut or menu | If the text appears too large after the session, press ⌘- to restore it (the number of steps is shown on screen at closing); unaffected when closing via the window's close button or from the App Library |

## RustDesk

| Limitation | Details |
| :--- | :--- |
| The session can start on a different display | Select the virtual display from the RustDesk toolbar |
| Mac apps use RustDesk gestures | One finger drags the mouse. A long press sends a right click when it reaches the threshold. When connected to a Mac, the client omits drag movements after a long press |
| The phone may intercept the three-finger scroll gesture | Switch to Mouse mode, enable the virtual mouse, and use its up and down scroll arrows |

See the [RustDesk guide](remotes/rustdesk.md) (in Chinese).

## UU Remote

| Limitation | Details |
| :--- | :--- |
| Only one controlling device at a time | Screens used in turn; simultaneous sessions from several devices not supported |
| Every connection starts on the main display | One manual selection in the screen list; with Set as main display, every connection lands on that screen |
| At most 5 screens listed on a Mac | The Mac's own displays included; when controlling from a Mac, switch off unused Snug screens first |

## CrossDesk

| Limitation | Details |
| :--- | :--- |
| Displays detected only at launch | 「提前准备虚拟屏」 (Prepare virtual screens in advance) required, keeping screens in place. After adding a screen, or when CrossDesk starts before Snug after the Mac restarts, the menu bar shows 「重启 CrossDesk 以识别新屏幕」 (restart CrossDesk to detect new screens); restart it as prompted |
| Exiting a screen only returns its windows | The screen stays; switch displays from CrossDesk's display menu; a Mac without a display has no original picture to switch to |
| Absolute mouse mode required | In relative mouse mode, a one-finger drag only moves the pointer, and Snug does not translate it |

More details: [CrossDesk adapter](remotes/crossdesk.md) (in Chinese).

## AskLink

| Limitation | Details |
| :--- | :--- |
| Every connection starts on the main display | Switch displays in the control panel and choose the last one (the list shows no screen names); with Set as main display, every connection lands on that screen |
| Displays detected only when connecting | With 「提前准备虚拟屏」 on, the screen can be chosen right on connection. Without it, Snug creates its screen after the connection is made, so this connection's display list leaves it out, and the menu bar shows 「重新连接 连连控 以识别新屏幕」 (reconnect AskLink to detect new screens); reconnect within 15 seconds of disconnecting to choose it |
| No one-finger drag sent to the Mac | The phone app handles a one-finger drag locally to pan its view, so the Mac receives no events (verified on a real phone) and Snug has nothing to convert. Scroll by holding for about half a second, then dragging, which follows the finger and keeps momentum the same way; hold for about 1 second to right-click; drag-selecting text is unavailable |
| The picture freezes after exiting the screen in view | Switch displays in the control panel |

More details: [AskLink adapter](remotes/asklink.md) (in Chinese).
