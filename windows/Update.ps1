# Pull the latest Seerr code and apply it to this install.
#
# Updates the develop mirror from upstream, merges it into the windows
# branch, rebuilds, and restarts the service. It stays on the windows
# branch the whole time and rolls back a failed merge, so a bad update
# never leaves you half-applied or with the windows files missing.
# Run from an elevated PowerShell if you want it to restart the service.

. (Join-Path $PSScriptRoot '_env.ps1')

# git writes normal progress to stderr ("From github...", "Everything
# up-to-date"), which would otherwise be turned into a fatal error here.
# Capture every git call so only the real exit code decides success.
$ErrorActionPreference = 'Continue'

function Invoke-RepoGit {
    param([Parameter(Mandatory, ValueFromRemainingArguments)] [string[]] $GitArgs)
    $output = & git @GitArgs 2>&1 | Out-String
    return [pscustomobject]@{ Code = $LASTEXITCODE; Output = $output.TrimEnd() }
}

Push-Location $SeerrRoot
try {
    if ((Invoke-RepoGit status --porcelain).Output) {
        throw "You have uncommitted changes. Commit or stash them first."
    }

    # Work on the windows branch.
    if ((Invoke-RepoGit rev-parse --abbrev-ref HEAD).Output -ne 'windows') {
        $r = Invoke-RepoGit checkout windows
        if ($r.Code) { throw "Could not switch to the windows branch.`n$($r.Output)" }
    }

    # Make sure upstream Seerr is wired up.
    if ((Invoke-RepoGit remote).Output -notmatch 'upstream') {
        Invoke-RepoGit remote add upstream https://github.com/seerr-team/seerr.git | Out-Null
    }

    # Bring the develop mirror up to upstream without checking it out.
    # Fast-forward only: develop is meant to track upstream exactly.
    Write-Host "Fetching latest Seerr..."
    $r = Invoke-RepoGit fetch upstream develop:develop
    if ($r.Code) {
        throw "develop won't fast-forward to upstream (it has diverged). Sort it out by hand.`n$($r.Output)"
    }
    Invoke-RepoGit push origin develop | Out-Null

    # Merge the updates into windows (we are already on it).
    $before = (Invoke-RepoGit rev-parse HEAD).Output
    Write-Host "Merging updates into the windows branch..."
    $r = Invoke-RepoGit merge --no-edit develop
    if ($r.Code) {
        Invoke-RepoGit merge --abort | Out-Null
        throw "Update hit a merge conflict and was rolled back. Upstream changed files the Windows layer also touches. Resolve it by hand.`n$($r.Output)"
    }
    $after = (Invoke-RepoGit rev-parse HEAD).Output

    if ($before -eq $after) {
        Write-Host "Already up to date. Nothing to build."
        return
    }

    Write-Host "Pulled in new changes. Rebuilding..."
    Invoke-RepoGit push origin windows | Out-Null
    & (Join-Path $WindowsDir 'build.ps1')

    if (Get-Service $ServiceName -ErrorAction SilentlyContinue) {
        try {
            Restart-Service $ServiceName -ErrorAction Stop
            Write-Host "Service restarted. Seerr is on the latest version."
        }
        catch {
            Write-Host "Built, but could not restart the service (needs admin)."
            Write-Host "Run in an elevated PowerShell:  Restart-Service $ServiceName"
        }
    }
    else {
        Write-Host "Built. Service is not installed - start with .\windows\run.ps1 or install it."
    }
}
finally {
    Pop-Location
}
