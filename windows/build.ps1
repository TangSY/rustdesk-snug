[CmdletBinding()]
param(
    [switch]$Driver,
    [switch]$DriverOnly,
    [string]$DriverSigningThumbprint,
    [string]$SignedDriverDirectory,
    [string]$SignTool
)

$ErrorActionPreference = 'Stop'
$Repo = Split-Path -Parent $PSScriptRoot
$Out = Join-Path $Repo '.rustdesk-snug/windows'
$Target = 'x86_64-pc-windows-msvc'
$Manifest = Join-Path $PSScriptRoot 'Cargo.toml'

if (($DriverOnly -or $DriverSigningThumbprint) -and -not $Driver) {
    throw 'DriverOnly and DriverSigningThumbprint require -Driver'
}
if ($DriverSigningThumbprint -and $SignedDriverDirectory) {
    throw 'Choose either local development signing or an external signed driver'
}

function Write-Package {
    param([string]$Name, [string[]]$Files, [string]$EntryPrefix = '')

    $Archive = Join-Path $Out $Name
    $Temporary = Join-Path $Out "$Name.$([guid]::NewGuid()).tmp"
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    try {
        $Zip = [IO.Compression.ZipFile]::Open($Temporary, [IO.Compression.ZipArchiveMode]::Create)
        try {
            foreach ($File in $Files) {
                $EntryName = $EntryPrefix + (Split-Path -Leaf $File)
                [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($Zip, $File, $EntryName)
            }
        } finally {
            $Zip.Dispose()
        }
        $Zip = [IO.Compression.ZipFile]::OpenRead($Temporary)
        try {
            if ($Zip.Entries.Count -ne $Files.Count) {
                throw "Unexpected file count in $Archive"
            }
            foreach ($File in $Files) {
                $Entry = $Zip.GetEntry($EntryPrefix + (Split-Path -Leaf $File))
                if ($null -eq $Entry) { throw "$Archive is missing $File" }
                $Stream = $Entry.Open()
                try {
                    $ArchivedHash = (Get-FileHash -InputStream $Stream -Algorithm SHA256).Hash
                } finally {
                    $Stream.Dispose()
                }
                if ((Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -cne $ArchivedHash) {
                    throw "$File does not match the archived copy"
                }
            }
        } finally {
            $Zip.Dispose()
        }
        Move-Item -LiteralPath $Temporary -Destination $Archive -Force
    } finally {
        if (Test-Path -LiteralPath $Temporary) { Remove-Item -LiteralPath $Temporary }
    }
    $Digest = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath "$Archive.sha256" -Encoding ascii -NoNewline -Value "$Digest  $Name`n"
    Write-Host "Verified package: $Archive"
}

if (-not $DriverOnly) {
    cargo test --locked --manifest-path $Manifest --target $Target --target-dir "$Out/cargo"
    if ($LASTEXITCODE -ne 0) { throw 'Windows tests failed' }
    cargo build --locked --release --manifest-path $Manifest --target $Target --target-dir "$Out/cargo"
    if ($LASTEXITCODE -ne 0) { throw 'Windows app build failed' }
    $AppExe = "$Out/cargo/$Target/release/rustdesk-snug-windows.exe"
    & $AppExe --help
    if ($LASTEXITCODE -ne 0) { throw 'Windows app smoke check failed' }
    $AppFiles = @(
        $AppExe,
        "$PSScriptRoot/manage-driver.ps1",
        "$PSScriptRoot/README.md",
        "$Repo/LICENSE"
    )
    Write-Package -Name 'rustdesk-snug-windows-x64.zip' -Files $AppFiles -EntryPrefix 'app/'
}

if ($Driver -or $SignedDriverDirectory) {
    $Manager = Join-Path $PSScriptRoot 'manage-driver.ps1'
    $SourceStamp = & $Manager -Action ReadStamp -PackageDirectory "$PSScriptRoot/driver"
}

function Confirm-DriverStamp {
    param([string]$Folder)

    $Stamp = & $Manager -Action ReadStamp -PackageDirectory $Folder
    if ($Stamp.Version -ne $SourceStamp.Version -or $Stamp.Date -ne $SourceStamp.Date) {
        throw "DriverVer in $Folder does not match the INF in this checkout"
    }
}

function Find-KitTool {
    param([string]$RelativePath)

    $SdkBin = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits/10/bin'
    $Tool = Get-ChildItem -LiteralPath $SdkBin -Directory |
        Where-Object Name -Match '^\d+\.\d+\.\d+\.\d+$' |
        Sort-Object { [version]$_.Name } -Descending |
        ForEach-Object { Join-Path $_.FullName $RelativePath } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
        Select-Object -First 1
    if (-not $Tool) { throw "Windows SDK/WDK tool is unavailable: $RelativePath" }
    return $Tool
}

if ($Driver) {
    $MsBuild = (Get-Command msbuild.exe -CommandType Application -ErrorAction SilentlyContinue).Source
    if (-not $MsBuild) {
        $VsWhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
        $MsBuild = & $VsWhere -latest -requires Microsoft.Component.MSBuild -find 'MSBuild\Current\Bin\MSBuild.exe'
        if ($LASTEXITCODE -ne 0 -or -not $MsBuild) { throw 'Visual Studio MSBuild is unavailable' }
    }
    $DriverOut = (New-Item -ItemType Directory -Path "$Out/wdk-$([guid]::NewGuid())" -Force).FullName
    $Project = Join-Path $PSScriptRoot 'driver/RustDeskSnugIdd.vcxproj'
    $PreviousDate = $env:STAMPINF_DATE
    $PreviousVersion = $env:STAMPINF_VERSION
    $PrivatePackage = $env:PRIVATE_DRIVER_PACKAGE
    try {
        # StampInf uses the SDK version or a development timestamp by default.
        $env:STAMPINF_DATE = $SourceStamp.Date.ToString('MM/dd/yyyy', [cultureinfo]::InvariantCulture)
        $env:STAMPINF_VERSION = $SourceStamp.Version.ToString()
        $env:PRIVATE_DRIVER_PACKAGE = $null
        & $MsBuild $Project /m /t:Build /p:Configuration=Release /p:Platform=x64 /p:PlatformToolset=WindowsUserModeDriver10.0 /p:SignMode=Off /p:EnableInf2cat=false "/p:OutDir=$DriverOut/" "/p:IntDir=$DriverOut/obj/"
        if ($LASTEXITCODE -ne 0) { throw 'Windows display driver build failed' }
    } finally {
        $env:STAMPINF_DATE = $PreviousDate
        $env:STAMPINF_VERSION = $PreviousVersion
        $env:PRIVATE_DRIVER_PACKAGE = $PrivatePackage
    }
    $BuiltInf = Join-Path $DriverOut 'RustDeskSnugIdd.inf'
    $BuiltDll = Join-Path $DriverOut 'RustDeskSnugIdd.dll'
    foreach ($File in @($BuiltInf, $BuiltDll)) {
        if (-not (Test-Path -LiteralPath $File -PathType Leaf)) { throw "WDK output missing: $File" }
    }
    & $Manager -Action CheckInf -PackageDirectory $DriverOut
    Confirm-DriverStamp -Folder $DriverOut
    Write-Host "Unsigned WDK output: $DriverOut"
}

if ($DriverSigningThumbprint) {
    if ($DriverSigningThumbprint -notmatch '^[0-9a-fA-F]{40}$') { throw 'Expected a certificate thumbprint' }
    $Signer = Get-Item -LiteralPath "Cert:\CurrentUser\My\$DriverSigningThumbprint"
    if (-not $Signer.HasPrivateKey) { throw 'The development signing certificate has no private key' }
    if (-not $SignTool) { $SignTool = Find-KitTool -RelativePath 'x64/signtool.exe' }
    $Inf2Cat = Find-KitTool -RelativePath 'x86/Inf2Cat.exe'
    $SignedDriverDirectory = (New-Item -ItemType Directory -Path "$DriverOut/signed").FullName
    Copy-Item -LiteralPath $BuiltInf, $BuiltDll -Destination $SignedDriverDirectory
    $Dll = Join-Path $SignedDriverDirectory 'RustDeskSnugIdd.dll'
    $Cat = Join-Path $SignedDriverDirectory 'RustDeskSnugIdd.cat'
    & $SignTool sign /fd SHA256 /sha1 $DriverSigningThumbprint $Dll
    if ($LASTEXITCODE -ne 0) { throw 'Signing the UMDF DLL failed' }

    # CAT 必须覆盖签名后的 DLL 字节。
    & $Inf2Cat "/driver:$SignedDriverDirectory" '/os:10_VB_X64,10_CO_X64,10_NI_X64,10_GE_X64' /uselocaltime
    if ($LASTEXITCODE -ne 0) { throw 'Inf2Cat failed to create the driver catalog' }
    & $SignTool sign /fd SHA256 /sha1 $DriverSigningThumbprint $Cat
    if ($LASTEXITCODE -ne 0) { throw 'Signing the driver catalog failed' }
    Export-Certificate -Cert $Signer -FilePath (Join-Path $SignedDriverDirectory 'RustDeskSnugIdd.cer') | Out-Null
}

if ($SignedDriverDirectory) {
    $DriverDir = (Get-Item -LiteralPath $SignedDriverDirectory).FullName
    if (-not $SignTool) { $SignTool = Find-KitTool -RelativePath 'x64/signtool.exe' }
    & $Manager -Action Verify -PackageDirectory $DriverDir -SignTool $SignTool -DevelopmentCertificate:([bool]$DriverSigningThumbprint)
    Confirm-DriverStamp -Folder $DriverDir
    $DriverFiles = @(
        "$DriverDir/RustDeskSnugIdd.inf",
        "$DriverDir/RustDeskSnugIdd.cat",
        "$DriverDir/RustDeskSnugIdd.dll",
        "$PSScriptRoot/driver/LICENSE"
    )
    if ($DriverSigningThumbprint) { $DriverFiles += "$DriverDir/RustDeskSnugIdd.cer" }
    Write-Package -Name 'rustdesk-snug-iddcx-x64.zip' -Files $DriverFiles
}
