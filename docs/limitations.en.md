# Known Limitations

[简体中文](limitations.md) · **English** · [日本語](limitations.ja.md)

Known limitations and workarounds for rustdesk-snug. For the technical background, see [How It Works](how-it-works.md#已知限制的技术原因) (in Chinese).

## General

| Limitation | Details |
| :--- | :--- |
| Relies on undocumented macOS APIs | May break after a major macOS update |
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
