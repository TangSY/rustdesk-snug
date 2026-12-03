use super::{
    display::Driver,
    pipe, rect,
    topology::{self, Desktop, DesktopProbe},
    windows::{Recovery, Window},
};
use rustdesk_snug_windows::{
    session::{DisplayAction, DisplaySession, SessionSample},
    viewport::Viewport,
};
use std::{
    fs, io,
    path::PathBuf,
    sync::{
        atomic::{AtomicBool, Ordering},
        mpsc::{self, Receiver, RecvTimeoutError, SyncSender},
        Arc, Mutex,
    },
    thread::{self, JoinHandle},
    time::{Duration, Instant},
};
use windows_sys::Win32::Foundation::{
    ERROR_DEVICE_NOT_CONNECTED, ERROR_INVALID_HANDLE, ERROR_NOT_READY, ERROR_SHARING_VIOLATION,
    RECT,
};

const POLL: Duration = Duration::from_millis(500);
const MONITOR_RETRY: Duration = Duration::from_secs(2);

pub enum Command {
    Refresh,
    Place { revision: u64, index: usize },
    Restore,
}

#[derive(Clone)]
pub struct Snapshot {
    pub status: String,
    pub bounds: Option<RECT>,
    pub ready: bool,
    pub placed: bool,
    pub revision: u64,
    pub titles: Arc<Vec<String>>,
}

pub struct Worker {
    sender: Option<SyncSender<Command>>,
    snapshot: Arc<Mutex<Snapshot>>,
    stopping: Arc<AtomicBool>,
    thread: Option<JoinHandle<()>>,
}

impl Worker {
    pub fn start() -> io::Result<Self> {
        let recovery = Recovery::open()?;
        let (sender, receiver) = mpsc::sync_channel(8);
        let snapshot = Arc::new(Mutex::new(Snapshot {
            status: "等待已授权的 RustDesk 会话".into(),
            bounds: None,
            ready: false,
            placed: false,
            revision: 0,
            titles: Arc::new(Vec::new()),
        }));
        let updates = Arc::clone(&snapshot);
        let stopping = Arc::new(AtomicBool::new(false));
        let worker_stop = Arc::clone(&stopping);
        let thread = thread::Builder::new()
            .name("snug-windows-desktop".into())
            .spawn(move || {
                let mut desktop = DesktopWorker {
                    windows: Vec::new(),
                    recovery,
                    startup_recovered: false,
                    rustdesk: None,
                    session: DisplaySession::default(),
                    driver: None,
                    probe: DesktopProbe::default(),
                    desired: None,
                    missing_since: None,
                    placed: None,
                    updates,
                    restore_pending: false,
                    last_error: None,
                };
                desktop.run(&receiver, &worker_stop);
            })?;
        Ok(Self {
            sender: Some(sender),
            snapshot,
            stopping,
            thread: Some(thread),
        })
    }

    pub fn snapshot(&self) -> Snapshot {
        self.snapshot
            .lock()
            .unwrap_or_else(|poison| poison.into_inner())
            .clone()
    }

    pub fn send(&self, command: Command) -> io::Result<()> {
        self.sender
            .as_ref()
            .ok_or_else(|| io::Error::other("Windows 桌面线程已经退出"))?
            .try_send(command)
            .map_err(|error| match error {
                mpsc::TrySendError::Full(_) => {
                    io::Error::new(io::ErrorKind::WouldBlock, "桌面操作正在处理，请稍后重试")
                }
                mpsc::TrySendError::Disconnected(_) => io::Error::other("Windows 桌面线程已经退出"),
            })
    }
}

impl Drop for Worker {
    fn drop(&mut self) {
        self.stopping.store(true, Ordering::Relaxed);
        self.sender.take();
        if let Some(thread) = self.thread.take() {
            if thread.join().is_err() {
                eprintln!("Windows desktop worker stopped unexpectedly");
            }
        }
    }
}

struct DesktopWorker {
    windows: Vec<Window>,
    recovery: Recovery,
    startup_recovered: bool,
    rustdesk: Option<PathBuf>,
    session: DisplaySession,
    driver: Option<Driver>,
    probe: DesktopProbe,
    desired: Option<Viewport>,
    missing_since: Option<Instant>,
    placed: Option<Window>,
    updates: Arc<Mutex<Snapshot>>,
    restore_pending: bool,
    last_error: Option<String>,
}

impl DesktopWorker {
    fn run(&mut self, commands: &Receiver<Command>, stopping: &AtomicBool) {
        self.refresh();
        let mut next_tick = Instant::now();
        while !stopping.load(Ordering::Relaxed) {
            let now = Instant::now();
            if now >= next_tick {
                let result = self.tick();
                self.report(result);
                next_tick = Instant::now() + POLL;
            }
            match commands.recv_timeout(next_tick.saturating_duration_since(Instant::now())) {
                Ok(command) if !stopping.load(Ordering::Relaxed) => {
                    let result = self.command(command);
                    self.report(result);
                }
                Err(RecvTimeoutError::Timeout) => {}
                Ok(_) | Err(RecvTimeoutError::Disconnected) => break,
            }
        }
        if let Err(error) = self.restore() {
            eprintln!("cannot restore window on exit: {error}");
        }
        if let Some(driver) = self.driver.take() {
            if let Err(error) = driver.remove() {
                eprintln!("cannot remove the RustDesk Snug monitor: {error}");
            }
        }
    }

