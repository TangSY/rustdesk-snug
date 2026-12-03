[CmdletBinding()]
param(
    [switch]$Driver,
    [string]$SignedDriverDirectory,
    [string]$SignTool = 'signtool.exe'
)

$ErrorActionPreference = 'Stop'
$Repo = Split-Path -Parent $PSScriptRoot
$Out = Join-Path $Repo '.rustdesk-snug/windows'
$Target = 'x86_64-pc-windows-msvc'
$Manifest = Join-Path $PSScriptRoot 'Cargo.toml'

cargo test --locked --manifest-path $Manifest --target $Target --target-dir "$Out/cargo"
if ($LASTEXITCODE -ne 0) { throw 'Windows tests failed' }
cargo build --locked --release --manifest-path $Manifest --target $Target --target-dir "$Out/cargo"
if ($LASTEXITCODE -ne 0) { throw 'Windows app build failed' }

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

if ($Driver) {
    $MsBuild = (Get-Command msbuild.exe -ErrorAction Stop).Source
    $DriverOut = (New-Item -ItemType Directory -Path "$Out/driver" -Force).FullName
    $Project = Join-Path $PSScriptRoot 'driver/RustDeskSnugIdd.vcxproj'
    $PreviousDate = $env:STAMPINF_DATE
    $PreviousVersion = $env:STAMPINF_VERSION
    $PrivatePackage = $env:PRIVATE_DRIVER_PACKAGE
    try {
        # StampInf uses the SDK version or a development timestamp by default.
        $env:STAMPINF_DATE = $SourceStamp.Date.ToString('MM/dd/yyyy', [cultureinfo]::InvariantCulture)
        $env:STAMPINF_VERSION = $SourceStamp.Version.ToString()
        $env:PRIVATE_DRIVER_PACKAGE = $null
        & $MsBuild $Project /m /t:Build /p:Configuration=Release /p:Platform=x64 /p:SignMode=Off "/p:OutDir=$DriverOut/" "/p:IntDir=$Out/driver-obj/"
        if ($LASTEXITCODE -ne 0) { throw 'Windows display driver build failed' }
    } finally {
        $env:STAMPINF_DATE = $PreviousDate
        $env:STAMPINF_VERSION = $PreviousVersion
        $env:PRIVATE_DRIVER_PACKAGE = $PrivatePackage
    }
    if (-not (Get-ChildItem $DriverOut -Recurse -Filter RustDeskSnugIdd.dll -File)) {
        throw 'Windows display driver DLL was not generated'
    }
    $Infs = @(Get-ChildItem $DriverOut -Recurse -Filter RustDeskSnugIdd.inf -File)
    if ($Infs.Count -eq 0) { throw 'Stamped driver INF was not generated' }
    foreach ($Inf in $Infs) {
        & $Manager -Action CheckInf -PackageDirectory $Inf.DirectoryName
        Confirm-DriverStamp -Folder $Inf.DirectoryName
    }
    Write-Host "Driver output: $DriverOut (requires Windows production signing)"
}
if ($SignedDriverDirectory) {
    $DriverDir = (Get-Item -LiteralPath $SignedDriverDirectory).FullName
    & $Manager -Action Verify -PackageDirectory $DriverDir -SignTool $SignTool
    Confirm-DriverStamp -Folder $DriverDir
    $DriverFiles = @(
        "$DriverDir/RustDeskSnugIdd.inf",
        "$DriverDir/RustDeskSnugIdd.cat",
        "$DriverDir/RustDeskSnugIdd.dll",
        "$PSScriptRoot/driver/LICENSE"
    )
    Write-Package -Name 'rustdesk-snug-iddcx-x64.zip' -Files $DriverFiles
}
