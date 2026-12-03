use serde::{Deserialize, Serialize};
use std::{
    fs::{self, OpenOptions},
    io::{self, Read, Write},
    mem::size_of,
    os::windows::ffi::OsStrExt,
    os::windows::io::{FromRawHandle, OwnedHandle},
    path::PathBuf,
    ptr,
};
use windows_sys::Win32::{
    Foundation::{ERROR_ALREADY_EXISTS, FILETIME, HWND, LPARAM, POINT, RECT},
    Graphics::Dwm::{DwmGetWindowAttribute, DWMWA_EXTENDED_FRAME_BOUNDS},
    Storage::FileSystem::{MoveFileExW, MOVEFILE_REPLACE_EXISTING, MOVEFILE_WRITE_THROUGH},
    System::RemoteDesktop::ProcessIdToSessionId,
    System::Threading::{
        CreateMutexW, GetCurrentProcessId, GetProcessTimes, OpenProcess,
        PROCESS_QUERY_LIMITED_INFORMATION,
    },
    UI::WindowsAndMessaging::{
        EnumWindows, GetAncestor, GetPropW, GetShellWindow, GetWindowPlacement, GetWindowRect,
        GetWindowTextW, GetWindowThreadProcessId, IsHungAppWindow, IsIconic, IsWindowVisible,
        IsZoomed, RemovePropW, SetPropW, SetWindowPlacement, SetWindowPos, ShowWindow,
        GA_ROOTOWNER, SWP_NOACTIVATE, SWP_NOZORDER, SW_RESTORE, WINDOWPLACEMENT,
    },
};

pub struct Window {
    handle: HWND,
    pid: u32,
    started: u64,
    pub title: String,
}

impl Window {
    fn read(handle: HWND) -> Option<Self> {
        let mut pid = 0;
        unsafe { GetWindowThreadProcessId(handle, &mut pid) };
        if pid == 0 || pid == unsafe { GetCurrentProcessId() } {
            return None;
        }
        let mut label = [0; 512];
        let len = unsafe { GetWindowTextW(handle, label.as_mut_ptr(), label.len() as i32) };
        if len <= 0 {
            return None;
        }
        let started = process_start(pid).ok()?;
        let title = String::from_utf16_lossy(&label[..len as usize]);
        Some(Self {
            handle,
            pid,
            started,
            title,
        })
    }

    pub fn running() -> Vec<Self> {
        let mut list = Vec::new();
        unsafe { EnumWindows(Some(enumerate), std::ptr::from_mut(&mut list) as LPARAM) };
        list.sort_unstable_by(|a: &Self, b| a.title.cmp(&b.title));
        list
    }

    fn still_matches(&self) -> io::Result<bool> {
        matches_window(self.handle, self.pid, self.started)
    }

    pub fn fit(&self, bounds: RECT) -> io::Result<()> {
        if !self.still_matches()? || !has_marker(self.handle) {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "window changed since it was selected",
            ));
        }
        if unsafe { IsHungAppWindow(self.handle) } != 0 {
            return Err(io::Error::new(
                io::ErrorKind::WouldBlock,
                "selected window is not responding",
            ));
        }
        let margins = frame_margins(self.handle);
        move_window(self.handle, frame_bounds(bounds, margins))?;
        // 跨不同 DPI 的显示器时，窗口移动后系统可能改用另一套边框尺寸。
        let moved_margins = frame_margins(self.handle);
        if margins != moved_margins {
            move_window(self.handle, frame_bounds(bounds, moved_margins))?;
        }
        Ok(())
    }
}

fn frame_margins(handle: HWND) -> [i32; 4] {
    let mut native = RECT::default();
    let mut visible = RECT::default();
    if unsafe { GetWindowRect(handle, &mut native) } == 0
        || unsafe {
            DwmGetWindowAttribute(
                handle,
                DWMWA_EXTENDED_FRAME_BOUNDS as u32,
                std::ptr::from_mut(&mut visible).cast(),
                size_of::<RECT>() as u32,
            )
        } < 0
        || visible.right <= visible.left
        || visible.bottom <= visible.top
    {
        return [0; 4];
    }
    let margins = [
        visible.left - native.left,
        visible.top - native.top,
        native.right - visible.right,
        native.bottom - visible.bottom,
    ];
    // 即使应用提供了自绘边框，也不能把无效的框架数据用于调整桌面窗口。
    margins.map(|margin| margin.clamp(0, 128))
}

