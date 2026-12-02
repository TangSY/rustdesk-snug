use super::wide;
use std::{
    io,
    mem::size_of,
    os::windows::io::{FromRawHandle, OwnedHandle},
    ptr,
};
use windows_sys::Win32::{
    Foundation::{FILETIME, HWND, LPARAM, RECT},
    System::Threading::{
        GetCurrentProcessId, GetProcessTimes, OpenProcess, PROCESS_QUERY_LIMITED_INFORMATION,
    },
    UI::WindowsAndMessaging::{
        EnumWindows, GetAncestor, GetShellWindow, GetWindowPlacement, GetWindowTextW,
        GetWindowThreadProcessId, IsIconic, IsWindowVisible, IsZoomed, SetWindowPlacement,
        SetWindowPos, ShowWindow, GA_ROOTOWNER, SWP_NOACTIVATE, SWP_NOZORDER, SW_RESTORE,
        WINDOWPLACEMENT,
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
        let started = process_start(pid)?;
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

    pub fn place(self, bounds: RECT) -> io::Result<PlacedWindow> {
        if !self.still_matches() {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "window no longer exists",
            ));
        }

        let mut original = WINDOWPLACEMENT {
            length: size_of::<WINDOWPLACEMENT>() as u32,
            ..Default::default()
        };
        if unsafe { GetWindowPlacement(self.handle, &mut original) } == 0 {
            return Err(io::Error::last_os_error());
        }
        let placed = PlacedWindow {
            window: self,
            original,
        };
        if unsafe { IsIconic(placed.window.handle) != 0 || IsZoomed(placed.window.handle) != 0 } {
            unsafe { ShowWindow(placed.window.handle, SW_RESTORE) };
        }
        placed.fit(bounds)?;
        Ok(placed)
    }

    fn still_matches(&self) -> bool {
        // 文档切换会改标题，归位仍应作用于同一个窗口。
        let mut pid = 0;
        unsafe { GetWindowThreadProcessId(self.handle, &mut pid) };
        pid == self.pid && process_start(pid) == Some(self.started)
    }

    pub fn label(&self) -> Vec<u16> {
        wide(&self.title)
    }
}

pub struct PlacedWindow {
    window: Window,
    original: WINDOWPLACEMENT,
}

impl PlacedWindow {
    pub fn fit(&self, bounds: RECT) -> io::Result<()> {
        if !self.window.still_matches() {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "window changed since it was selected",
            ));
        }
        let moved = unsafe {
            SetWindowPos(
                self.window.handle,
                ptr::null_mut(),
                bounds.left,
                bounds.top,
                bounds.right - bounds.left,
                bounds.bottom - bounds.top,
                SWP_NOZORDER | SWP_NOACTIVATE,
            )
        };
        if moved == 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(())
        }
    }
}

impl Drop for PlacedWindow {
    fn drop(&mut self) {
        if self.window.still_matches()
            && unsafe { SetWindowPlacement(self.window.handle, &self.original) } == 0
        {
            eprintln!(
                "cannot restore {}: {}",
                self.window.title,
                io::Error::last_os_error()
            );
        }
    }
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

fn process_start(pid: u32) -> Option<u64> {
    let handle = unsafe { OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, 0, pid) };
    if handle.is_null() {
        return None;
    }
    let _process = unsafe { OwnedHandle::from_raw_handle(handle) };
    let (mut start, mut exit, mut kernel, mut user) = (
        FILETIME::default(),
        FILETIME::default(),
        FILETIME::default(),
        FILETIME::default(),
    );
    let success = unsafe { GetProcessTimes(handle, &mut start, &mut exit, &mut kernel, &mut user) };
    (success != 0)
        .then_some((u64::from(start.dwHighDateTime) << 32) | u64::from(start.dwLowDateTime))
}
