# One-shot setup for Seerr on Windows.
# Installs dependencies, builds, registers the background service,
# and opens Seerr in your browser.
#
# Run from an elevated (Administrator) PowerShell:
#   .\windows\setup.ps1

. (Join-Path $PSScriptRoot '_env.ps1')

& (Join-Path $WindowsDir 'build.ps1')
& (Join-Path $WindowsDir 'Install-SeerrService.ps1')

Write-Host "Opening browser..."
Start-Process "http://localhost:$Port"
