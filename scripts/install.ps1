# Installs this repo's Herdr APP customisation (Windows, PowerShell 5.1+ / 7+).
# Idempotent: safe to run again. Touches ONLY the Herdr app config dir.
# Never touches the Herdr TUI / herdr-core (~\.herdr).
$ErrorActionPreference = 'Stop'

$Root   = Split-Path -Parent $PSScriptRoot
$Cfg    = if ($env:HERDR_APP_CONFIG) { $env:HERDR_APP_CONFIG } else { Join-Path $HOME '.config\herdr-app' }
$Mods   = 'folder-picker-space','folder-picker-side','folder-picker-tabs','folder-picker-menu'
$Layout = 'folder-picker'

function Say($m)  { Write-Host "[install] $m" }
function Warn($m) { Write-Host "[install] WARN: $m" -ForegroundColor Yellow }
function Fail($m) { Write-Host "[install] ERROR: $m" -ForegroundColor Red; exit 1 }

# 1. Preconditions ----------------------------------------------------------
if (-not (Test-Path $Cfg)) { Fail "$Cfg does not exist. Open the Herdr app once so it creates its config, then rerun." }
if (-not (Test-Path (Join-Path $Cfg 'AGENTS.md'))) { Warn "$Cfg\AGENTS.md missing: is this really the Herdr app config?" }

$HerdrApp = $null
$cmd = Get-Command herdr-app -ErrorAction SilentlyContinue
if ($cmd) { $HerdrApp = $cmd.Source }
else {
  $p = Join-Path $env:LOCALAPPDATA 'Programs\herdr-app\herdr-app.exe'
  if (Test-Path $p) { $HerdrApp = $p }
}
if (-not $HerdrApp) { Warn 'herdr-app CLI not found: mod validation will be skipped.' }
if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { Warn "'claude' not on PATH: new spaces/tabs will fail to start Claude Code until it is installed." }

# 2. Copy mods and layout (only the names this repo owns) -------------------
New-Item -ItemType Directory -Force -Path (Join-Path $Cfg 'mods'), (Join-Path $Cfg 'layouts') | Out-Null
foreach ($m in $Mods) {
  $dst = Join-Path $Cfg "mods\$m"
  if (Test-Path $dst) { Remove-Item -Recurse -Force $dst }
  Copy-Item -Recurse (Join-Path $Root "payload\mods\$m") $dst
  Say "mod installed: $m"
}
Copy-Item -Force (Join-Path $Root "payload\layouts\$Layout.json"), (Join-Path $Root "payload\layouts\$Layout.svg") (Join-Path $Cfg 'layouts')
Say "layout installed: $Layout"

# 3. Merge keys.json (only the keys in payload\keys.patch.json) -------------
$keysPath = Join-Path $Cfg 'keys.json'
$patch = Get-Content -Raw -Encoding UTF8 (Join-Path $Root 'payload\keys.patch.json') | ConvertFrom-Json
$keys  = if (Test-Path $keysPath) { Get-Content -Raw -Encoding UTF8 $keysPath | ConvertFrom-Json } else { [pscustomobject]@{} }
$changed = $false
foreach ($section in $patch.PSObject.Properties) {
  if (-not $keys.PSObject.Properties[$section.Name]) { $keys | Add-Member -NotePropertyName $section.Name -NotePropertyValue ([pscustomobject]@{}) }
  $cur = $keys.($section.Name)
  foreach ($bind in $section.Value.PSObject.Properties) {
    $existing = $cur.PSObject.Properties[$bind.Name]
    $same = $existing -and (($existing.Value | ConvertTo-Json -Compress -Depth 20) -eq ($bind.Value | ConvertTo-Json -Compress -Depth 20))
    if (-not $same) {
      $cur | Add-Member -Force -NotePropertyName $bind.Name -NotePropertyValue $bind.Value
      $changed = $true
    }
  }
}
if ($changed) {
  if (Test-Path $keysPath) {
    $bak = "$keysPath.bak-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item $keysPath $bak
    Say "keys.json backup: $bak"
  }
  $json = ConvertTo-Json -InputObject $keys -Depth 20
  [System.IO.File]::WriteAllText($keysPath, $json + "`n", (New-Object System.Text.UTF8Encoding($false)))
  Say 'keys.json updated'
} else { Say 'keys.json already up to date' }

# 4. Validate ---------------------------------------------------------------
if ($HerdrApp) {
  foreach ($m in $Mods) {
    $out = (& $HerdrApp check (Join-Path $Cfg "mods\$m") 2>&1 | Out-String)
    if ($out -notmatch 'check passed') { Fail "herdr-app check failed for ${m}: $out" }
    Say "check passed: $m"
  }
}
$errs = Get-ChildItem -Path $Cfg -Filter '*.error' -ErrorAction SilentlyContinue
if ($errs) { Fail "Herdr reported config errors: $($errs.Name -join ', ')" }

# 5. Activate layout (best effort: needs the app running) -------------------
$ok = $false
if ($HerdrApp) {
  & $HerdrApp do layout.switch --name $Layout *> $null
  $ok = ($LASTEXITCODE -eq 0)
}
if ($ok) { Say "layout '$Layout' activated" }
else { Warn "could not activate the layout automatically. Tell the user to press Ctrl+Shift+L and choose '$Layout'." }

Say 'DONE. Expected: Ctrl+Shift+N opens a folder picker then Claude Code; Ctrl+Shift+T opens a Claude tab.'
