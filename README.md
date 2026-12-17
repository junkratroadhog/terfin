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

## The update manifest — `updates.json`
`updates.json` is what the **in-app updater checks**. One entry per platform:

```json
"windows": { "version": "3.1.0", "file": "windows/Moonfin_Windows_v3.1.0.exe",
             "sha256": "<hex>", "date": "2026-12-17", "notes": "what changed" }
```

- `file` is a path **relative to the terfin root** (includes the platform folder) — the app downloads
  `http://<host>:8101/<file>`.
- `sha256` is the lowercase hex digest of the artifact; **the app verifies it before installing** (terfin
  is no-auth LAN HTTP, so this is the integrity gate). Leave it `null` only if unavailable — the app will
  then install unverified and log a warning.
- Entries stay `null` until a build is published; a `null` version means "nothing to offer" to the app.

## How builds get here (publishers also populate `updates.json` + sha256)
- **Windows:** run `scripts/build-windows-local.ps1` on your Win11 PC — builds locally (no cloud), copies
  the installer into `windows/`, and fills `platforms.windows` (version/file/**sha256**/date/notes).
- **Android / iOS / webOS / web:** on the machine that produced the artifact, run
  `scripts/publish-build.sh <platform> <artifact> <version> "<notes>"` — it copies the file into the
  platform folder, computes the sha256, updates `updates.json` + `CHANGELOG.md`, and commits + pushes
  (`--no-push` to stage only).

Develop in the source repos (`core-client` = main app, `tv-client` = TV); **this repo only holds outputs**.
