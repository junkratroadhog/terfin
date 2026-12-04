#requires -Version 5.1
<#
.SYNOPSIS
  LOCAL Windows builder for Moonfin-Core. Builds the installer on THIS Win11 PC
  (no cloud, no GitHub runner) and publishes it into terfin/windows/.

.DESCRIPTION
  Thin wrapper around core-client/build-windows.ps1 (the SAME script the project's CI calls:
  Flutter + vcpkg + Inno Setup 6 -> Moonfin_Windows_v*.exe). It then copies the installer into
  this repo's (terfin) windows/ folder and commits + pushes it.

  Manual trigger = just run this script. Nothing executes in the cloud.

.PARAMETER CoreClient
  Path to the Moonfin-Core checkout. Default: sibling folder '<parent>\core-client' of this repo.
.PARAMETER Architecture
  x64 (default) or arm64 — passed straight to build-windows.ps1.
.PARAMETER NoPull
  Skip 'git pull' in core-client (build whatever is currently checked out).
.PARAMETER NoPush
  Build + copy into windows/, but don't commit/push (keep it local only).

.EXAMPLE
  .\build-windows-local.ps1
.EXAMPLE
  .\build-windows-local.ps1 -CoreClient D:\dev\Moonfin-Core -NoPush
#>
param(
  [string]$CoreClient,
  [ValidateSet('x64','arm64')][string]$Architecture = 'x64',
  [switch]$NoPull,
  [switch]$NoPush
)
$ErrorActionPreference = 'Stop'

# This script lives in <terfin>\scripts\ ; the terfin repo is its parent.
$BuildsRepo = Split-Path -Parent $PSScriptRoot
if (-not $CoreClient) { $CoreClient = Join-Path (Split-Path -Parent $BuildsRepo) 'core-client' }
if (-not (Test-Path $CoreClient)) { throw "core-client not found at '$CoreClient'. Clone Moonfin-Core there, or pass -CoreClient <path>." }
$CoreClient = (Resolve-Path $CoreClient).Path

Write-Host "== Moonfin LOCAL Windows build (no cloud) ==" -ForegroundColor Cyan
Write-Host "   core-client : $CoreClient"
Write-Host "   terfin repo : $BuildsRepo"
Write-Host "   architecture: $Architecture`n"

if (-not (Test-Path (Join-Path $CoreClient 'build-windows.ps1'))) {
  throw "build-windows.ps1 not found in $CoreClient (is it the Moonfin-Core repo?)."
}

# 1) refresh source
if (-not $NoPull) {
  Write-Host "[1/4] git pull core-client..." -ForegroundColor Yellow
  git -C $CoreClient pull --ff-only
}

# 2) build the installer — reuses the exact script the project's CI runs
Write-Host "[2/4] building installer (Flutter + vcpkg + Inno Setup)..." -ForegroundColor Yellow
Push-Location $CoreClient
try { & (Join-Path $CoreClient 'build-windows.ps1') -Architecture $Architecture }
finally { Pop-Location }

# 3) locate + copy the newest installer into terfin\windows\
$exe = Get-ChildItem -Path $CoreClient -Filter 'Moonfin_Windows_v*.exe' -File |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $exe) { throw "Build produced no Moonfin_Windows_v*.exe in $CoreClient." }
$dest = Join-Path $BuildsRepo 'windows'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Copy-Item $exe.FullName $dest -Force
Write-Host "[3/4] copied $($exe.Name) -> $dest" -ForegroundColor Green

# 4) publish to terfin (unless -NoPush)
if ($NoPush) { Write-Host "[4/4] -NoPush: left $($exe.Name) in $dest (not committed)." -ForegroundColor Yellow; return }
Write-Host "[4/4] committing + pushing terfin..." -ForegroundColor Yellow
git -C $BuildsRepo add "windows/$($exe.Name)"
git -C $BuildsRepo commit -m "windows: $($exe.Name) (local build $(Get-Date -Format yyyy-MM-dd-HHmm))"
git -C $BuildsRepo push
Write-Host "`nDone. $($exe.Name) is in terfin/windows/ and pushed." -ForegroundColor Cyan
