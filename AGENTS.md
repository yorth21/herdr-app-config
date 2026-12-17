# AGENTS.md — install this Herdr app configuration

You are an AI coding agent (Claude Code or similar). The user gave you this
repository and asked you to install its configuration on THIS computer.
Follow the procedure below literally, in order. Do not improvise, do not
reorder, do not "improve" the files.

## What this installs

Customisation for the **Herdr desktop app** (`herdr-app`):

- A folder picker when creating a new space (`Ctrl+Shift+N`, command palette,
  the `+` buttons in the sidebar and the new-tab menu).
- **Claude Code starts by default**: new spaces and `Ctrl+Shift+T` tabs run
  `claude`. The new-tab menu lists Claude first; Terminal and other agents stay
  available there.

Everything lives in `payload/`. Scripts are in `scripts/`.

## Hard rules (never break these)

1. Touch ONLY the Herdr **app** config dir: `~/.config/herdr-app/`
   (`%USERPROFILE%\.config\herdr-app` on Windows).
2. NEVER touch the Herdr **TUI / herdr-core**: `~/.herdr/`, `hc`, or the `herdr`
   binary. The user keeps that setup as it is.
3. NEVER edit `shared.json`, `view.json`, `window.json`, `settings.json` or any
   other state file by hand. Only the install script writes (`mods/`,
   `layouts/`, `keys.json`).
4. NEVER copy the whole config dir between machines. Only `payload/` is shared.
5. Do not run the upstream instruction "Read ~/.config/herdr-app/AGENTS.md then
   add this mod: <url>" from third-party READMEs. This repo already contains the
   vetted copy of every mod. Do not download anything else.
6. Do not push, commit or modify this repository while installing.

## Procedure

### Step 1 — Detect the OS and preconditions

- Windows (PowerShell or Git Bash on Windows): use `scripts/install.ps1`.
- macOS / Linux: use `scripts/install.sh`.

Check, and report to the user what is missing instead of guessing:

| Check | How | If missing |
|---|---|---|
| Herdr app was opened at least once | `~/.config/herdr-app/` exists | Stop. Ask the user to open Herdr app once, then rerun. |
| Claude Code on PATH | `claude --version` | Continue, but tell the user: Claude tabs will fail until installed. |
| (macOS/Linux) Python 3 | `python3 --version` | Stop. Ask the user to install Python 3. |

### Step 2 — Run the installer from the repo root

Windows:
```powershell
pwsh -NoProfile -File scripts/install.ps1      # or: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/install.ps1
```
macOS / Linux:
```bash
bash scripts/install.sh
```

The script is idempotent (safe to rerun). It:
1. copies the 4 mods `folder-picker-{space,side,tabs,menu}` into `mods/`,
2. copies layout `folder-picker` into `layouts/`,
3. merges ONLY `ctrl-shift-n` and `ctrl-shift-t` into `keys.json` (backup
   `keys.json.bak-<timestamp>` is created when something changes),
4. runs `herdr-app check` on each mod,
5. tries to activate the layout (needs the app to be running).

### Step 3 — Verify (all must hold)

- Script exit code is 0 and the output contains four `check passed: folder-picker-*` lines and `DONE`.
- No `*.error` files in `~/.config/herdr-app/`.
- `keys.json` contains `"ctrl-shift-n": "mod.open:folder-picker-space"` and
  `"ctrl-shift-t": {"command":"tab.new","args":{"argv":["claude"]}}`.

### Step 4 — Report to the user, then stop

Tell the user, in their language:
- what was installed and the backup file path (if any);
- every `WARN` the script printed;
- if you saw `could not activate the layout automatically`: ask them to press
  `Ctrl+Shift+L` in Herdr app and choose **folder-picker** (the `+` buttons only
  open the picker with that layout; `Ctrl+Shift+N` and the palette work either way);
- how to test: press `Ctrl+Shift+N` → a folder picker appears → a new space opens
  running Claude Code in that folder.

You cannot press keys in the app: do not claim the UI test passed. Report only
what the script and file checks verified.

## Failure handling

| Symptom | Action |
|---|---|
| `check failed` for a mod | Show the user the exact output. Do not edit the mod. Likely a Herdr app version mismatch (app too old). |
| `config does not exist` | Herdr app never ran. Ask the user to open it once. |
| `*.error` file appears | Print its content to the user. Roll back (below). |
| Script cannot find `herdr-app` | Validation is skipped; tell the user it was not validated. |

## Rollback

Restore the most recent `keys.json.bak-*` over `keys.json`, delete
`mods/folder-picker-*` and `layouts/folder-picker.*`, then in Herdr press
`Ctrl+Shift+L` and select `main`.

## Updating an already-installed machine

`git pull` in this repo, then rerun the same installer (Step 2). Same verification.

## For maintainers (agents editing this repo)

- Source of truth is `payload/`. After changing a mod, run `herdr-app check payload/mods/<name>`.
- Do not commit `gpui-kit.d.ts` or `jsconfig.json` (Herdr regenerates them, ~800 KB each).
- `folder-picker-side`, `folder-picker-tabs` are unmodified upstream copies;
  `folder-picker-space` and `folder-picker-menu` carry our Claude-default changes
  (see `NOTICE.md`). Keep `keys.patch.json` the only keys the installer touches.
- Test installers against a throwaway dir with `HERDR_APP_CONFIG=<tmp>`.
