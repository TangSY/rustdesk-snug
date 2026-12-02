use rustdesk_snug_windows::{ipc, session::SessionSample};
use std::{
    ffi::OsString,
    fs::{self, File, OpenOptions},
    io::{self, Read, Write},
    os::windows::{
        ffi::OsStringExt,
        fs::OpenOptionsExt,
        io::{AsRawHandle, FromRawHandle, OwnedHandle},
    },
    path::Path,
    ptr,
};
use windows_sys::Win32::{
    Foundation::{ERROR_IO_PENDING, HANDLE},
    Storage::FileSystem::{
        ReadFile, WriteFile, FILE_FLAG_OVERLAPPED, FILE_GENERIC_READ, FILE_WRITE_DATA,
        SECURITY_IDENTIFICATION,
    },
    System::{
        Pipes::{GetNamedPipeServerProcessId, GetNamedPipeServerSessionId},
        RemoteDesktop::ProcessIdToSessionId,
        Threading::{
            CreateEventW, GetCurrentProcessId, OpenProcess, QueryFullProcessImageNameW,
            PROCESS_QUERY_LIMITED_INFORMATION,
        },
        IO::{CancelIoEx, GetOverlappedResult, GetOverlappedResultEx, OVERLAPPED},
    },
};

pub fn sample(expected: &Path) -> io::Result<SessionSample> {
    let file = OpenOptions::new()
        .access_mode(FILE_GENERIC_READ | FILE_WRITE_DATA)
        .share_mode(0)
        .custom_flags(FILE_FLAG_OVERLAPPED)
        .security_qos_flags(SECURITY_IDENTIFICATION)
        .open(r"\\.\pipe\RustDesk\query_snug_viewport")?;

    authenticate(file.as_raw_handle(), expected)?;
    let event = unsafe { CreateEventW(ptr::null(), 1, 0, ptr::null()) };
    if event.is_null() {
        return Err(io::Error::last_os_error());
    }
    let event = unsafe { OwnedHandle::from_raw_handle(event) };
    ipc::request(&mut Pipe { file, event })
}

fn authenticate(pipe: HANDLE, expected: &Path) -> io::Result<()> {
    let (mut pid, mut peer_session, mut local_session) = (0, 0, 0);
    // A pipe name is not an identity. The server must live in the current
    // desktop session and run from the protected RustDesk installation.
    let ok = unsafe {
        GetNamedPipeServerProcessId(pipe, &mut pid) != 0
            && GetNamedPipeServerSessionId(pipe, &mut peer_session) != 0
            && ProcessIdToSessionId(GetCurrentProcessId(), &mut local_session) != 0
    };
    if !ok {
        return Err(io::Error::last_os_error());
    }
    if pid == 0 || peer_session != local_session {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "RustDesk IPC belongs to another session",
        ));
    }

    let handle = unsafe { OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, 0, pid) };
    if handle.is_null() {
        return Err(io::Error::last_os_error());
    }
    let process = unsafe { OwnedHandle::from_raw_handle(handle) };
    let mut path = vec![0u16; 32768];
    let mut len = path.len() as u32;
    if unsafe {
        QueryFullProcessImageNameW(process.as_raw_handle(), 0, path.as_mut_ptr(), &mut len)
    } == 0
    {
        return Err(io::Error::last_os_error());
    }
    let actual = fs::canonicalize(OsString::from_wide(&path[..len as usize]))?;
    if !actual
        .as_os_str()
        .eq_ignore_ascii_case(expected.as_os_str())
    {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "RustDesk IPC executable does not match the installed app",
        ));
    }

    let mut verified_pid = 0;
    if unsafe { GetNamedPipeServerProcessId(pipe, &mut verified_pid) } == 0 || verified_pid != pid {
        return Err(io::Error::new(
            io::ErrorKind::PermissionDenied,
            "RustDesk IPC process changed",
        ));
    }
    Ok(())
}

struct Pipe {
    file: File,
    event: OwnedHandle,
}

impl Pipe {
    fn transfer(
        &self,
        operation: impl FnOnce(HANDLE, *mut u32, *mut OVERLAPPED) -> i32,
    ) -> io::Result<usize> {
        let pipe = self.file.as_raw_handle();
        let mut result = 0;
        let mut overlapped = OVERLAPPED {
            hEvent: self.event.as_raw_handle(),
            ..Default::default()
        };
        if operation(pipe, &mut result, &mut overlapped) != 0 {
            return Ok(result as usize);
        }
        let error = io::Error::last_os_error();
        if error.raw_os_error() != Some(ERROR_IO_PENDING as i32) {
            return Err(error);
        }
        if unsafe { GetOverlappedResultEx(pipe, &mut overlapped, &mut result, 300, 0) } != 0 {
            return Ok(result as usize);
        }
        let error = io::Error::last_os_error();
        // Even on timeout, let Windows finish with the stack buffer before we return.
        unsafe {
            CancelIoEx(pipe, &overlapped);
            GetOverlappedResult(pipe, &overlapped, &mut result, 1);
        }
        Err(error)
    }
}

impl Read for Pipe {
    fn read(&mut self, buffer: &mut [u8]) -> io::Result<usize> {
        self.transfer(|pipe, count, overlapped| unsafe {
            ReadFile(
                pipe,
                buffer.as_mut_ptr(),
                buffer.len() as u32,
                count,
                overlapped,
            )
        })
    }
}

impl Write for Pipe {
    fn write(&mut self, buffer: &[u8]) -> io::Result<usize> {
        self.transfer(|pipe, count, overlapped| unsafe {
            WriteFile(
                pipe,
                buffer.as_ptr(),
                buffer.len() as u32,
                count,
                overlapped,
            )
        })
    }

    fn flush(&mut self) -> io::Result<()> {
        Ok(())
    }
}
