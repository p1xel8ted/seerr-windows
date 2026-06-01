# Download the portable Node 22 runtime into windows\node-v22 if it is
# not already there. Seerr pins Node ^22.19.0, so we keep a private copy
# here instead of touching whatever Node is installed system-wide.
# build.ps1 calls this automatically; you can also run it on its own.

. (Join-Path $PSScriptRoot '_env.ps1')

$NodeVersion = if ($env:SEERR_NODE_VERSION) { $env:SEERR_NODE_VERSION } else { 'v22.22.3' }

if (Test-Path $NodeExe) {
    Write-Host "Node already present: $(& $NodeExe --version)"
    return
}

$zipName = "node-$NodeVersion-win-x64"
$zip = Join-Path $WindowsDir "$zipName.zip"
$url = "https://nodejs.org/dist/$NodeVersion/$zipName.zip"

Write-Host "Downloading Node $NodeVersion..."
Invoke-WebRequest -Uri $url -OutFile $zip
Write-Host "Extracting..."
Expand-Archive -Path $zip -DestinationPath $WindowsDir -Force
if (Test-Path $NodeDir) { Remove-Item $NodeDir -Recurse -Force }
Rename-Item -Path (Join-Path $WindowsDir $zipName) -NewName 'node-v22'
Remove-Item $zip -Force

Write-Host "Node ready: $(& $NodeExe --version)"
