use rustdesk_snug_windows::viewport::Viewport;
use std::{
    ffi::OsString,
    fs::{File, OpenOptions},
    io,
    mem::size_of,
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
        Foundation::{LPARAM, RECT},
        Graphics::Gdi::{
            ChangeDisplaySettingsExW, EnumDisplayDevicesW, EnumDisplayMonitors,
            EnumDisplaySettingsW, GetMonitorInfoW, CDS_TEST, DEVMODEW, DISPLAY_DEVICEW,
            DISPLAY_DEVICE_ATTACHED_TO_DESKTOP, DISPLAY_DEVICE_PRIMARY_DEVICE,
            DISP_CHANGE_SUCCESSFUL, DM_PELSHEIGHT, DM_PELSWIDTH, ENUM_CURRENT_SETTINGS, HDC,
            HMONITOR, MONITORINFOEXW,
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

pub fn work_area(desired: Viewport) -> io::Result<Option<RECT>> {
    let mut name = None;
    let mut index = 0;
    loop {
        let mut device = DISPLAY_DEVICEW {
            cb: size_of::<DISPLAY_DEVICEW>() as u32,
            ..Default::default()
        };
        if unsafe { EnumDisplayDevicesW(ptr::null(), index, &mut device, 0) } == 0 {
            break;
        }
        index += 1;
        let id = String::from_utf16_lossy(terminated(&device.DeviceID)).to_ascii_uppercase();
        let description = String::from_utf16_lossy(terminated(&device.DeviceString));
        if !id.starts_with("ROOT\\")
            || description != "RustDesk Snug Virtual Display"
            || device.StateFlags & DISPLAY_DEVICE_ATTACHED_TO_DESKTOP == 0
        {
            continue;
        }
        if device.StateFlags & DISPLAY_DEVICE_PRIMARY_DEVICE != 0 || name.is_some() {
            return Err(io::Error::other(
                "RustDesk Snug display is primary or ambiguous",
            ));
        }
        name = Some(device.DeviceName);
    }
    let Some(name) = name else { return Ok(None) };

    let mut current = DEVMODEW {
        dmSize: size_of::<DEVMODEW>() as u16,
        ..Default::default()
    };
    if unsafe { EnumDisplaySettingsW(name.as_ptr(), ENUM_CURRENT_SETTINGS, &mut current) } == 0 {
        return Err(io::Error::last_os_error());
    }
    if current.dmPelsWidth != desired.width || current.dmPelsHeight != desired.height {
        current.dmFields = DM_PELSWIDTH | DM_PELSHEIGHT;
        current.dmPelsWidth = desired.width;
        current.dmPelsHeight = desired.height;
        for flags in [CDS_TEST, 0] {
            let result = unsafe {
                ChangeDisplaySettingsExW(
                    name.as_ptr(),
                    &current,
                    ptr::null_mut(),
                    flags,
                    ptr::null(),
                )
            };
            if result != DISP_CHANGE_SUCCESSFUL {
                return Err(io::Error::other(format!(
                    "Windows rejected the virtual display mode ({result})"
                )));
            }
        }
    }

    let mut search = MonitorSearch {
        name,
        work_area: None,
    };
    unsafe {
        EnumDisplayMonitors(
            ptr::null_mut(),
            ptr::null(),
            Some(find_monitor),
            std::ptr::from_mut(&mut search) as LPARAM,
        )
    };
    Ok(search.work_area)
}

struct MonitorSearch {
    name: [u16; 32],
    work_area: Option<RECT>,
}

unsafe extern "system" fn find_monitor(
    monitor: HMONITOR,
    _: HDC,
    _: *mut RECT,
    context: LPARAM,
) -> i32 {
    let search = unsafe { &mut *(context as *mut MonitorSearch) };
    let mut info = MONITORINFOEXW::default();
    info.monitorInfo.cbSize = size_of::<MONITORINFOEXW>() as u32;
    if unsafe { GetMonitorInfoW(monitor, &mut info.monitorInfo) } != 0
        && terminated(&info.szDevice) == terminated(&search.name)
    {
        search.work_area = Some(info.monitorInfo.rcWork);
        return 0;
    }
    1
}

fn terminated(wide: &[u16]) -> &[u16] {
    &wide[..wide.iter().position(|&ch| ch == 0).unwrap_or(wide.len())]
}
