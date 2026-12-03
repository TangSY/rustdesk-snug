mod display;
mod pipe;
mod topology;
mod windows;
mod worker;

pub use self::worker::diagnose;
use self::worker::{Command, Worker};
use std::{cell::RefCell, io, os::windows::ffi::OsStrExt, ptr};
use windows_sys::Win32::{
    Foundation::{HWND, LPARAM, LRESULT, RECT, WPARAM},
    Graphics::Gdi::{GetSysColorBrush, COLOR_WINDOW},
    System::LibraryLoader::GetModuleHandleW,
    UI::{
        HiDpi::{SetProcessDpiAwarenessContext, DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2},
        WindowsAndMessaging::*,
    },
};

const OPEN: u16 = 1;
const RESTORE: u16 = 2;
const REFRESH: u16 = 3;
const SHOW_LIBRARY: u16 = 4;
const LIST: u16 = 5;

pub fn run() -> io::Result<()> {
    unsafe { SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2) };
    let panel = RefCell::new(Panel::new()?);
    let instance = unsafe { GetModuleHandleW(ptr::null()) };
    let name = wide("RustDeskSnugCompanion");
    let class = WNDCLASSW {
        lpfnWndProc: Some(window_proc),
        hInstance: instance,
        hbrBackground: unsafe { GetSysColorBrush(COLOR_WINDOW) },
        lpszClassName: name.as_ptr(),
        ..Default::default()
    };
    if unsafe { RegisterClassW(&class) } == 0 {
        return Err(io::Error::last_os_error());
    }
    let hwnd = unsafe {
        CreateWindowExW(
            0,
            name.as_ptr(),
            wide("rustdesk-snug").as_ptr(),
            WS_OVERLAPPEDWINDOW,
            CW_USEDEFAULT,
            CW_USEDEFAULT,
            380,
            410,
            ptr::null_mut(),
            ptr::null_mut(),
            instance,
            std::ptr::from_ref(&panel).cast(),
        )
    };
    if hwnd.is_null() {
        return Err(io::Error::last_os_error());
    }
    let result = panel.borrow_mut().setup(hwnd);
    let result = result.and_then(|()| message_loop());
    unsafe { DestroyWindow(hwnd) };
    result
}

fn message_loop() -> io::Result<()> {
    let mut message = MSG::default();
    loop {
        match unsafe { GetMessageW(&mut message, ptr::null_mut(), 0, 0) } {
            -1 => return Err(io::Error::last_os_error()),
            0 => return Ok(()),
            _ => unsafe {
                TranslateMessage(&message);
                DispatchMessageW(&message);
            },
        }
    }
}

struct Panel {
    worker: Worker,
    bounds: Option<RECT>,
    placed: bool,
    ready: bool,
    revision: u64,
    items: Vec<usize>,
    status: HWND,
    list: HWND,
    library: HWND,
}

impl Panel {
    fn new() -> io::Result<Self> {
        Ok(Self {
            worker: Worker::start()?,
            bounds: None,
            placed: false,
            ready: false,
            revision: 0,
            items: Vec::new(),
            status: ptr::null_mut(),
            list: ptr::null_mut(),
            library: ptr::null_mut(),
        })
    }

    fn setup(&mut self, hwnd: HWND) -> io::Result<()> {
        self.status = child(
            hwnd,
            "STATIC",
            "等待已授权的 RustDesk 会话",
            0,
            (8, 12, 350, 40),
            0,
        )?;
        self.list = child(
            hwnd,
            "LISTBOX",
            "",
            LIST,
            (8, 56, 344, 239),
            WS_BORDER | WS_VSCROLL | LBS_NOTIFY as u32,
        )?;
        child(hwnd, "BUTTON", "移入并铺满", OPEN, (8, 310, 107, 32), 0)?;
        child(hwnd, "BUTTON", "归位", RESTORE, (126, 310, 93, 32), 0)?;
        child(hwnd, "BUTTON", "刷新", REFRESH, (231, 310, 102, 32), 0)?;
        self.library = child(
            hwnd,
            "BUTTON",
            "打开 App 资源库",
            SHOW_LIBRARY,
            (8, 4, 176, 31),
            0,
        )?;
        unsafe { ShowWindow(self.library, SW_HIDE) };
        if unsafe { SetTimer(hwnd, 1, 100, None) } == 0 {
            return Err(io::Error::last_os_error());
        }
        unsafe { ShowWindow(hwnd, SW_SHOWNORMAL) };

        Ok(())
    }