    fn command(&mut self, command: Command) -> io::Result<()> {
        match command {
            Command::Refresh => self.refresh(),
            Command::Restore => {
                let restore = self.restore();
                self.restore_pending = restore.is_err();
                restore?;
                self.refresh();
            }
            Command::Place { revision, index } => {
                let snapshot = self.updates.lock().expect("desktop snapshot");
                let bounds = snapshot
                    .bounds
                    .filter(|_| snapshot.ready && snapshot.revision == revision)
                    .ok_or_else(|| io::Error::other("请等待虚拟屏就绪，再选择当前列表中的窗口"))?;
                drop(snapshot);
                if index >= self.windows.len() {
                    return Ok(());
                }
                self.restore()?;
                let result = self.recovery.place(&self.windows[index], bounds);
                self.restore_pending = result.is_err();
                if result.is_ok() {
                    self.placed = Some(self.windows.remove(index));
                    self.updates.lock().expect("desktop snapshot").placed = true;
                }
                self.refresh();
                result?;
            }
        }
        Ok(())
    }

    fn tick(&mut self) -> io::Result<()> {
        if !self.startup_recovered {
            self.restore()
                .map_err(|error| io::Error::other(format!("无法恢复上次窗口位置：{error}")))?;
            self.startup_recovered = true;
        }
        let recovery = if self.restore_pending {
            let result = self.restore();
            self.restore_pending = result.is_err();
            result
        } else {
            Ok(())
        };
        let sample = self.viewport_sample();
        let action = self.session.observe(
            match &sample {
                Ok(sample) => *sample,
                Err(_) => SessionSample::Unavailable,
            },
            Instant::now(),
        );
        match action {
            Some(DisplayAction::Apply(mode)) => {
                self.waiting("等待显示驱动接受请求");
                self.apply_driver(mode)?;
                self.missing_since = None;
                self.desired = Some(mode);
                self.session.applied(DisplayAction::Apply(mode));
            }
            Some(DisplayAction::Remove) => {
                let restore = self.restore();
                self.restore_pending = restore.is_err();
                self.status(None, "正在撤回虚拟屏");
                if let Some(driver) = self.driver.as_ref() {
                    if let Err(error) = driver.remove() {
                        if !device_gone(&error) {
                            return Err(error);
                        }
                    }
                }
                self.driver = None;
                self.desired = None;
                self.missing_since = None;
                self.probe = DesktopProbe::default();
                self.session.applied(DisplayAction::Remove);
                restore?;
            }
            None => {}
        }

        recovery.map_err(|error| io::Error::other(format!("无法归位窗口：{error}")))?;
        if let Some(desired) = self.desired {
            match self.probe.observe(desired) {
                Ok(Desktop::WaitingForMonitor) => {
                    self.waiting("驱动已接受请求，等待虚拟屏上线");
                    let eligible_mode = match sample {
                        Ok(SessionSample::Active(viewport)) => viewport.display_mode(),
                        _ => None,
                    };
                    let now = Instant::now();
                    let missing = self.missing_since.get_or_insert(now);
                    if eligible_mode == Some(desired) && now - *missing >= MONITOR_RETRY {
                        // 驱动重启可能撤走旧屏，但控制端的分辨率仍然相同。
                        self.missing_since = Some(now);
                        self.apply_driver(desired)?;
                    }
                }
                Ok(Desktop::WaitingForMode(actual)) => self.waiting(&format!(
                    "等待 Windows 切换到 {} × {}（当前 {} × {}）",
                    desired.width, desired.height, actual.width, actual.height,
                )),
                Ok(Desktop::Ready(bounds)) => {
                    self.missing_since = None;
                    let snapshot = self.updates.lock().expect("desktop snapshot");
                    let refit = !snapshot.ready || snapshot.bounds.map(rect) != Some(rect(bounds));
                    drop(snapshot);
                    if refit {
                        if let Some(window) = &self.placed {
                            if let Err(error) = window.fit(bounds) {
                                self.waiting("窗口无法重新铺满");
                                let restore = self.restore();
                                self.restore_pending = restore.is_err();
                                return match restore {
                                    Ok(()) => {
                                        Err(io::Error::other(format!("窗口无法重新铺满：{error}")))
                                    }
                                    Err(restore) => Err(io::Error::other(format!(
                                        "窗口无法重新铺满：{error}。归位失败：{restore}"
                                    ))),
                                };
                            }
                        }
                    }
                    self.status(
                        Some(bounds),
                        &format!(
                            "Windows 虚拟屏已就绪 · {} × {}。请在 RustDesk 工具栏选屏",
                            desired.width, desired.height,
                        ),
                    );
                }
                Err(error) => {
                    self.waiting("");
                    return Err(error);
                }
            }
        } else {
            match sample {
                Ok(_) => self.status(None, "等待已授权的 RustDesk 会话"),
                Err(error) => return Err(error),
            }
        }
        Ok(())
    }

