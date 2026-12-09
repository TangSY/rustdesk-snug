# Known Limitations

[简体中文](limitations.md) · **English** · [日本語](limitations.ja.md)

macOS uses stock RustDesk. The Windows development build requires patched RustDesk and a virtual display driver.

## macOS

| Limitation | Details |
| :--- | :--- |
| Relies on undocumented macOS APIs | May break after a major macOS update |
| No automatic portrait–landscape rotation | One screen per orientation, switched in the remote desktop app when rotating |
| No return to the original screen on a Mac without a display | macOS provides a default screen only when no display is connected, and removes it once a Snug screen appears; exit the screen from 「屏幕设置」 (Screen Settings) on the screen, or switch it off in Settings, to restore the original picture |
| A virtual display may remain listed while the lid is closed | If removing it would turn off the built-in display, Snug parks it until the lid opens or the display layout allows removal. If RustDesk is still showing the parked display, switch displays in its toolbar. Quitting or updating Snug with the lid closed can still turn off the built-in display. Open the lid to restore it. |
| Open and save panels can extend past a narrow display in Desktop mode | Choose a wider resolution for the virtual display in macOS Displays settings. |
| Display-specific interactions pause when the capture source is unknown | Confirm the selected display in the RustDesk toolbar and run the compatibility check |
| VS Code and Cursor may keep the enlarged text size after a window is closed on the mobile device with a shortcut or menu | If the text appears too large after the session, press ⌘- to restore it (the number of steps is shown on screen at closing); unaffected when closing via the window's close button or from the App Library |

### RustDesk display selection and gestures

| Limitation | Details |
| :--- | :--- |
| The session can start on a different display | Select the virtual display from the RustDesk toolbar |
| Mac apps use RustDesk gestures | One finger drags the mouse. A long press sends a right click when it reaches the threshold. When connected to a Mac, the client omits drag movements after a long press |
| The phone may intercept the three-finger scroll gesture | Switch to Mouse mode, enable the virtual mouse, and use its up and down scroll arrows |

See the [RustDesk guide](remotes/rustdesk.md) (in Chinese).

## Windows

| Limitation | What to do |
| --- | --- |
| The development driver INF targets Windows 10 version 2004 (build 19041) or later | Signed driver loading and end-to-end testing are pending on both Windows 10 and Windows 11 x64. |
| The development build requires a separate driver and Snug viewport support | Use RustDesk builds with Snug viewport support on both ends. Install the signed driver and run the companion on the host. |
| Automatic display creation requires controller viewport dimensions | Approve desktop control, wait for the first frame in the patched controller, then select the new display in the toolbar. |
| GitHub Releases include the companion development package | Follow the Windows acceptance checklist for driver loading, video on a phone, rotation, and window restoration after disconnect or a forced exit. |

See [Windows build and testing](../windows/README.md) (Chinese).
