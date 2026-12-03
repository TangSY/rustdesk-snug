[CmdletBinding()]
param(
    [ValidateSet('Status', 'ReadStamp', 'CheckInf', 'Verify', 'Install')]
    [string]$Action = 'Status',
    [string]$PackageDirectory = (Join-Path $PSScriptRoot 'driver'),
    [string]$SignTool = 'signtool.exe',
    [switch]$DevelopmentCertificate
)

$ErrorActionPreference = 'Stop'
$HardwareId = 'Root\RustDeskSnugIdd'
$Files = @('RustDeskSnugIdd.inf', 'RustDeskSnugIdd.cat', 'RustDeskSnugIdd.dll')

function Get-SnugDevice {
    foreach ($Device in Get-PnpDevice -Class Display -PresentOnly) {
        $Ids = Get-PnpDeviceProperty -InstanceId $Device.InstanceId -KeyName 'DEVPKEY_Device_HardwareIds'
        if ($Ids.Data -contains $HardwareId) { $Device }
    }
}

function Get-DriverStamp {
    $Inf = Join-Path $PackageDirectory 'RustDeskSnugIdd.inf'
    $Stamp = @(Select-String -LiteralPath $Inf -Pattern '^\s*DriverVer\s*=\s*(\d{1,2}/\d{1,2}/\d{4})\s*,\s*(\d+\.\d+\.\d+\.\d+)\s*(?:;.*)?$')
    if ($Stamp.Count -ne 1) { throw "Expected one DriverVer directive in $Inf" }
    $Parts = $Stamp[0].Matches[0].Groups
    [pscustomobject]@{
        Date = [datetime]::ParseExact($Parts[1].Value, 'M/d/yyyy', [cultureinfo]::InvariantCulture)
        Version = [version]$Parts[2].Value
    }
}

function Confirm-DriverInf {
    param([string]$Inf)

    $Directives = (Get-Content -LiteralPath $Inf -Raw) -replace '(?m)^[ \t]*;[^\r\n]*', ''
    if ($Directives -match '\$(ARCH|UMDFVERSION)\$') {
        throw "The driver INF has unexpanded WDK placeholders. Run the WDK build before signing $Inf"
    }
    if ($Directives -notmatch '(?m)^[ \t]*\[[^\]\r\n]+\.NTamd64(?:\.[^\]\r\n]+)?\][ \t]*(?:;[^\r\n]*)?\r?$') {
        throw "Expected a stamped x64 model section in $Inf"
    }
    if ($Directives -notmatch '(?m)^[ \t]*CatalogFile[ \t]*=[ \t]*RustDeskSnugIdd\.cat[ \t]*(?:;[^\r\n]*)?\r?$') {
        throw "Expected $Inf to reference the RustDeskSnugIdd.cat catalog"
    }
    $Model = Select-String -LiteralPath $Inf -Pattern '^\s*%DeviceName%\s*=\s*[^,]+,\s*(\S+)\s*$'
    if (-not $Model -or @($Model | Where-Object { $_.Matches[0].Groups[1].Value -ne $HardwareId }).Count -ne 0) {
        throw "Expected the RustDesk Snug display model in $Inf"
    }
}

function Confirm-Package {
    $Folder = (Get-Item -LiteralPath $PackageDirectory).FullName
    foreach ($Name in $Files) {
        if (-not (Test-Path -LiteralPath (Join-Path $Folder $Name) -PathType Leaf)) {
            throw "Missing file in driver package: $Name"
        }
    }

    $Inf = Join-Path $Folder 'RustDeskSnugIdd.inf'
    $Cat = Join-Path $Folder 'RustDeskSnugIdd.cat'
    Confirm-DriverInf -Inf $Inf
    $Dll = Join-Path $Folder 'RustDeskSnugIdd.dll'
    $Reader = [IO.BinaryReader]::new([IO.File]::OpenRead($Dll))
    try {
        $Reader.BaseStream.Position = 0x3c
        $Reader.BaseStream.Position = $Reader.ReadUInt32()
        if ($Reader.ReadUInt32() -ne 0x00004550 -or $Reader.ReadUInt16() -ne 0x8664) {
            throw "Expected an x64 PE driver DLL in $Dll"
        }
    } finally {
        $Reader.Dispose()
    }
    $Tool = (Get-Command $SignTool -CommandType Application).Source
    $Policy = '/kp'
    if ($DevelopmentCertificate) {
        $Certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::new(
            (Join-Path $Folder 'RustDeskSnugIdd.cer')
        )
        $Signature = Get-AuthenticodeSignature -LiteralPath $Cat
        if ($Signature.SignerCertificate.Thumbprint -ne $Certificate.Thumbprint) {
            throw 'The catalog signer does not match the bundled development certificate'
        }
        $Policy = '/pa'
    }
    & $Tool verify $Policy /v $Cat
    if ($LASTEXITCODE -ne 0) { throw "SignTool policy $Policy did not accept the catalog signature" }
    foreach ($Name in @('RustDeskSnugIdd.inf', 'RustDeskSnugIdd.dll')) {
        & $Tool verify $Policy /v /c $Cat (Join-Path $Folder $Name)
        if ($LASTEXITCODE -ne 0) { throw "$Name failed verification against the signed catalog" }
    }
}

