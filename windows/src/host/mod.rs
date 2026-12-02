mod display;
mod pipe;
mod windows;

use self::windows::{PlacedWindow, Window};
use rustdesk_snug_windows::{
    session::{DisplayAction, DisplaySession, SessionSample},
    viewport::Viewport,
};
use std::{cell::RefCell, fs, io, os::windows::ffi::OsStrExt, path::PathBuf, ptr, time::Instant};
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
    rustdesk: PathBuf,
    session: DisplaySession,
    driver: Option<display::Driver>,
    desired: Option<Viewport>,
    bounds: Option<RECT>,
    placed: Option<PlacedWindow>,
    running: Vec<Window>,
    status: HWND,
    list: HWND,
    library: HWND,
}

impl Panel {
    fn new() -> io::Result<Self> {
        let installed = std::env::var_os("ProgramW6432")
            .or_else(|| std::env::var_os("ProgramFiles"))
            .ok_or_else(|| {
                io::Error::new(io::ErrorKind::NotFound, "Program Files is unavailable")
            })?;
        let rustdesk = PathBuf::from(installed)
            .join("RustDesk")
            .join("rustdesk.exe");
        Ok(Self {
            rustdesk: fs::canonicalize(rustdesk)?,
            session: DisplaySession::default(),
            driver: None,
            desired: None,
            bounds: None,
            placed: None,
            running: Vec::new(),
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
        self.refresh();
        if unsafe { SetTimer(hwnd, 1, 500, None) } == 0 {
            return Err(io::Error::last_os_error());
        }
        unsafe { ShowWindow(hwnd, SW_SHOWNORMAL) };

        Ok(())
    }

    fn tick(&mut self, hwnd: HWND) -> io::Result<()> {
        let sample = match pipe::sample(&self.rustdesk) {
            Ok(sample) => sample,
            Err(error)
                if matches!(
                    error.kind(),
                    io::ErrorKind::NotFound | io::ErrorKind::WouldBlock
                ) =>
            {
                SessionSample::Unavailable
            }
            Err(error) => {
                self.notice(&format!("RustDesk 会话信息暂不可用：{error}"));
                SessionSample::Unavailable
            }
        };
        if let Some(action) = self.session.observe(sample, Instant::now()) {
            match action {
                DisplayAction::Apply(mode) => {
                    if self.driver.is_none() {
                        self.driver = Some(display::Driver::open()?);
                    }
                    let driver = self.driver.as_ref().expect("driver opened");
                    driver.apply(mode)?;
                    self.desired = Some(mode);
                }
                DisplayAction::Remove => {
                    self.placed = None;
                    if let Some(driver) = self.driver.as_ref() {
                        driver.remove()?;
                    }
                    self.driver = None;
                    self.desired = None;
                    self.bounds = None;
                    self.expand(hwnd)?;
                    self.notice("等待已授权的 RustDesk 会话");
                }
            }
            self.session.applied(action);
        }
        if let Some(mode) = self.desired {
            if let Some(bounds) = display::work_area(mode)? {
                let changed = self.bounds.is_none_or(|last| rect(last) != rect(bounds));
                if changed {
                    self.bounds = Some(bounds);
                    if let Some(window) = &self.placed {
                        if let Err(error) = window.fit(bounds) {
                            self.placed = None;
                            self.notice(&format!("窗口无法重新铺满：{error}"));
                        }
                    }
                    self.layout(hwnd)?;
                }
                self.notice(&format!("虚拟屏已就绪 · {} × {}", mode.width, mode.height));
            } else {
                self.bounds = None;
                self.notice("等待虚拟显示器上线");
            }
        }
        Ok(())
    }

    fn refresh(&mut self) {
        unsafe { SendMessageW(self.list, LB_RESETCONTENT, 0, 0) };
        self.running = Window::running()
            .into_iter()
            .filter(|window| {
                let label = window.label();
                unsafe { SendMessageW(self.list, LB_ADDSTRING, 0, label.as_ptr() as LPARAM) >= 0 }
            })
            .collect();
    }

    fn select(&mut self, hwnd: HWND) -> io::Result<()> {
        let Some(bounds) = self.bounds else {
            return Err(io::Error::other("请先连接 RustDesk 并等待虚拟屏上线"));
        };
        let index = unsafe { SendMessageW(self.list, LB_GETCURSEL, 0, 0) };
        if index < 0 || index as usize >= self.running.len() {
            return Ok(());
        }
        self.placed = None;
        let window = self.running.remove(index as usize);
        self.refresh();
        self.placed = Some(window.place(bounds)?);
        self.layout(hwnd)
    }

    fn expand(&self, hwnd: HWND) -> io::Result<()> {
        unsafe { ShowWindow(self.library, SW_HIDE) };
        let (x, y) = self
            .bounds
            .map_or((32, 32), |bounds| (bounds.left, bounds.top));
        move_panel(hwnd, x, y, 380, 410)
    }

    fn layout(&self, hwnd: HWND) -> io::Result<()> {
        if let (Some(bounds), Some(_)) = (self.bounds, &self.placed) {
            unsafe { ShowWindow(self.library, SW_SHOW) };
            return move_panel(hwnd, bounds.left, bounds.bottom - 85, 205, 85);
        }
        self.expand(hwnd)
    }

    fn notice(&self, message: &str) {
        unsafe { SetWindowTextW(self.status, wide(message).as_ptr()) };
    }
}

impl Drop for Panel {
    fn drop(&mut self) {
        self.placed = None;
        if let Some(driver) = self.driver.take() {
            if let Err(error) = driver.remove() {
                eprintln!("cannot remove the RustDesk Snug monitor: {error}");
            }
        }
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
                        OPEN => panel.select(hwnd),
                        RESTORE | SHOW_LIBRARY => {
                            panel.placed = None;
                            panel.refresh();
                            panel.expand(hwnd)
                        }
                        REFRESH => {
                            panel.refresh();
                            Ok(())
                        }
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
