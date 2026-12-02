[CmdletBinding()]
param([switch]$Driver)

$ErrorActionPreference = 'Stop'
$Repo = Split-Path -Parent $PSScriptRoot
$Out = Join-Path $Repo '.rustdesk-snug/windows'
$Target = 'x86_64-pc-windows-msvc'
$Manifest = Join-Path $PSScriptRoot 'Cargo.toml'

cargo test --locked --manifest-path $Manifest --target $Target --target-dir "$Out/cargo"
if ($LASTEXITCODE -ne 0) { throw 'Windows tests failed' }
cargo build --locked --release --manifest-path $Manifest --target $Target --target-dir "$Out/cargo"
if ($LASTEXITCODE -ne 0) { throw 'Windows app build failed' }

$Package = New-Item -ItemType Directory -Path "$Out/app" -Force
Copy-Item -LiteralPath "$Out/cargo/$Target/release/rustdesk-snug-windows.exe" -Destination $Package.FullName
Copy-Item -LiteralPath "$PSScriptRoot/README.md", "$Repo/LICENSE" -Destination $Package.FullName
Compress-Archive -LiteralPath "$Out/app" -DestinationPath "$Out/rustdesk-snug-windows-x64.zip" -Force

if ($Driver) {
    $MsBuild = (Get-Command msbuild.exe -ErrorAction Stop).Source
    $DriverOut = (New-Item -ItemType Directory -Path "$Out/driver" -Force).FullName
    $Project = Join-Path $PSScriptRoot 'driver/RustDeskSnugIdd.vcxproj'
    & $MsBuild $Project /m /t:Build /p:Configuration=Release /p:Platform=x64 /p:SignMode=Off "/p:OutDir=$DriverOut/" "/p:IntDir=$Out/driver-obj/"
    if ($LASTEXITCODE -ne 0) { throw 'Windows display driver build failed' }
    if (-not (Get-ChildItem $DriverOut -Recurse -Filter RustDeskSnugIdd.dll -File)) {
        throw 'Windows display driver DLL was not generated'
    }
    Write-Host "Driver output: $DriverOut (requires Windows production signing)"
}
Write-Host "Windows x64 app: $Out/rustdesk-snug-windows-x64.zip"
