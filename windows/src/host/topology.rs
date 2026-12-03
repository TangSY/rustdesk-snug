use rustdesk_snug_windows::viewport::Viewport;
use std::{
    io,
    mem::size_of,
    ptr,
    time::{Duration, Instant},
};
use windows_sys::{
    core::GUID,
    Win32::{
        Devices::{
            DeviceAndDriverInstallation::{
                CM_Get_DevNode_PropertyW, SetupDiCreateDeviceInfoList,
                SetupDiDestroyDeviceInfoList, SetupDiGetDeviceInterfaceDetailW,
                SetupDiOpenDeviceInterfaceW, CR_SUCCESS, HDEVINFO, SP_DEVICE_INTERFACE_DATA,
                SP_DEVICE_INTERFACE_DETAIL_DATA_W, SP_DEVINFO_DATA,
            },
            Display::*,
            Properties::{DEVPKEY_Device_ContainerId, DEVPROP_TYPE_GUID},
        },
        Foundation::{
            ERROR_INSUFFICIENT_BUFFER, ERROR_SUCCESS, INVALID_HANDLE_VALUE, LPARAM, RECT,
        },
        Graphics::Gdi::{
            ChangeDisplaySettingsExW, EnumDisplayMonitors, EnumDisplaySettingsW, GetMonitorInfoW,
            CDS_TEST, DEVMODEW, DISP_CHANGE_SUCCESSFUL, DM_PELSHEIGHT, DM_PELSWIDTH,
            ENUM_CURRENT_SETTINGS, HDC, HMONITOR, MONITORINFOEXW,
        },
        UI::WindowsAndMessaging::MONITORINFOF_PRIMARY,
    },
};

const CONTAINER: GUID = GUID::from_u128(0x67b15bd9_3e0e_4db5_860a_d0e57243a63d);

pub enum Desktop {
    WaitingForMonitor,
    WaitingForMode(Viewport),
    Ready(RECT),
}

#[derive(Default)]
pub struct DesktopProbe {
    last_change: Option<([u16; 32], Viewport, Instant)>,
}

impl DesktopProbe {
    pub fn observe(&mut self, desired: Viewport) -> io::Result<Desktop> {
        let Some((name, mode)) = active_snug_source()? else {
            return Ok(Desktop::WaitingForMonitor);
        };
        let mut search = MonitorSearch { name, screen: None };
        unsafe {
            EnumDisplayMonitors(
                ptr::null_mut(),
                ptr::null(),
                Some(find_monitor),
                std::ptr::from_mut(&mut search) as LPARAM,
            )
        };
        let Some(screen) = search.screen else {
            return Ok(Desktop::WaitingForMonitor);
        };
        if screen.monitorInfo.dwFlags & MONITORINFOF_PRIMARY != 0 {
            return Err(io::Error::other("RustDesk Snug display is primary"));
        }

        let now = Instant::now();
        if mode != desired {
            // CCD 仍报告旧模式时保留等待状态，并限频重试模式设置。
            if !self
                .last_change
                .is_some_and(|(last_name, last_mode, time)| {
                    name == last_name && desired == last_mode && now - time < Duration::from_secs(1)
                })
            {
                self.last_change = Some((name, desired, now));
                change_mode(&name, desired)?;
            }
            return Ok(Desktop::WaitingForMode(mode));
        }
        let bounds = screen.monitorInfo.rcMonitor;
        let work = screen.monitorInfo.rcWork;
        if bounds.right - bounds.left != desired.width as i32
            || bounds.bottom - bounds.top != desired.height as i32
            || work.right <= work.left
            || work.bottom <= work.top
        {
            return Ok(Desktop::WaitingForMode(mode));
        }
        self.last_change = None;
        Ok(Desktop::Ready(work))
    }
}

