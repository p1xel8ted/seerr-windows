# Stop and remove the Seerr Windows service.
# Run from an elevated (Administrator) PowerShell.
# Leaves your config\ data untouched.

. (Join-Path $PSScriptRoot '_env.ps1')

$isAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
).IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)
if (-not $isAdmin) {
    throw "Run this in an elevated PowerShell (right-click > Run as administrator)."
}

$nssm = Join-Path $WindowsDir 'nssm.exe'
if (-not (Test-Path $nssm)) {
    throw "nssm.exe not found in $WindowsDir - nothing to uninstall (or it was never installed here)."
}

Write-Host "Stopping and removing service '$ServiceName'..."
& $nssm stop   $ServiceName        2>$null | Out-Null
& $nssm remove $ServiceName confirm
Write-Host "Removed. Your data in config\ was left in place."
