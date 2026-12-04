# Local Windows builder (no cloud)

Build the Moonfin Windows installer **on your own Win11 PC** and publish it to `terfin/windows/`.
Nothing runs on GitHub's cloud runners — this is a manual, in‑house build.

## One‑time setup on the Win11 PC
Install these (the build needs all of them):

1. **Git for Windows** — https://git-scm.com/download/win
2. **Flutter 3.47.9 (stable)** — must match the project (`pubspec` requires ≥ 3.47.0). Add `flutter\bin` to PATH.
3. **Visual Studio 2022** (Community is fine) with the **"Desktop development with C++"** workload ← required (MSVC + Windows SDK + CMake). VS Code alone is NOT enough.
4. **Inno Setup 6** — https://jrsoftware.org/isdl.php (produces `Moonfin_Windows_v*.exe`).
5. (vcpkg is bootstrapped automatically by `build-windows.ps1` — no manual step.)

Verify: `flutter doctor -v` → the "Visual Studio – develop Windows apps" line must be a check.

Clone the source + this repo **side by side** (the script assumes this layout):
```powershell
mkdir C:\moonfin ; cd C:\moonfin
git clone https://github.com/junkratroadhog/Moonfin-Core.git core-client
git clone https://github.com/junkratroadhog/terfin.git terfin
```
Result:
```
C:\moonfin\core-client   <- the app source you develop
C:\moonfin\terfin        <- this repo (holds builds + this script)
```

## How to trigger a build (manual)
```powershell
cd C:\moonfin\terfin\scripts
.\build-windows-local.ps1 -Notes "What changed in this build"
```
`-Notes` is **required** — every build records proper release notes per version.
It will: `git pull` core-client → build the installer locally → copy it into `terfin\windows\` →
update `updates.json` (the manifest apps check) + prepend your notes to `CHANGELOG.md` → commit + push `terfin`.
~5–10 min first time.

### Flags
- `-NoPush` — build + copy, don't push (try it out first).
- `-NoPull` — build the currently checked‑out code.
- `-Architecture arm64` — ARM64 build (needs an ARM64 Windows PC).
- `-CoreClient D:\path\to\Moonfin-Core` — if your checkout is elsewhere.

If the script is blocked: `powershell -ExecutionPolicy Bypass -File .\build-windows-local.ps1`

The installer lands at `terfin/windows/Moonfin_Windows_v<version>.exe` — your distributable.
