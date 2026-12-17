#requires -Version 5.1
<#
.SYNOPSIS
  LOCAL Windows builder for Moonfin-Core. Builds the installer on THIS Win11 PC (no cloud),
  publishes it to terfin/windows/, and records the version + release notes in updates.json + CHANGELOG.md.

.DESCRIPTION
  Wraps core-client/build-windows.ps1 (Flutter + vcpkg + Inno Setup 6 -> Moonfin_Windows_v*.exe), copies
  the installer into terfin/windows/, then updates:
    - updates.json  (the manifest apps check: platforms.windows = version/file/date/notes)
    - CHANGELOG.md  (prepends a per-version entry with your notes)
  ...and commits + pushes terfin. Manual trigger = just run it. Nothing runs in the cloud.

.PARAMETER Notes
  REQUIRED. Release notes for this build (what changed). Recorded per version — no silent builds.
.PARAMETER CoreClient
  Path to the Moonfin-Core checkout. Default: sibling '<parent>\core-client' of this repo.
.PARAMETER Architecture
  x64 (default) or arm64.
.PARAMETER NoPull   Skip 'git pull' in core-client.
.PARAMETER NoPush   Build + copy + update manifest locally, but don't commit/push.

.EXAMPLE
  .\build-windows-local.ps1 -Notes "Tokenized admin status colours; picker filter fixes."
#>
param(
  [Parameter(Mandatory=$true)][string]$Notes,
  [string]$CoreClient,
  [ValidateSet('x64','arm64')][string]$Architecture = 'x64',
  [switch]$NoPull,
  [switch]$NoPush
)
$ErrorActionPreference = 'Stop'

$Terfin = Split-Path -Parent $PSScriptRoot
if (-not $CoreClient) { $CoreClient = Join-Path (Split-Path -Parent $Terfin) 'core-client' }
if (-not (Test-Path $CoreClient)) { throw "core-client not found at '$CoreClient'. Clone Moonfin-Core there, or pass -CoreClient <path>." }
$CoreClient = (Resolve-Path $CoreClient).Path
if (-not (Test-Path (Join-Path $CoreClient 'build-windows.ps1'))) { throw "build-windows.ps1 not found in $CoreClient." }

# LOGGED + UNATTENDED: transcript the whole run to scripts/logs so you can read it afterward instead of
# watching the build. One log per run.
$LogDir = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$LogFile = Join-Path $LogDir ("windows-build-{0}.log" -f (Get-Date -Format 'yyyyMMddTHHmmssZ'))
try { Start-Transcript -Path $LogFile -Force | Out-Null } catch {}

Write-Host "== Moonfin LOCAL Windows build (no cloud) ==" -ForegroundColor Cyan
Write-Host "   core-client : $CoreClient`n   terfin      : $Terfin`n   arch        : $Architecture`n   log         : $LogFile`n"

# 1) refresh source
if (-not $NoPull) { Write-Host "[1/5] git pull core-client..." -ForegroundColor Yellow; git -C $CoreClient pull --ff-only }

# 2) build the installer (same script the project CI uses)
Write-Host "[2/5] building installer (Flutter + vcpkg + Inno Setup)..." -ForegroundColor Yellow
Push-Location $CoreClient
try { & (Join-Path $CoreClient 'build-windows.ps1') -Architecture $Architecture } finally { Pop-Location }

# 3) copy newest installer into terfin\windows\
$exe = Get-ChildItem -Path $CoreClient -Filter 'Moonfin_Windows_v*.exe' -File |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $exe) { throw "Build produced no Moonfin_Windows_v*.exe in $CoreClient." }
$dest = Join-Path $Terfin 'windows'; New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item $exe.FullName $dest -Force
$version = if ($exe.Name -match 'Moonfin_Windows_v(.+)\.exe$') { $Matches[1] } else { '0.0.0' }
Write-Host "[3/5] copied $($exe.Name) (v$version) -> $dest" -ForegroundColor Green

# 4) update the update-check manifest + changelog (proper notes per version)
$today = Get-Date -Format 'yyyy-MM-dd'
# Integrity hash the app verifies before installing (terfin is no-auth LAN HTTP).
$sha256 = (Get-FileHash -Path (Join-Path $dest $exe.Name) -Algorithm SHA256).Hash.ToLower()
$manifestPath = Join-Path $Terfin 'updates.json'
$m = Get-Content $manifestPath -Raw | ConvertFrom-Json
$m.updatedAt = $today
$m.platforms.windows.version = $version
$m.platforms.windows.file    = "windows/$($exe.Name)"
$m.platforms.windows.sha256  = $sha256
$m.platforms.windows.date    = $today
$m.platforms.windows.notes   = $Notes
($m | ConvertTo-Json -Depth 10) | Set-Content $manifestPath -Encoding UTF8

$changelogPath = Join-Path $Terfin 'CHANGELOG.md'
$marker = '<!-- NEW ENTRIES ARE PREPENDED BELOW THIS LINE -->'
$header = "## windows v$version"
$cl = Get-Content $changelogPath -Raw
# Idempotent: only prepend if this version's entry isn't already present (re-runs don't duplicate).
if ($cl -match [regex]::Escape($marker) -and $cl -notmatch [regex]::Escape("$header ")) {
  $entry = "`n$header — $today`n`n$Notes`n"
  $cl = $cl -replace [regex]::Escape($marker), "$marker`n$entry"
  Set-Content $changelogPath $cl -Encoding UTF8
}
Write-Host "[4/5] updated updates.json + CHANGELOG.md (windows v$version)" -ForegroundColor Green

# 5) publish
if ($NoPush) {
  Write-Host "[5/5] -NoPush: manifest + installer staged locally, not pushed." -ForegroundColor Yellow
  try { Stop-Transcript | Out-Null } catch {}
  return
}
Write-Host "[5/5] committing + pushing terfin..." -ForegroundColor Yellow
git -C $Terfin add "windows/$($exe.Name)" updates.json CHANGELOG.md
# Idempotent: only commit/push when something actually changed (re-running the same build is a no-op).
git -C $Terfin diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
  git -C $Terfin commit -m "windows v$version — $Notes"
  git -C $Terfin push
  Write-Host "`nDone. windows v$version published to terfin (installer + notes + manifest)." -ForegroundColor Cyan
} else {
  Write-Host "`nNothing changed — windows v$version already published (idempotent no-op)." -ForegroundColor Cyan
}
try { Stop-Transcript | Out-Null } catch {}