    fn tick(&mut self, hwnd: HWND) -> io::Result<()> {
        let snapshot = self.worker.snapshot();
        self.notice(&snapshot.status);
        self.ready = snapshot.ready;
        if self.revision != snapshot.revision {
            unsafe { SendMessageW(self.list, LB_RESETCONTENT, 0, 0) };
            self.items.clear();
            for (index, title) in snapshot.titles.iter().enumerate() {
                let title = wide(title);
                if unsafe { SendMessageW(self.list, LB_ADDSTRING, 0, title.as_ptr() as LPARAM) }
                    >= 0
                {
                    self.items.push(index);
                }
            }
            self.revision = snapshot.revision;
        }
        if self.bounds.map(rect) != snapshot.bounds.map(rect) || self.placed != snapshot.placed {
            self.bounds = snapshot.bounds;
            self.placed = snapshot.placed;
            self.layout(hwnd)?;
        }
        Ok(())
    }

    fn select(&self) -> io::Result<()> {
        if !self.ready {
            return Err(io::Error::other("请先连接 RustDesk 并等待虚拟屏上线"));
        }
        let index = unsafe { SendMessageW(self.list, LB_GETCURSEL, 0, 0) };
        if let Some(&index) = self.items.get(index as usize) {
            self.worker.send(Command::Place {
                revision: self.revision,
                index,
            })?;
        }
        Ok(())
    }

    fn expand(&self, hwnd: HWND) -> io::Result<()> {
        unsafe { ShowWindow(self.library, SW_HIDE) };
        let (x, y) = self
            .bounds
            .map_or((32, 32), |bounds| (bounds.left, bounds.top));
        move_panel(hwnd, x, y, 380, 410)
    }

    fn layout(&self, hwnd: HWND) -> io::Result<()> {
        if let (Some(bounds), true) = (self.bounds, self.placed) {
            unsafe { ShowWindow(self.library, SW_SHOW) };
            return move_panel(hwnd, bounds.left, bounds.bottom - 85, 205, 85);
        }
        self.expand(hwnd)
    }

    fn notice(&self, message: &str) {
        unsafe { SetWindowTextW(self.status, wide(message).as_ptr()) };
    }
}

fn move_panel(hwnd: HWND, x: i32, y: i32, width: i32, height: i32) -> io::Result<()> {
    if unsafe { SetWindowPos(hwnd, HWND_TOPMOST, x, y, width, height, SWP_NOACTIVATE) } == 0 {
        return Err(io::Error::last_os_error());
    }
    Ok(())
}

fn child(
    parent: HWND,
    kind: &str,
    title: &str,
    id: u16,
    bounds: (i32, i32, i32, i32),
    style: u32,
) -> io::Result<HWND> {
    let (x, y, width, height) = bounds;
    let window = unsafe {
        CreateWindowExW(
            0,
            wide(kind).as_ptr(),
            wide(title).as_ptr(),
            WS_CHILD | WS_VISIBLE | style,
            x,
            y,
            width,
            height,
            parent,
            id as usize as HMENU,
            GetModuleHandleW(ptr::null()),
            ptr::null(),
        )
    };
    if window.is_null() {
        Err(io::Error::last_os_error())
    } else {
        Ok(window)
    }
}

unsafe extern "system" fn window_proc(
    hwnd: HWND,
    message: u32,
    argument: WPARAM,
    detail: LPARAM,
) -> LRESULT {
    match message {
        WM_NCCREATE => {
            let create = unsafe { &*(detail as *const CREATESTRUCTW) };
            unsafe { SetWindowLongPtrW(hwnd, GWLP_USERDATA, create.lpCreateParams as isize) };
        }
        WM_TIMER | WM_COMMAND => {
            let panel = unsafe { GetWindowLongPtrW(hwnd, GWLP_USERDATA) as *const RefCell<Panel> };
            if let Some(panel) = unsafe { panel.as_ref() } {
                let Ok(mut panel) = panel.try_borrow_mut() else {
                    return 0;
                };
                let result = if message == WM_TIMER {
                    panel.tick(hwnd)
                } else {
                    match argument as u16 {
                        OPEN => panel.select(),
                        RESTORE | SHOW_LIBRARY => panel.worker.send(Command::Restore),
                        REFRESH => panel.worker.send(Command::Refresh),
                        _ => Ok(()),
                    }
                };
                if let Err(error) = result {
                    panel.notice(&error.to_string());
                }
                return 0;
            }
        }
        WM_DESTROY => {
            unsafe {
                KillTimer(hwnd, 1);
                PostQuitMessage(0)
            };
            return 0;
        }
        _ => {}
    }
    unsafe { DefWindowProcW(hwnd, message, argument, detail) }
}

fn wide(text: &str) -> Vec<u16> {
    std::ffi::OsStr::new(text)
        .encode_wide()
        .chain(std::iter::once(0))
        .collect()
}

fn rect(bounds: RECT) -> (i32, i32, i32, i32) {
    (bounds.left, bounds.top, bounds.right, bounds.bottom)
}
