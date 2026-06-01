# Shared settings for the Seerr-on-Windows scripts.
# Every other script dot-sources this so the Node runtime and data
# location are defined in one place only.

$ErrorActionPreference = 'Stop'

# Repo root is the parent of this windows\ folder.
$SeerrRoot   = Split-Path -Parent $PSScriptRoot
$WindowsDir  = $PSScriptRoot
$NodeDir     = Join-Path $WindowsDir 'node-v22'
$NodeExe     = Join-Path $NodeDir 'node.exe'

# All writable state (db, logs, settings, image cache) lives here.
# Seerr reads CONFIG_DIRECTORY for this. Forward slashes keep the
# sqlite path clean when Seerr appends "/db/db.sqlite3".
$ConfigDir   = (Join-Path $SeerrRoot 'config') -replace '\\', '/'

$ServiceName = 'Seerr'
$Port        = if ($env:SEERR_PORT) { $env:SEERR_PORT } else { '5055' }

function Assert-Node {
    if (-not (Test-Path $NodeExe)) {
        throw "Bundled Node not found at $NodeExe. Re-run setup.ps1."
    }
}

# Run a pnpm command using the bundled Node + its Corepack-managed pnpm.
function Invoke-Pnpm {
    param([Parameter(ValueFromRemainingArguments = $true)] [string[]] $PnpmArgs)
    Assert-Node
    $oldPath = $env:Path
    try {
        $env:Path = "$NodeDir;$NodeDir\node_modules\corepack\shims;$oldPath"
        Push-Location $SeerrRoot
        corepack pnpm @PnpmArgs
        if ($LASTEXITCODE -ne 0) { throw "pnpm $($PnpmArgs -join ' ') failed (exit $LASTEXITCODE)" }
    }
    finally {
        Pop-Location
        $env:Path = $oldPath
    }
}
