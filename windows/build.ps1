# Install dependencies and build Seerr using the bundled Node 22.
# Run this once, and again after pulling new Seerr code.

. (Join-Path $PSScriptRoot '_env.ps1')

# Fetch the portable Node runtime if this is a fresh clone.
& (Join-Path $PSScriptRoot 'Get-Node.ps1')
Assert-Node

Write-Host "=== Installing dependencies ==="
Invoke-Pnpm install

Write-Host "=== Building (Next.js client + server) ==="
$env:NODE_ENV = 'production'
Invoke-Pnpm build

Write-Host ""
Write-Host "Build complete. Next:"
Write-Host "  - Try it now:        .\windows\run.ps1"
Write-Host "  - Install service:   (elevated) .\windows\Install-SeerrService.ps1"
