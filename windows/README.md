# Seerr on Windows (no Docker)

Run Seerr natively on Windows as a background service, accessed from your
browser at http://localhost:5055. Nothing in the upstream Seerr code is
changed - this is a self-contained layer in the `windows\` folder.

## What's in here

A portable copy of Node 22 (the version Seerr requires) is downloaded into
`windows\node-v22\` on first build, so this does not touch the Node you
have installed system-wide, and Seerr always runs on a version it supports.
That folder is not committed to git - `build.ps1` fetches it automatically.

| Script | What it does |
|---|---|
| `setup.ps1` | One command: install + build + register service + open browser. Run elevated. |
| `build.ps1` | Fetch Node if needed, install dependencies, build. Re-run after pulling new Seerr code. |
| `Update.ps1` | Pull the latest Seerr, merge it in, rebuild, restart the service. Run elevated. |
| `Get-Node.ps1` | Download the portable Node 22 runtime. Called by `build.ps1`; rarely run directly. |
| `run.ps1` | Run in the foreground (no service). Good for testing. Ctrl+C stops it. |
| `Install-SeerrService.ps1` | Register + start the Windows service. Run elevated. |
| `Uninstall-SeerrService.ps1` | Stop + remove the service. Leaves your data alone. Run elevated. |
| `_env.ps1` | Shared paths/settings. Not run directly. |

## Quick start

1. Open PowerShell **as Administrator**.
2. `cd` into the Seerr folder.
3. Run:

   ```powershell
   .\windows\setup.ps1
   ```

That installs everything, registers the `Seerr` service (auto-starts on
boot), and opens http://localhost:5055. Finish setup in the browser.

### Prefer to try it before installing a service?

```powershell
.\windows\build.ps1   # once
.\windows\run.ps1     # runs in this window until you Ctrl+C
```

## Where your data lives

Everything Seerr writes - the SQLite database, `settings.json`, logs, and
the image cache - goes in `config\` next to the code. Back up that folder
to keep your setup. Removing the service does not delete it.

The service writes its own stdout/stderr to `config\logs\service.log`.

## Managing the service

```powershell
# status / stop / start (any of these work)
Get-Service Seerr
Stop-Service Seerr
Start-Service Seerr
```

Change the port by setting `SEERR_PORT` before running the install script,
e.g. `$env:SEERR_PORT = "5056"` then `.\windows\Install-SeerrService.ps1`.

## Notes

- The service runs as `LocalSystem` by default and starts at boot. To run
  it under your own account instead, open `services.msc`, find **Seerr**,
  and set the log-on account on its Properties > Log On tab.
- This folder sits inside a ProtonDrive-synced location. The live SQLite
  database in `config\db\` will be re-synced as it changes, which is
  wasteful and can occasionally conflict. If that bothers you, exclude
  `config\` (and `node_modules\`) from ProtonDrive sync, or move the whole
  Seerr folder to a non-synced disk.
- To update to the latest Seerr, run `.\windows\Update.ps1` (elevated). It
  pulls upstream, merges it in, rebuilds, and restarts the service, and
  rolls back safely if a merge ever conflicts.

## Updating the bundled Node

Delete `windows\node-v22\` and run `.\windows\Get-Node.ps1` (or just
`build.ps1`). To pin a specific version, set `$env:SEERR_NODE_VERSION`
(e.g. `"v22.22.3"`) before running it.