fn change_mode(name: &[u16; 32], desired: Viewport) -> io::Result<()> {
    let mut current = DEVMODEW {
        dmSize: size_of::<DEVMODEW>() as u16,
        ..Default::default()
    };
    if unsafe { EnumDisplaySettingsW(name.as_ptr(), ENUM_CURRENT_SETTINGS, &mut current) } == 0 {
        return Err(io::Error::last_os_error());
    }
    current.dmFields = DM_PELSWIDTH | DM_PELSHEIGHT;
    current.dmPelsWidth = desired.width;
    current.dmPelsHeight = desired.height;
    for flags in [CDS_TEST, 0] {
        let result = unsafe {
            ChangeDisplaySettingsExW(name.as_ptr(), &current, ptr::null_mut(), flags, ptr::null())
        };
        if result != DISP_CHANGE_SUCCESSFUL {
            return Err(io::Error::other(format!(
                "Windows rejected the virtual display mode ({result})"
            )));
        }
    }
    Ok(())
}

pub fn current_mode() -> io::Result<Option<Viewport>> {
    Ok(active_snug_source()?.map(|(_, mode)| mode))
}

fn active_snug_source() -> io::Result<Option<([u16; 32], Viewport)>> {
    let Some((paths, modes)) = active_paths()? else {
        return Ok(None);
    };
    let mut found = None;
    for path in &paths {
        if !matches!(
            path.targetInfo.outputTechnology,
            DISPLAYCONFIG_OUTPUT_TECHNOLOGY_INDIRECT_VIRTUAL
                | DISPLAYCONFIG_OUTPUT_TECHNOLOGY_INDIRECT_WIRED
        ) {
            continue;
        }
        let mut target = DISPLAYCONFIG_TARGET_DEVICE_NAME {
            header: DISPLAYCONFIG_DEVICE_INFO_HEADER {
                r#type: DISPLAYCONFIG_DEVICE_INFO_GET_TARGET_NAME,
                size: size_of::<DISPLAYCONFIG_TARGET_DEVICE_NAME>() as u32,
                adapterId: path.targetInfo.adapterId,
                id: path.targetInfo.id,
            },
            ..Default::default()
        };
        if unsafe { DisplayConfigGetDeviceInfo(&mut target.header) } != 0
            || target.monitorDevicePath[0] == 0
            || !is_snug_monitor(&target.monitorDevicePath)?
        {
            continue;
        }
        let source = path.sourceInfo;
        let shares_source = paths
            .iter()
            .filter(|other| {
                other.sourceInfo.id == source.id
                    && same_adapter(other.sourceInfo.adapterId, source.adapterId)
            })
            .count()
            > 1;
        if found.is_some() || shares_source {
            return Err(io::Error::other(
                "RustDesk Snug display is ambiguous or duplicated",
            ));
        }
        let index = unsafe { source.Anonymous.modeInfoIdx } as usize;
        let Some(mode) = modes.get(index).filter(|mode| {
            mode.infoType == DISPLAYCONFIG_MODE_INFO_TYPE_SOURCE
                && mode.id == source.id
                && same_adapter(mode.adapterId, source.adapterId)
        }) else {
            return Ok(None);
        };
        let mode = unsafe { mode.Anonymous.sourceMode };
        let mut name = DISPLAYCONFIG_SOURCE_DEVICE_NAME {
            header: DISPLAYCONFIG_DEVICE_INFO_HEADER {
                r#type: DISPLAYCONFIG_DEVICE_INFO_GET_SOURCE_NAME,
                size: size_of::<DISPLAYCONFIG_SOURCE_DEVICE_NAME>() as u32,
                adapterId: source.adapterId,
                id: source.id,
            },
            ..Default::default()
        };
        if unsafe { DisplayConfigGetDeviceInfo(&mut name.header) } != 0 {
            return Ok(None);
        }
        found = Some((
            name.viewGdiDeviceName,
            Viewport {
                width: mode.width,
                height: mode.height,
            },
        ));
    }
    Ok(found)
}

fn same_adapter(
    a: windows_sys::Win32::Foundation::LUID,
    b: windows_sys::Win32::Foundation::LUID,
) -> bool {
    a.HighPart == b.HighPart && a.LowPart == b.LowPart
}

