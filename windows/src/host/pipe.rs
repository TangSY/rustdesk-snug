use rustdesk_snug_windows::{ipc, session::SessionSample};
use std::{
    ffi::OsString,
    fs::{self, File, OpenOptions},
    io::{self, Read, Write},
    mem::size_of,
    os::windows::{
        ffi::OsStringExt,
        fs::OpenOptionsExt,
        io::{AsRawHandle, FromRawHandle, OwnedHandle},
    },
    path::Path,
    ptr,
};
use windows_sys::Win32::{
    Foundation::{LocalFree, ERROR_ACCESS_DENIED, ERROR_IO_PENDING, ERROR_SUCCESS, HANDLE},
    Security::{
        Authorization::{GetSecurityInfo, SE_FILE_OBJECT},
        GetAce, GetSecurityDescriptorDacl, GetSecurityDescriptorOwner, IsValidAcl, IsWellKnownSid,
        WinLocalSystemSid, ACCESS_ALLOWED_ACE, ACE_HEADER, DACL_SECURITY_INFORMATION,
        OWNER_SECURITY_INFORMATION, PSECURITY_DESCRIPTOR,
    },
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

const CLIENT_ACCESS: u32 = FILE_GENERIC_READ | FILE_WRITE_DATA;

pub fn sample(expected: &Path) -> io::Result<SessionSample> {
    let file = OpenOptions::new()
        .access_mode(CLIENT_ACCESS)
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
    // 先核对管道所在桌面，再核对安装路径或系统服务身份。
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

    match process_image(pid) {
        Ok(image) => {
            let actual = fs::canonicalize(image)?;
            if !actual
                .as_os_str()
                .eq_ignore_ascii_case(expected.as_os_str())
            {
                return Err(ipc_rejected(
                    "RustDesk IPC executable does not match the installed app",
                ));
            }
        }
        Err(error) if error.raw_os_error() == Some(ERROR_ACCESS_DENIED as i32) => {
            // 安装版的服务进程在桌面会话中以 SYSTEM 运行，普通用户可能无法查询其路径。
            authenticate_system_pipe(pipe)?;
        }
        Err(error) => return Err(error),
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

fn process_image(pid: u32) -> io::Result<OsString> {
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
    Ok(OsString::from_wide(&path[..len as usize]))
}

fn authenticate_system_pipe(pipe: HANDLE) -> io::Result<()> {
    let mut descriptor = ptr::null_mut();
    let status = unsafe {
        GetSecurityInfo(
            pipe,
            SE_FILE_OBJECT,
            OWNER_SECURITY_INFORMATION | DACL_SECURITY_INFORMATION,
            ptr::null_mut(),
            ptr::null_mut(),
            ptr::null_mut(),
            ptr::null_mut(),
            &mut descriptor,
        )
    };
    if status != ERROR_SUCCESS {
        return Err(io::Error::from_raw_os_error(status as i32));
    }
    SecurityDescriptor(descriptor).verify_system_owner()
}

struct SecurityDescriptor(PSECURITY_DESCRIPTOR);

impl SecurityDescriptor {
    fn verify_system_owner(&self) -> io::Result<()> {
        if self.0.is_null() {
            return Err(ipc_rejected(
                "RustDesk service pipe has no security descriptor",
            ));
        }
        let (mut owner, mut acl, mut present, mut defaulted) =
            (ptr::null_mut(), ptr::null_mut(), 0, 0);
        if unsafe { GetSecurityDescriptorOwner(self.0, &mut owner, &mut defaulted) } == 0
            || unsafe { GetSecurityDescriptorDacl(self.0, &mut present, &mut acl, &mut defaulted) }
                == 0
        {
            return Err(io::Error::last_os_error());
        }
        if owner.is_null()
            || unsafe { IsWellKnownSid(owner, WinLocalSystemSid) } == 0
            || present == 0
            || acl.is_null()
            || unsafe { IsValidAcl(acl) } == 0
        {
            return Err(ipc_rejected(
                "RustDesk service pipe has no trusted owner or ACL",
            ));
        }
        const ACCESS_ALLOWED_ACE_TYPE: u8 = 0;
        for index in 0..u32::from(unsafe { (*acl).AceCount }) {
            let mut entry = ptr::null_mut();
            if unsafe { GetAce(acl, index, &mut entry) } == 0 {
                return Err(io::Error::last_os_error());
            }
            let header = unsafe { &*entry.cast::<ACE_HEADER>() };
            if header.AceType != ACCESS_ALLOWED_ACE_TYPE
                || usize::from(header.AceSize) < size_of::<ACCESS_ALLOWED_ACE>()
            {
                return Err(ipc_rejected(
                    "Unexpected access rule on RustDesk service pipe",
                ));
            }
            let entry = unsafe { &*entry.cast::<ACCESS_ALLOWED_ACE>() };
            let sid = ptr::addr_of!(entry.SidStart).cast_mut().cast();
            if unsafe { IsWellKnownSid(sid, WinLocalSystemSid) } == 0
                && entry.Mask & !CLIENT_ACCESS != 0
            {
                return Err(ipc_rejected(
                    "RustDesk service pipe grants more than client access",
                ));
            }
        }
        Ok(())
    }
}

impl Drop for SecurityDescriptor {
    fn drop(&mut self) {
        unsafe { LocalFree(self.0) };
    }
}

fn ipc_rejected(message: &'static str) -> io::Error {
    io::Error::new(io::ErrorKind::PermissionDenied, message)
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

#[cfg(test)]
mod tests {
    use super::*;
    use windows_sys::Win32::Security::Authorization::{
        ConvertStringSecurityDescriptorToSecurityDescriptorW, SDDL_REVISION_1,
    };

    fn descriptor(sddl: &str) -> SecurityDescriptor {
        let wide = super::super::wide(sddl);
        let mut descriptor = ptr::null_mut();
        let result = unsafe {
            ConvertStringSecurityDescriptorToSecurityDescriptorW(
                wide.as_ptr(),
                SDDL_REVISION_1,
                &mut descriptor,
                ptr::null_mut(),
            )
        };
        assert_ne!(result, 0, "{}", io::Error::last_os_error());
        SecurityDescriptor(descriptor)
    }

    #[test]
    fn service_pipe_allows_only_system_to_create_instances() {
        let scoped = format!("O:SYD:P(A;;GA;;;SY)(A;;0x{CLIENT_ACCESS:x};;;WD)");
        assert!(descriptor(&scoped).verify_system_owner().is_ok());

        for unsafe_pipe in ["O:SYD:P(A;;GA;;;WD)", "O:SY", "O:WDD:P(A;;GA;;;SY)"] {
            assert!(
                descriptor(unsafe_pipe).verify_system_owner().is_err(),
                "{unsafe_pipe}"
            );
        }
    }
}