fn frame_bounds(bounds: RECT, [left, top, right, bottom]: [i32; 4]) -> RECT {
    RECT {
        left: bounds.left - left,
        top: bounds.top - top,
        right: bounds.right + right,
        bottom: bounds.bottom + bottom,
    }
}

fn move_window(handle: HWND, bounds: RECT) -> io::Result<()> {
    if unsafe {
        SetWindowPos(
            handle,
            ptr::null_mut(),
            bounds.left,
            bounds.top,
            bounds.right - bounds.left,
            bounds.bottom - bounds.top,
            SWP_NOZORDER | SWP_NOACTIVATE,
        )
    } == 0
    {
        return Err(io::Error::last_os_error());
    }
    Ok(())
}

const MARKER: &str = "RustDeskSnug.WindowPlacement.v1";
const MAX_RECORD: u64 = 4096;
const RECORD_VERSION: u32 = 1;

pub struct Recovery {
    path: PathBuf,
    _instance: OwnedHandle,
}

impl Recovery {
    pub fn open() -> io::Result<Self> {
        let mutex = super::wide(r"Local\RustDeskSnug.WindowPlacement.v1");
        let handle = unsafe { CreateMutexW(ptr::null(), 0, mutex.as_ptr()) };
        let error = io::Error::last_os_error();
        if handle.is_null() {
            return Err(error);
        }
        let instance = unsafe { OwnedHandle::from_raw_handle(handle) };
        if error.raw_os_error() == Some(ERROR_ALREADY_EXISTS as i32) {
            return Err(io::Error::new(
                io::ErrorKind::AlreadyExists,
                "rustdesk-snug is already running in this Windows desktop session",
            ));
        }
        let state = std::env::var_os("LOCALAPPDATA").ok_or_else(|| {
            io::Error::new(io::ErrorKind::NotFound, "LOCALAPPDATA is unavailable")
        })?;
        let mut session = 0;
        if unsafe { ProcessIdToSessionId(GetCurrentProcessId(), &mut session) } == 0 {
            return Err(io::Error::last_os_error());
        }
        let folder = PathBuf::from(state).join("RustDeskSnug");
        fs::create_dir_all(&folder)?;
        Ok(Self {
            path: folder.join(format!("window-placement-{session}.json")),
            _instance: instance,
        })
    }

    pub fn place(&self, window: &Window, bounds: RECT) -> io::Result<()> {
        self.restore()?;
        if !window.still_matches()? {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "selected window no longer exists",
            ));
        }
        let mut original = WINDOWPLACEMENT {
            length: size_of::<WINDOWPLACEMENT>() as u32,
            ..Default::default()
        };
        if unsafe { GetWindowPlacement(window.handle, &mut original) } == 0 {
            return Err(io::Error::last_os_error());
        }
        if unsafe { IsHungAppWindow(window.handle) } != 0 {
            return Err(io::Error::new(
                io::ErrorKind::WouldBlock,
                "selected window is not responding",
            ));
        }
        let marker = super::wide(MARKER);
        if unsafe { SetPropW(window.handle, marker.as_ptr(), 1_usize as _) } == 0 {
            return Err(io::Error::last_os_error());
        }
        if let Err(error) = self.save(&Placement::new(window, original)) {
            unsafe { RemovePropW(window.handle, marker.as_ptr()) };
            return Err(error);
        }

        if unsafe { IsIconic(window.handle) != 0 || IsZoomed(window.handle) != 0 } {
            unsafe { ShowWindow(window.handle, SW_RESTORE) };
        }
        if let Err(error) = window.fit(bounds) {
            if let Err(restore) = self.restore() {
                return Err(io::Error::other(format!(
                    "{error}; cannot restore window: {restore}"
                )));
            }
            return Err(error);
        }
        Ok(())
    }

    pub fn restore(&self) -> io::Result<()> {
        let file = match fs::File::open(&self.path) {
            Ok(file) => file,
            Err(error) if error.kind() == io::ErrorKind::NotFound => return Ok(()),
            Err(error) => return Err(error),
        };
        let mut data = Vec::new();
        file.take(MAX_RECORD + 1).read_to_end(&mut data)?;
        if data.len() as u64 > MAX_RECORD {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "window placement record is too large",
            ));
        }
        let record: Placement = serde_json::from_slice(&data)?;
        if record.version != RECORD_VERSION || record.handle == 0 || record.pid == 0 {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "unsupported window placement record",
            ));
        }
        let handle = record.handle as HWND;
        // 窗口属性随 HWND 销毁，连同进程创建时间一起防止窗口句柄被复用。
        let still_open = has_marker(handle) && matches_window(handle, record.pid, record.started)?;
        if still_open {
            if unsafe { IsHungAppWindow(handle) } != 0 {
                return Err(io::Error::new(
                    io::ErrorKind::WouldBlock,
                    "window to restore is not responding",
                ));
            }
            if unsafe { SetWindowPlacement(handle, &record.placement()) } == 0 {
                return Err(io::Error::last_os_error());
            }
        }
        fs::remove_file(&self.path)?;
        if still_open {
            unsafe { RemovePropW(handle, super::wide(MARKER).as_ptr()) };
        }
        Ok(())
    }

    fn save(&self, record: &Placement) -> io::Result<()> {
        let temp = self.path.with_extension("tmp");
        let mut file = OpenOptions::new()
            .write(true)
            .create(true)
            .truncate(true)
            .open(&temp)?;
        serde_json::to_writer(&mut file, record)?;
        file.flush()?;
        file.sync_all()?;
        drop(file);
        let from = temp
            .as_os_str()
            .encode_wide()
            .chain([0])
            .collect::<Vec<_>>();
        let to = self
            .path
            .as_os_str()
            .encode_wide()
            .chain([0])
            .collect::<Vec<_>>();
        if unsafe {
            MoveFileExW(
                from.as_ptr(),
                to.as_ptr(),
                MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH,
            )
        } == 0
        {
            return Err(io::Error::last_os_error());
        }
        Ok(())
    }
}

