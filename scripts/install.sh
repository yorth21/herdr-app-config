#!/usr/bin/env bash
# Installs this repo's Herdr APP customisation (macOS / Linux / Git Bash).
# Idempotent: safe to run again. Touches ONLY the Herdr app config dir.
# Never touches the Herdr TUI / herdr-core (~/.herdr).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CFG="${HERDR_APP_CONFIG:-$HOME/.config/herdr-app}"
MODS=(folder-picker-space folder-picker-side folder-picker-tabs folder-picker-menu)
LAYOUT=folder-picker

say()  { printf '[install] %s\n' "$*"; }
warn() { printf '[install] WARN: %s\n' "$*" >&2; }
fail() { printf '[install] ERROR: %s\n' "$*" >&2; exit 1; }

# 1. Preconditions ----------------------------------------------------------
[ -d "$CFG" ] || fail "$CFG does not exist. Open the Herdr app once so it creates its config, then rerun."
[ -f "$CFG/AGENTS.md" ] || warn "$CFG/AGENTS.md missing: is this really the Herdr app config?"

PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1 && "$c" -c 'import sys' >/dev/null 2>&1; then PY="$c"; break; fi
done
[ -n "$PY" ] || fail "python3 is required to merge keys.json. Install Python 3 and rerun."

HERDR_APP=""
if command -v herdr-app >/dev/null 2>&1; then HERDR_APP="herdr-app"
else
  for p in "${LOCALAPPDATA:-}/Programs/herdr-app/herdr-app.exe" "/Applications/Herdr.app/Contents/MacOS/herdr-app" "$HOME/.local/bin/herdr-app"; do
    [ -n "$p" ] && [ -x "$p" ] && { HERDR_APP="$p"; break; }
  done
fi
[ -n "$HERDR_APP" ] || warn "herdr-app CLI not found: mod validation will be skipped."
command -v claude >/dev/null 2>&1 || warn "'claude' not on PATH: new spaces/tabs will fail to start Claude Code until it is installed."

# 2. Copy mods and layout (only the names this repo owns) -------------------
mkdir -p "$CFG/mods" "$CFG/layouts"
for m in "${MODS[@]}"; do
  rm -rf "$CFG/mods/$m"
  cp -R "$ROOT/payload/mods/$m" "$CFG/mods/$m"
  say "mod installed: $m"
done
cp "$ROOT/payload/layouts/$LAYOUT.json" "$ROOT/payload/layouts/$LAYOUT.svg" "$CFG/layouts/"
say "layout installed: $LAYOUT"

# 3. Merge keys.json (only the keys in payload/keys.patch.json) -------------
"$PY" - "$CFG/keys.json" "$ROOT/payload/keys.patch.json" <<'PYEOF'
import json, os, shutil, sys, time
keys_path, patch_path = sys.argv[1], sys.argv[2]
patch = json.load(open(patch_path, encoding="utf-8"))
keys = json.load(open(keys_path, encoding="utf-8")) if os.path.exists(keys_path) else {}
changed = False
for section, binds in patch.items():
    cur = keys.setdefault(section, {})
    for k, v in binds.items():
        if cur.get(k) != v:
            cur[k] = v
            changed = True
if changed:
    if os.path.exists(keys_path):
        bak = f"{keys_path}.bak-{time.strftime('%Y%m%d-%H%M%S')}"
        shutil.copy2(keys_path, bak)
        print(f"[install] keys.json backup: {bak}")
    with open(keys_path, "w", encoding="utf-8") as f:
        json.dump(keys, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print("[install] keys.json updated")
else:
    print("[install] keys.json already up to date")
PYEOF

# 4. Validate ---------------------------------------------------------------
if [ -n "$HERDR_APP" ]; then
  for m in "${MODS[@]}"; do
    out="$("$HERDR_APP" check "$CFG/mods/$m" 2>&1 | grep -v WARN || true)"
    printf '%s\n' "$out" | grep -q "check passed" || fail "herdr-app check failed for $m: $out"
    say "check passed: $m"
  done
fi
if ls "$CFG"/*.error >/dev/null 2>&1; then
  fail "Herdr reported config errors: $(ls "$CFG"/*.error | tr '\n' ' ')"
fi

# 5. Activate layout (best effort: needs the app running) -------------------
if [ -n "$HERDR_APP" ] && "$HERDR_APP" do layout.switch --name "$LAYOUT" >/dev/null 2>&1; then
  say "layout '$LAYOUT' activated"
else
  warn "could not activate the layout automatically. Tell the user to press Ctrl+Shift+L and choose '$LAYOUT'."
fi

say "DONE. Expected: Ctrl+Shift+N opens a folder picker then Claude Code; Ctrl+Shift+T opens a Claude tab."
