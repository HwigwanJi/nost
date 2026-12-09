[CmdletBinding()]
param(
    [switch]$DownloadOnly,
    [switch]$NoLaunch,
    [switch]$StartWithWindows
)

$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT' -or
    [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -ne 'X64') {
    throw 'This release requires x64 Windows.'
}
if ($DownloadOnly -and $StartWithWindows) {
    throw 'Choose either -DownloadOnly or -StartWithWindows.'
}
if ($PSVersionTable.PSEdition -eq 'Desktop') {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
}

$channel = 'https://github.com/HwigwanJi/nost/releases/download/ultra-desk-windows'
$manifest = Invoke-RestMethod -Uri "$channel/ultra-desk-windows-x64.json" -UseBasicParsing -TimeoutSec 30
if ($manifest.version -notmatch '\A[0-9]+\.[0-9]+\.[0-9]+\z' -or
    $manifest.installer -cne "ultra-desk-$($manifest.version)-windows-x64-setup.exe" -or
    $manifest.sha256 -notmatch '\A[A-Fa-f0-9]{64}\z' -or
    $manifest.bytes -isnot [ValueType] -or $manifest.bytes -le 0 -or $manifest.bytes -gt 256MB) {
    throw 'The Ultra Desk release manifest is invalid.'
}
$releaseVersion = [version]$manifest.version
$registration = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\UltraDesk'
$installed = Get-ItemProperty -LiteralPath $registration -ErrorAction SilentlyContinue
$exe = if ($installed.InstallLocation) { Join-Path $installed.InstallLocation 'ultra-desk-app.exe' }
$installedVersion = if ($installed.DisplayVersion) { [version]$installed.DisplayVersion }
$installCurrent = $exe -and (Test-Path -LiteralPath $exe -PathType Leaf) -and
    (Test-Path -LiteralPath (Join-Path $installed.InstallLocation 'nost-renderer/index.html') -PathType Leaf)
$status = 'already-installed'

if ($DownloadOnly -or !$installCurrent -or $installedVersion -lt $releaseVersion) {
    $temporary = Join-Path ([IO.Path]::GetTempPath()) ('ultra-desk-install-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temporary | Out-Null
    $setup = Join-Path $temporary $manifest.installer
    try {
        Invoke-WebRequest -Uri "$channel/$($manifest.installer)" -UseBasicParsing -TimeoutSec 180 -OutFile $setup
        $hash = (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash.ToLowerInvariant()
        if ((Get-Item -LiteralPath $setup).Length -ne $manifest.bytes -or
            $hash -ne $manifest.sha256) {
            throw 'The downloaded installer does not match the official release.'
        }
        if ($DownloadOnly) {
            [pscustomobject]@{ Status = 'download-verified'; Version = $releaseVersion.ToString(); Bytes = $manifest.bytes; SHA256 = $hash }
            return
        }
        if ($installedVersion -gt $releaseVersion) {
            throw 'A newer version is already registered. This installer will not downgrade it.'
        }
        if (Get-Process -Name 'ultra-desk-app' -ErrorAction SilentlyContinue) {
            throw 'Ultra Desk is running. Quit it from the tray menu and run the installer again.'
        }
        $process = Start-Process -FilePath $setup -ArgumentList '/S' -Wait -PassThru -WindowStyle Hidden
        if ($process.ExitCode -ne 0) {
            throw "Ultra Desk setup exited with code $($process.ExitCode)."
        }
        $installed = Get-ItemProperty -LiteralPath $registration
        $installedVersion = [version]$installed.DisplayVersion
        $exe = Join-Path $installed.InstallLocation 'ultra-desk-app.exe'
        if ($installedVersion -ne $releaseVersion -or !(Test-Path -LiteralPath $exe -PathType Leaf) -or
            !(Test-Path -LiteralPath (Join-Path $installed.InstallLocation 'nost-renderer/index.html') -PathType Leaf)) {
            throw 'Setup did not register the expected Ultra Desk version and renderer.'
        }
        $status = 'installed'
    } finally {
        if (Test-Path -LiteralPath $setup -PathType Leaf) { Remove-Item -LiteralPath $setup -Force }
        Remove-Item -LiteralPath $temporary
    }
}

if ($StartWithWindows) {
    $run = 'Software\Microsoft\Windows\CurrentVersion\Run'
    $command = '"' + $exe + '" --tray'
    if ($command.Length -gt 260) { throw 'The installed path is too long for Windows startup.' }
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($run)
    try {
        $key.SetValue('UltraDesk', $command, [Microsoft.Win32.RegistryValueKind]::String)
        if ($key.GetValue('UltraDesk') -cne $command) {
            throw 'Windows did not retain the login registration.'
        }
    } finally {
        $key.Dispose()
    }
    $approvalKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
    $approval = (Get-ItemProperty -LiteralPath $approvalKey -Name UltraDesk -ErrorAction SilentlyContinue).UltraDesk
    if ($approval.Length -eq 12 -and [BitConverter]::ToUInt32($approval, 0) -in 3, 7) {
        throw 'The app is registered, but Windows has disabled it. Enable Ultra Desk under Settings > Apps > Startup.'
    }
}
if (!$NoLaunch) { Start-Process -FilePath $exe }
[pscustomobject]@{ Status = $status; Version = $installedVersion.ToString(); Executable = $exe; LaunchRequested = !$NoLaunch }
