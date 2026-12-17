# Herdr app config

Personal customisation for the Herdr **desktop app** (not the TUI):
folder picker for new spaces, and Claude Code as the default agent.

## Install on a new computer (the easy way)

Open Claude Code on that computer and say:

> Install the configuration from https://github.com/yorth21/herdr-app-config following its AGENTS.md

The agent will clone the repo and follow [`AGENTS.md`](AGENTS.md).

## Install by hand

```bash
git clone https://github.com/yorth21/herdr-app-config.git && cd herdr-app-config
bash scripts/install.sh            # macOS / Linux
pwsh -File scripts/install.ps1     # Windows
```

Then press `Ctrl+Shift+L` in Herdr app and choose **folder-picker** if the script
says it could not activate it.

## What changes

- `Ctrl+Shift+N` / palette / `+` buttons: pick a folder, then open a space running `claude`.
- `Ctrl+Shift+T`: new tab running `claude`. The tab `+` menu lists Claude first.
- Only `mods/folder-picker-*`, `layouts/folder-picker.*` and two keys in `keys.json` are written.
  The Herdr TUI (`~/.herdr`) is never touched.

Requirements: Herdr app opened once, Claude Code on PATH, Python 3 on macOS/Linux.
Credits: based on [frostbun/herdr-folder-picker](https://github.com/frostbun/herdr-folder-picker) (MIT), see [`NOTICE.md`](NOTICE.md).