    fn apply_driver(&mut self, mode: Viewport) -> io::Result<()> {
        if self.driver.is_none() {
            self.driver = Some(Driver::open().map_err(|error| {
                io::Error::other(format!("无法连接显示驱动，请运行 --diagnose：{error}"))
            })?);
        }
        if let Err(error) = self.driver.as_ref().expect("driver opened").apply(mode) {
            if device_gone(&error) {
                self.driver = None;
            }
            let reason = match error.raw_os_error().map(|code| code as u32) {
                Some(ERROR_NOT_READY) => "显示驱动尚未就绪",
                Some(ERROR_SHARING_VIOLATION) => "另一 Windows 会话正在使用虚拟屏",
                _ => "显示驱动暂未接受请求",
            };
            return Err(io::Error::other(format!("{reason}：{error}")));
        }
        Ok(())
    }

    fn viewport_sample(&mut self) -> io::Result<SessionSample> {
        if self.rustdesk.is_none() {
            self.rustdesk = Some(installed_rustdesk()?);
        }
        match pipe::sample(self.rustdesk.as_deref().expect("RustDesk path")) {
            Ok(sample) => Ok(sample),
            Err(error)
                if matches!(
                    error.kind(),
                    io::ErrorKind::NotFound | io::ErrorKind::WouldBlock
                ) =>
            {
                Ok(SessionSample::Unavailable)
            }
            Err(error) => Err(io::Error::other(format!(
                "RustDesk 会话信息暂不可用：{error}"
            ))),
        }
    }

    fn restore(&mut self) -> io::Result<()> {
        self.recovery.restore()?;
        self.placed = None;
        self.updates.lock().expect("desktop snapshot").placed = false;
        Ok(())
    }

    fn refresh(&mut self) {
        self.windows = Window::running();
        let titles = self
            .windows
            .iter()
            .map(|window| window.title.clone())
            .collect();
        let mut snapshot = self.updates.lock().expect("desktop snapshot");
        snapshot.revision += 1;
        snapshot.titles = Arc::new(titles);
    }

    fn status(&self, bounds: Option<RECT>, status: &str) {
        let mut snapshot = self.updates.lock().expect("desktop snapshot");
        snapshot.bounds = bounds;
        snapshot.ready = bounds.is_some();
        status.clone_into(&mut snapshot.status);
    }

    fn waiting(&self, status: &str) {
        let mut snapshot = self.updates.lock().expect("desktop snapshot");
        snapshot.ready = false;
        status.clone_into(&mut snapshot.status);
    }

    fn report(&mut self, result: io::Result<()>) {
        match result {
            Ok(()) => self.last_error = None,
            Err(error) => {
                let message = error.to_string();
                if self.last_error.as_ref() != Some(&message) {
                    eprintln!("{message}");
                }
                self.updates
                    .lock()
                    .expect("desktop snapshot")
                    .status
                    .clone_from(&message);
                self.last_error = Some(message);
            }
        }
    }
}

fn device_gone(error: &io::Error) -> bool {
    matches!(
        error.raw_os_error().map(|code| code as u32),
        Some(ERROR_DEVICE_NOT_CONNECTED | ERROR_INVALID_HANDLE)
    )
}

pub fn diagnose() -> io::Result<()> {
    let endpoint = installed_rustdesk().and_then(|rustdesk| pipe::sample(&rustdesk));
    match &endpoint {
        Ok(SessionSample::Active(viewport)) => println!(
            "RustDesk: approved session {}, viewport {} × {}",
            viewport.session, viewport.width, viewport.height
        ),
        Ok(SessionSample::Idle) => {
            println!("RustDesk: viewport IPC ready, no eligible desktop session")
        }
        Ok(SessionSample::Unavailable) => println!("RustDesk: viewport IPC unavailable"),
        Err(error) => eprintln!("RustDesk viewport IPC: {error}"),
    }
    let driver = Driver::open();
    match &driver {
        Ok(_) => println!("Driver: exactly one accessible RustDesk Snug control interface"),
        Err(error) => eprintln!("Driver: {error}"),
    }
    let mode = topology::current_mode();
    match &mode {
        Ok(Some(mode)) => println!(
            "Windows CCD: active RustDesk Snug display {} × {}",
            mode.width, mode.height
        ),
        Ok(None) => println!("Windows CCD: no active RustDesk Snug display"),
        Err(error) => eprintln!("Windows CCD: {error}"),
    }
    endpoint?;
    driver?;
    mode?;
    Ok(())
}

fn installed_rustdesk() -> io::Result<PathBuf> {
    let installed = std::env::var_os("ProgramW6432")
        .or_else(|| std::env::var_os("ProgramFiles"))
        .ok_or_else(|| io::Error::new(io::ErrorKind::NotFound, "Program Files is unavailable"))?;
    let path = PathBuf::from(installed)
        .join("RustDesk")
        .join("rustdesk.exe");
    fs::canonicalize(&path).map_err(|error| {
        io::Error::other(format!(
            "无法打开默认安装目录下的 RustDesk（{}）：{error}",
            path.display()
        ))
    })
}
