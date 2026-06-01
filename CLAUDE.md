# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

This is a fork of [seerr-team/seerr](https://github.com/seerr-team/seerr) (the
Overseerr successor: a request and discovery manager for Plex/Jellyfin/Emby plus
Sonarr/Radarr). Upstream ships as a Docker container. The only thing this fork
adds is a way to run it natively on Windows with no Docker, as a background
service reached in the browser at http://localhost:5055.

All of the Windows work lives in `windows/`. Treat upstream code (`server/`,
`src/`, etc.) as unchanged: keep Windows support additive so the fork stays easy
to rebase on new upstream releases. If a Windows fix really needs an upstream
change, call it out rather than quietly editing app code.

## Node version: use 22, not whatever is on PATH

Seerr pins `engines.node: ^22.19.0`. Newer Node (24+) is rejected by pnpm and the
native modules (`bcrypt`, `sqlite3`, `sharp`) have no prebuilt binaries for it,
so they would need a C++ toolchain to compile. The fork sidesteps this with a
private portable Node 22 in `windows/node-v22/` (downloaded by `Get-Node.ps1`,
not committed). Every Windows script uses that node.exe explicitly. Do not bump
the Node version to match the host.

pnpm is pinned too (`pnpm@10.24.0`) and `preinstall` enforces pnpm-only. Drive it
through Corepack, which ships with Node: `corepack pnpm <cmd>`. pnpm 10 also
blocks dependency build scripts unless listed in `pnpm.onlyBuiltDependencies`
(already set for the native modules).

## Running it on Windows

From an elevated PowerShell, in the repo root:

```powershell
.\windows\setup.ps1        # fetch Node, install, build, register service, open browser
```

Other scripts (see `windows/README.md` for the full table):

```powershell
.\windows\build.ps1                  # fetch Node if missing, install deps, build (re-run after a pull)
.\windows\Update.ps1                 # pull latest Seerr, merge, rebuild, restart service (elevated)
.\windows\run.ps1                    # foreground run, no service, for testing (Ctrl+C to stop)
.\windows\Install-SeerrService.ps1   # register + start the NSSM service (elevated)
.\windows\Uninstall-SeerrService.ps1 # stop + remove the service, leaves data alone (elevated)
```

Manage the service with normal Windows commands: `Get-Service Seerr`,
`Restart-Service Seerr`, `Stop-Service Seerr`. After changing app code by hand,
rebuild then restart: `.\windows\build.ps1; Restart-Service Seerr`. To pull
upstream Seerr updates, use `.\windows\Update.ps1` (see Git below).

`windows/_env.ps1` is the single source of truth for paths (bundled node, data
dir, service name, port). The other scripts dot-source it. Override the port with
`$env:SEERR_PORT` before running the install script.

## Standard dev commands (upstream)

These come from `package.json`. On Windows the bare `start` script will not work
(it uses Unix `NODE_ENV=... node` syntax); use the `windows/` scripts instead,
which set env vars first. For everything else, run via `corepack pnpm`:

```bash
pnpm dev               # dev server with hot reload (nodemon + ts-node)
pnpm build             # production build: next build, then server tsc -> dist/
pnpm lint              # eslint over server/ and src/
pnpm typecheck         # tsc --noEmit for both server and client
pnpm test              # server unit tests (node server/test/index.mts)
pnpm migration:generate / migration:run   # TypeORM migrations
```

## Architecture

Two halves served by one Node process:

- Client: a Next.js app in `src/` (`pages/`, `components/`, React `context/` and
  `hooks/`, i18n via FormatJS). Built to `.next/`.
- Server: an Express app in `server/`, entry `server/index.ts`, compiled to
  `dist/index.js` (what production runs). It serves both the API and the built
  Next app, listening on `PORT` or 5055.

Server building blocks:

- `entity/` + `migration/` + `datasource.ts`: TypeORM over SQLite (default) or
  PostgreSQL. Migrations are split by engine (`migration/sqlite`, `migration/pg`)
  and run on boot from `server/index.ts`. Dev uses `synchronize: true`;
  production runs compiled migrations instead.
- `api/`: clients for the external services (Plex, Jellyfin, Emby, Sonarr,
  Radarr, TMDB, notification agents).
- `lib/settings/`: app configuration, persisted to `settings.json` (not the DB),
  with its own settings-migrator that runs at startup.
- `job/`: scheduled jobs (library sync, etc.), skipped until a media server is
  configured.
- `routes/`: API route handlers under `/api/v1`.

## Data and config directory

Everything Seerr writes is rooted at the `CONFIG_DIRECTORY` env var: the SQLite
DB (`db/db.sqlite3`), `settings.json`, logs, and the image cache. If unset it
defaults to a relative `config/`. The Windows scripts point it at an absolute
`<repo>/config` (forward slashes, so the appended `/db/db.sqlite3` stays clean)
so the service finds its data regardless of working directory.

This means `config/` holds all live state and secrets. It is gitignored
(`settings.json`, `*.sqlite3*`, logs, cache). Back up that folder to preserve a
setup; removing the service does not touch it.

## Windows-specific gotchas

- `.gitattributes` has `* text eol=lf`, which would corrupt committed binaries.
  Any new binary extension must be added to its binary list. `*.exe` is already
  there to protect `windows/nssm.exe`.
- `nssm.exe` is committed (small) on purpose: nssm.cc returns intermittent 503s,
  so relying on a download at install time is fragile. The bundled Node, by
  contrast, is too large to commit and is fetched on build.
- The service runs as `LocalSystem` with delayed auto-start. To run it as a
  specific user, change the log-on account in `services.msc`.
- This repo commonly lives in a ProtonDrive-synced folder. It works (the drive is
  local), but the live SQLite DB and `node_modules/` generate sync churn. Exclude
  `config/` and `node_modules/` from sync, or move the repo to a non-synced disk,
  if that matters.

## Git: branch model and updates

This is a real GitHub fork of `seerr-team/seerr`, with two branches:

- `windows` (the default branch, and what this machine runs): upstream code plus
  the additive `windows/` layer. All Windows work goes here.
- `develop`: a clean mirror of upstream, kept so it always fast-forwards. Do not
  commit the Windows layer onto it.

Remotes: `origin` is your fork, `upstream` is `seerr-team/seerr`.

To pull new Seerr releases, run `.\windows\Update.ps1` (elevated). It updates the
`develop` mirror from upstream in place (never checks it out, so the Windows layer
is never removed from disk), merges `develop` into `windows`, rebuilds, and
restarts the service. It only rebuilds when something changed, and if a merge ever
conflicts it runs `git merge --abort` and stops rather than leaving a half-applied
state. Conflicts should be rare since the layer only adds files.

The manual equivalent: `git fetch upstream develop:develop`, then on `windows`
`git merge develop`, then `.\windows\build.ps1; Restart-Service Seerr`.