fn active_paths() -> io::Result<Option<(Vec<DISPLAYCONFIG_PATH_INFO>, Vec<DISPLAYCONFIG_MODE_INFO>)>>
{
    let (mut paths, mut modes) = (0, 0);
    let status =
        unsafe { GetDisplayConfigBufferSizes(QDC_ONLY_ACTIVE_PATHS, &mut paths, &mut modes) };
    if status != ERROR_SUCCESS {
        return Err(io::Error::from_raw_os_error(status as i32));
    }
    if paths == 0 || modes == 0 {
        return Ok(None);
    }
    let mut path_buffer = vec![DISPLAYCONFIG_PATH_INFO::default(); paths as usize];
    let mut mode_buffer = vec![DISPLAYCONFIG_MODE_INFO::default(); modes as usize];
    let status = unsafe {
        QueryDisplayConfig(
            QDC_ONLY_ACTIVE_PATHS,
            &mut paths,
            path_buffer.as_mut_ptr(),
            &mut modes,
            mode_buffer.as_mut_ptr(),
            ptr::null_mut(),
        )
    };
    match status {
        ERROR_INSUFFICIENT_BUFFER => Ok(None), // 枚举期间拓扑有变化，下次轮询取新快照。
        ERROR_SUCCESS => {
            path_buffer.truncate(paths as usize);
            mode_buffer.truncate(modes as usize);
            Ok(Some((path_buffer, mode_buffer)))
        }
        _ => Err(io::Error::from_raw_os_error(status as i32)),
    }
}

struct DeviceList(HDEVINFO);
impl Drop for DeviceList {
    fn drop(&mut self) {
        unsafe { SetupDiDestroyDeviceInfoList(self.0) };
    }
}

fn is_snug_monitor(path: &[u16]) -> io::Result<bool> {
    let list = unsafe { SetupDiCreateDeviceInfoList(ptr::null(), ptr::null_mut()) };
    if list == INVALID_HANDLE_VALUE as HDEVINFO {
        return Err(io::Error::last_os_error());
    }
    let list = DeviceList(list);
    let mut interface = SP_DEVICE_INTERFACE_DATA {
        cbSize: size_of::<SP_DEVICE_INTERFACE_DATA>() as u32,
        ..Default::default()
    };
    if unsafe { SetupDiOpenDeviceInterfaceW(list.0, path.as_ptr(), 0, &mut interface) } == 0 {
        return Ok(false);
    }
    // CCD 的 monitorDevicePath 固定为 128 个 UTF-16 单元。为 SetupAPI 的路径副本
    // 留足空间并保持对齐，cbSize 仍为 API 规定的结构体大小。
    let mut detail = [0_u32; 256];
    let detail_bytes = size_of_val(&detail) as u32;
    let detail = detail
        .as_mut_ptr()
        .cast::<SP_DEVICE_INTERFACE_DETAIL_DATA_W>();
    unsafe { (*detail).cbSize = size_of::<SP_DEVICE_INTERFACE_DETAIL_DATA_W>() as u32 };
    let mut node = SP_DEVINFO_DATA {
        cbSize: size_of::<SP_DEVINFO_DATA>() as u32,
        ..Default::default()
    };
    if unsafe {
        SetupDiGetDeviceInterfaceDetailW(
            list.0,
            &interface,
            detail,
            detail_bytes,
            ptr::null_mut(),
            &mut node,
        )
    } == 0
    {
        return Err(io::Error::last_os_error());
    }
    let mut guid = GUID::from_u128(0);
    let mut property_type = 0;
    let mut size = size_of::<GUID>() as u32;
    let status = unsafe {
        CM_Get_DevNode_PropertyW(
            node.DevInst,
            &DEVPKEY_Device_ContainerId,
            &mut property_type,
            std::ptr::from_mut(&mut guid).cast(),
            &mut size,
            0,
        )
    };
    Ok(status == CR_SUCCESS
        && property_type == DEVPROP_TYPE_GUID
        && size as usize == size_of::<GUID>()
        && guid.data1 == CONTAINER.data1
        && guid.data2 == CONTAINER.data2
        && guid.data3 == CONTAINER.data3
        && guid.data4 == CONTAINER.data4)
}

struct MonitorSearch {
    name: [u16; 32],
    screen: Option<MONITORINFOEXW>,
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
        search.screen = Some(info);
        return 0;
    }
    1
}

fn terminated(wide: &[u16]) -> &[u16] {
    &wide[..wide.iter().position(|&ch| ch == 0).unwrap_or(wide.len())]
}
