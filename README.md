# terfin — Moonfin build distribution

Single place to **download finished Moonfin builds for every platform**. Each platform's build pipeline
drops its artifact into the matching folder here; you download from here only.

| Platform | Folder | Artifact | Produced by |
|----------|--------|----------|-------------|
| Windows (desktop) | `windows/` | `Moonfin_Windows_v*.exe` (Inno Setup installer) | **local builder** on a Win11 PC — see `scripts/WINDOWS-LOCAL-BUILD.md` |
| LG webOS (TV) | `lgtv-webos/` | `Moonfin_webOS_v*.ipk` | `tv-client` webOS build |
| Android | `android/` | `*.apk` | `core-client` Android build (toolchained machine / CI) |
| iOS | `ios/` | `*.ipa` | `core-client` iOS build (macOS) |
| Web | `web/` | web bundle (or link) | `core-client` / `tv-client` web build |

`VERSIONS.json` tracks the current published version per platform.

## How builds get here
- **Windows:** run `scripts/build-windows-local.ps1` on your Win11 PC — it builds locally (no cloud) and
  pushes the installer into `windows/`.
- **Other platforms:** their build output is copied/pushed into the matching folder (webOS from the TV
  build, Android/iOS from a toolchained machine or CI).

Develop in the source repos (`core-client` = main app, `tv-client` = TV); **this repo only holds outputs**.