#[derive(Deserialize, Serialize)]
#[serde(deny_unknown_fields)]
struct Placement {
    version: u32,
    handle: usize,
    pid: u32,
    started: u64,
    flags: u32,
    show: u32,
    min: [i32; 2],
    max: [i32; 2],
    normal: [i32; 4],
}

impl Placement {
    fn new(window: &Window, placement: WINDOWPLACEMENT) -> Self {
        let WINDOWPLACEMENT {
            flags,
            showCmd,
            ptMinPosition: min,
            ptMaxPosition: max,
            rcNormalPosition: normal,
            ..
        } = placement;
        Self {
            version: RECORD_VERSION,
            handle: window.handle as usize,
            pid: window.pid,
            started: window.started,
            flags,
            show: showCmd,
            min: [min.x, min.y],
            max: [max.x, max.y],
            normal: [normal.left, normal.top, normal.right, normal.bottom],
        }
    }

    fn placement(&self) -> WINDOWPLACEMENT {
        let [left, top, right, bottom] = self.normal;
        WINDOWPLACEMENT {
            length: size_of::<WINDOWPLACEMENT>() as u32,
            flags: self.flags,
            showCmd: self.show,
            ptMinPosition: POINT {
                x: self.min[0],
                y: self.min[1],
            },
            ptMaxPosition: POINT {
                x: self.max[0],
                y: self.max[1],
            },
            rcNormalPosition: RECT {
                left,
                top,
                right,
                bottom,
            },
        }
    }
}

fn matches_window(handle: HWND, expected_pid: u32, started: u64) -> io::Result<bool> {
    let mut pid = 0;
    unsafe { GetWindowThreadProcessId(handle, &mut pid) };
    if pid != expected_pid {
        return Ok(false);
    }
    Ok(process_start(pid)? == started)
}

fn has_marker(handle: HWND) -> bool {
    unsafe { GetPropW(handle, super::wide(MARKER).as_ptr()) as usize == 1 }
}

unsafe extern "system" fn enumerate(handle: HWND, data: LPARAM) -> i32 {
    if unsafe {
        handle != GetShellWindow()
            && IsWindowVisible(handle) != 0
            && GetAncestor(handle, GA_ROOTOWNER) == handle
    } {
        if let Some(window) = Window::read(handle) {
            let list = unsafe { &mut *(data as *mut Vec<Window>) };
            list.push(window);
        }
    }
    1
}

fn process_start(pid: u32) -> io::Result<u64> {
    let handle = unsafe { OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, 0, pid) };
    if handle.is_null() {
        return Err(io::Error::last_os_error());
    }
    let _process = unsafe { OwnedHandle::from_raw_handle(handle) };
    let (mut start, mut exit, mut kernel, mut user) = (
        FILETIME::default(),
        FILETIME::default(),
        FILETIME::default(),
        FILETIME::default(),
    );
    let success = unsafe { GetProcessTimes(handle, &mut start, &mut exit, &mut kernel, &mut user) };
    if success == 0 {
        return Err(io::Error::last_os_error());
    }
    Ok((u64::from(start.dwHighDateTime) << 32) | u64::from(start.dwLowDateTime))
}

