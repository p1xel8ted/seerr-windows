# Run Seerr in the foreground using the bundled Node 22.
# Handy for testing, or if you would rather not install the service.
# Ctrl+C stops it. Data goes to ..\config.

. (Join-Path $PSScriptRoot '_env.ps1')
Assert-Node

# Seerr opens the sqlite file but does not create missing folders.
foreach ($d in @('db', 'logs')) {
    New-Item -ItemType Directory -Force -Path (Join-Path $SeerrRoot "config\$d") | Out-Null
}

$env:NODE_ENV         = 'production'
$env:CONFIG_DIRECTORY = $ConfigDir
$env:PORT             = $Port

Write-Host "Starting Seerr on http://localhost:$Port  (Ctrl+C to stop)"
Write-Host "Data directory: $ConfigDir"
Push-Location $SeerrRoot
try {
    & $NodeExe 'dist/index.js'
}
finally {
    Pop-Location
}