function Show-SnugDevice {
    param([version]$ExpectedVersion)

    $Devices = @(Get-SnugDevice)
    if ($Devices.Count -eq 0) {
        Write-Host "Missing virtual display device ($HardwareId)."
    } else {
        foreach ($Device in $Devices) {
            Write-Host "$($Device.InstanceId): $($Device.Status), problem $($Device.Problem)"
            if ($Device.Status -eq 'OK') {
                $Version = Get-PnpDeviceProperty -InstanceId $Device.InstanceId -KeyName 'DEVPKEY_Device_DriverVersion'
                Write-Host "Driver version: $($Version.Data)"
                if ($Devices.Count -eq 1 -and $ExpectedVersion -and [version]$Version.Data -ne $ExpectedVersion) {
                    throw "Windows is using driver $($Version.Data). The package requires $ExpectedVersion. Check the driver rank before retrying."
                }
            }
        }
    }
    if ($Devices.Count -ne 1 -or $Devices[0].Status -ne 'OK') {
        throw 'Expected exactly one healthy RustDesk Snug root device'
    }
}

if ($Action -eq 'ReadStamp') {
    Get-DriverStamp
    return
}
if ($Action -eq 'CheckInf') {
    Confirm-DriverInf -Inf (Join-Path $PackageDirectory 'RustDeskSnugIdd.inf')
    return
}
if ($Action -eq 'Status') {
    if ($PSBoundParameters.ContainsKey('PackageDirectory')) {
        Show-SnugDevice -ExpectedVersion (Get-DriverStamp).Version
    } else {
        Show-SnugDevice
    }
    return
}

Confirm-Package
if ($Action -eq 'Verify') { return }

$Identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$Principal = [Security.Principal.WindowsPrincipal]::new($Identity)
if (-not $Principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Open a Windows administrator terminal to install the driver'
}
if ([Environment]::OSVersion.Version.Build -lt 19041 -or
    [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') {
    throw 'This driver package targets Windows 10 2004 or later on x64'
}

$Devices = @(Get-SnugDevice)
if ($Devices.Count -gt 1) {
    throw 'Multiple RustDesk Snug root devices are present. Resolve them in Device Manager before proceeding.'
}
$Inf = Join-Path (Get-Item -LiteralPath $PackageDirectory).FullName 'RustDeskSnugIdd.inf'
$ExpectedVersion = (Get-DriverStamp).Version
$PSNativeCommandUseErrorActionPreference = $false
if ($Devices.Count -eq 0) {
    $DevCon = (Get-Command devcon.exe -CommandType Application).Source
    & $DevCon install $Inf $HardwareId
} else {
    # The driver store ranks updates normally. Do not force-bind any device.
    & pnputil.exe /add-driver $Inf /install
}
switch ($LASTEXITCODE) {
    0 { Show-SnugDevice -ExpectedVersion $ExpectedVersion }
    { $_ -in 1, 3010 } {
        # DevCon returns 1 for a required reboot. PnPUtil reports 3010 instead.
        if ($_ -eq 1 -and $Devices.Count -ne 0) { throw 'PnPUtil failed with exit code 1' }
        Write-Warning 'Restart Windows, then run -Action Status with the same -PackageDirectory.'
    }
    default { throw "Windows driver installation failed (exit code $_)" }
}