#[cfg(test)]
mod tests {
    use super::*;
    use windows_sys::Win32::UI::WindowsAndMessaging::{
        CreateWindowExW, DestroyWindow, WS_EX_TOOLWINDOW, WS_POPUP,
    };

    struct TestWindow(HWND);

    impl Drop for TestWindow {
        fn drop(&mut self) {
            unsafe { DestroyWindow(self.0) };
        }
    }

    fn test_recovery(path: &std::path::Path) -> io::Result<Recovery> {
        let mutex = unsafe { CreateMutexW(ptr::null(), 0, ptr::null()) };
        if mutex.is_null() {
            return Err(io::Error::last_os_error());
        }
        Ok(Recovery {
            path: path.to_path_buf(),
            _instance: unsafe { OwnedHandle::from_raw_handle(mutex) },
        })
    }

    fn current_bounds(handle: HWND) -> io::Result<(i32, i32, i32, i32)> {
        let mut bounds = RECT::default();
        if unsafe { GetWindowRect(handle, &mut bounds) } == 0 {
            return Err(io::Error::last_os_error());
        }
        Ok(super::super::rect(bounds))
    }

    #[test]
    fn recovery_record_preserves_coordinates_and_show_state() {
        let window = Window {
            handle: 42_usize as HWND,
            pid: 73,
            started: 123_456,
            title: "This title must not be stored".into(),
        };
        let original = WINDOWPLACEMENT {
            length: size_of::<WINDOWPLACEMENT>() as u32,
            flags: 2,
            showCmd: 3,
            ptMinPosition: POINT { x: -1, y: -1 },
            ptMaxPosition: POINT { x: 0, y: 0 },
            rcNormalPosition: RECT {
                left: -1280,
                top: -250,
                right: -20,
                bottom: 520,
            },
        };
        let serialized = serde_json::to_string(&Placement::new(&window, original)).unwrap();
        assert!(!serialized.contains(&window.title));
        let record: Placement = serde_json::from_str(&serialized).unwrap();
        assert_eq!(
            (record.handle, record.pid, record.started),
            (42, 73, 123_456)
        );
        let restored = record.placement();
        assert_eq!(
            super::super::rect(restored.rcNormalPosition),
            (-1280, -250, -20, 520)
        );
        assert_eq!(
            (restored.length, restored.flags, restored.showCmd),
            (original.length, 2, 3)
        );
    }

    #[test]
    fn reopens_a_pending_restore_and_ignores_a_window_without_the_marker() -> io::Result<()> {
        let handle = unsafe {
            CreateWindowExW(
                WS_EX_TOOLWINDOW,
                super::super::wide("STATIC").as_ptr(),
                ptr::null(),
                WS_POPUP,
                24,
                32,
                200,
                160,
                ptr::null_mut(),
                ptr::null_mut(),
                ptr::null_mut(),
                ptr::null(),
            )
        };
        if handle.is_null() {
            return Err(io::Error::last_os_error());
        }
        let _window = TestWindow(handle);
        let pid = unsafe { GetCurrentProcessId() };
        let target = Window {
            handle,
            pid,
            started: process_start(pid)?,
            title: String::new(),
        };
        let timestamp = std::time::SystemTime::now()
            .duration_since(std::time::UNIX_EPOCH)
            .unwrap()
            .as_nanos();
        let path = std::env::current_exe()?
            .with_file_name(format!("snug-window-recovery-{pid}-{timestamp}.json"));
        let original = current_bounds(handle)?;
        let destination = RECT {
            left: 72,
            top: 82,
            right: 302,
            bottom: 262,
        };

        let before_restart = test_recovery(&path)?;
        before_restart.place(&target, destination)?;
        assert!(path.is_file());
        assert!(has_marker(handle));
        assert_ne!(current_bounds(handle)?, original);
        drop(before_restart);

        let restarted = test_recovery(&path)?;
        restarted.restore()?;
        assert_eq!(current_bounds(handle)?, original);
        assert!(!path.exists());
        assert!(!has_marker(handle));
        restarted.restore()?;

        restarted.place(&target, destination)?;
        let moved = current_bounds(handle)?;
        // 窗口句柄还有效，但缺少归位标记时必须丢弃旧记录。
        unsafe { RemovePropW(handle, super::super::wide(MARKER).as_ptr()) };
        restarted.restore()?;
        assert_eq!(current_bounds(handle)?, moved);
        assert!(!path.exists());
        Ok(())
    }
}
