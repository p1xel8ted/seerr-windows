# Register Seerr as a Windows service using NSSM.
# Must be run from an elevated (Administrator) PowerShell.
# Downloads NSSM into windows\ on first use.

. (Join-Path $PSScriptRoot '_env.ps1')
Assert-Node

# Need admin to create a service.
$isAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
if (-not $isAdmin) {
    throw "Run this in an elevated PowerShell (right-click > Run as administrator)."
}

# Seerr must have been built first.
$entry = Join-Path $SeerrRoot 'dist\index.js'
if (-not (Test-Path $entry)) {
    throw "dist\index.js not found. Build first:  .\windows\build.ps1"
}

# Fetch NSSM if we do not already have it.
$nssm = Join-Path $WindowsDir 'nssm.exe'
if (-not (Test-Path $nssm)) {
    Write-Host "Downloading NSSM..."
    $zip = Join-Path $WindowsDir 'nssm.zip'
    $tmp = Join-Path $WindowsDir 'nssm-tmp'
    Invoke-WebRequest -Uri 'https://nssm.cc/release/nssm-2.24.zip' -OutFile $zip
    Expand-Archive -Path $zip -DestinationPath $tmp -Force
    Copy-Item (Join-Path $tmp 'nssm-2.24\win64\nssm.exe') $nssm -Force
    Remove-Item $zip, $tmp -Recurse -Force
}

# Make sure the data folders exist; sqlite will not create them.
foreach ($d in @('db', 'logs')) {
    New-Item -ItemType Directory -Force -Path (Join-Path $SeerrRoot "config\$d") | Out-Null
}
$serviceLog = Join-Path $SeerrRoot 'config\logs\service.log'

# Remove any previous copy so re-running is clean.
if (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue) {
    & $nssm stop   $ServiceName        | Out-Null
    & $nssm remove $ServiceName confirm | Out-Null
}

Write-Host "Registering service '$ServiceName'..."
& $nssm install $ServiceName $NodeExe 'dist\index.js'
& $nssm set $ServiceName AppDirectory $SeerrRoot
& $nssm set $ServiceName AppEnvironmentExtra "NODE_ENV=production" "CONFIG_DIRECTORY=$ConfigDir" "PORT=$Port"
& $nssm set $ServiceName Start SERVICE_DELAYED_AUTO_START
& $nssm set $ServiceName DisplayName "Seerr (media request manager)"
& $nssm set $ServiceName Description "Seerr - request and discovery manager for Plex/Jellyfin/Emby. http://localhost:$Port"
& $nssm set $ServiceName AppStdout $serviceLog
& $nssm set $ServiceName AppStderr $serviceLog
& $nssm set $ServiceName AppRotateFiles 1
& $nssm set $ServiceName AppRotateBytes 10485760

Write-Host "Starting service..."
& $nssm start $ServiceName

Write-Host ""
Write-Host "Done. Seerr should be live at http://localhost:$Port"
Write-Host "Service log: $serviceLog"
Write-Host "Stop/remove later with:  .\windows\Uninstall-SeerrService.ps1"
