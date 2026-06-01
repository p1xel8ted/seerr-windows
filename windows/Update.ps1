# Pull the latest Seerr code and apply it to this install.
#
# Updates the develop mirror from upstream, merges it into the windows
# branch, rebuilds, and restarts the service. Stops safely (rolling the
# merge back) if anything conflicts, so a bad update never leaves you
# half-applied. Run from an elevated PowerShell if you want it to restart
# the service for you.

. (Join-Path $PSScriptRoot '_env.ps1')

# Let us check git exit codes by hand instead of having them throw.
$PSNativeCommandUseErrorActionPreference = $false

Push-Location $SeerrRoot
try {
    # Refuse to run on a dirty tree - a merge could clobber your edits.
    $dirty = git status --porcelain
    if ($dirty) {
        throw "You have uncommitted changes. Commit or stash them first:`n$dirty"
    }

    # Make sure we know where upstream Seerr is.
    if ((git remote) -notcontains 'upstream') {
        git remote add upstream https://github.com/seerr-team/seerr.git
    }

    Write-Host "Fetching upstream Seerr..."
    git fetch upstream
    if ($LASTEXITCODE) { throw "git fetch upstream failed (offline?)." }
    git fetch origin 2>$null

    # Bring develop up to upstream. Fast-forward only: develop is meant to
    # be a clean mirror, so if it can't fast-forward something is off.
    git checkout develop
    if ($LASTEXITCODE) { throw "Could not switch to develop." }
    git merge --ff-only upstream/develop
    if ($LASTEXITCODE) {
        throw "develop has diverged from upstream and won't fast-forward. Sort it out by hand."
    }
    git push origin develop 2>$null

    # Fold the updates into the runnable windows branch.
    git checkout windows
    if ($LASTEXITCODE) { throw "Could not switch to windows." }
    $before = git rev-parse HEAD
    git merge --no-edit develop
    if ($LASTEXITCODE) {
        git merge --abort
        throw "Update hit a merge conflict and was rolled back. Upstream changed files the Windows layer also touches. Resolve it manually."
    }
    $after = git rev-parse HEAD

    if ($before -eq $after) {
        Write-Host "Already up to date. Nothing to build."
        return
    }

    Write-Host "Pulled in new Seerr changes. Rebuilding..."
    git push origin windows 2>$null
    & (Join-Path $WindowsDir 'build.ps1')

    # Swap the running service over to the new build.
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
