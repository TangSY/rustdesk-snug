use rustdesk_snug_windows::viewport::Viewport;
use std::{
    ffi::OsString,
    fs::{File, OpenOptions},
    io,
    os::windows::{ffi::OsStringExt, io::AsRawHandle},
    ptr,
};
use windows_sys::{
    core::GUID,
    Win32::{
        Devices::DeviceAndDriverInstallation::{
            CM_Get_Device_Interface_ListW, CM_Get_Device_Interface_List_SizeW,
            CM_GET_DEVICE_INTERFACE_LIST_PRESENT, CR_SUCCESS,
        },
        System::IO::DeviceIoControl,
    },
};

// Shared Windows ABI from driver/Control.h.
const INTERFACE: GUID = GUID {
    data1: 0x3df9dc1a,
    data2: 0xf7bd,
    data3: 0x44e1,
    data4: [0xa6, 0xe9, 0xed, 0x15, 0xf3, 0xcd, 0x4c, 0x91],
};
const APPLY: u32 = (0x22 << 16) | (2 << 14) | (0x800 << 2);
const REMOVE: u32 = (0x22 << 16) | (2 << 14) | (0x801 << 2);

pub struct Driver(File);

impl Driver {
    pub fn open() -> io::Result<Self> {
        let flags = CM_GET_DEVICE_INTERFACE_LIST_PRESENT;
        let mut size = 0;
        let result = unsafe {
            CM_Get_Device_Interface_List_SizeW(&mut size, &INTERFACE, ptr::null(), flags)
        };
        if result != CR_SUCCESS || !(2..=32768).contains(&size) {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "RustDesk Snug display driver is unavailable",
            ));
        }
        let mut list = vec![0; size as usize];
        let result = unsafe {
            CM_Get_Device_Interface_ListW(&INTERFACE, ptr::null(), list.as_mut_ptr(), size, flags)
        };
        if result != CR_SUCCESS {
            return Err(io::Error::other(format!(
                "cannot enumerate the display driver interface ({result:#x})"
            )));
        }
        let devices = list
            .split(|&ch| ch == 0)
            .filter(|name| !name.is_empty())
            .collect::<Vec<_>>();
        let [path] = devices.as_slice() else {
            return Err(io::Error::new(
                io::ErrorKind::NotFound,
                "expected one connected RustDesk Snug driver instance",
            ));
        };
        let file = OpenOptions::new()
            .read(true)
            .write(true)
            .open(OsString::from_wide(path))?;
        Ok(Self(file))
    }

    pub fn apply(&self, mode: Viewport) -> io::Result<()> {
        self.control(APPLY, &[1, mode.width, mode.height])
    }

    pub fn remove(&self) -> io::Result<()> {
        self.control(REMOVE, &[])
    }

    fn control(&self, code: u32, payload: &[u32]) -> io::Result<()> {
        let input = if payload.is_empty() {
            ptr::null()
        } else {
            payload.as_ptr().cast()
        };
        let mut bytes = 0;
        let result = unsafe {
            DeviceIoControl(
                self.0.as_raw_handle(),
                code,
                input,
                size_of_val(payload) as u32,
                ptr::null_mut(),
                0,
                &mut bytes,
                ptr::null_mut(),
            )
        };
        if result == 0 {
            Err(io::Error::last_os_error())
        } else {
            Ok(())
        }
    }
}
