#!/usr/bin/env bash
# build-android-local.sh — LOCAL Android builder for Moonfin-Core.
#
# Runs on a machine with the Android SDK + Flutter. Builds the release APK from the `android` branch
# (which carries the shared app from `main` + the Android-only install bits), names it with the pubspec
# version, and hands it to publish-build.sh (copy + sha256 + updates.json + CHANGELOG + commit/push).
#
# IDEMPOTENT: a clean rebuild of the same commit yields the same APK; publish-build.sh no-ops if nothing
# changed. LOGGED + UNATTENDED: full output tees to scripts/logs/android-build-<timestamp>.log, clear exit
# code, no prompts — run it and read the log; nothing to monitor.
#
# Usage:
#   scripts/build-android-local.sh "<release notes>" [--no-pull] [--no-push]
set -euo pipefail

NOTES="${1:-}"
NO_PULL=""; NO_PUSH=""
for a in "${@:2}"; do case "$a" in --no-pull) NO_PULL=1;; --no-push) NO_PUSH=1;; esac; done

TERFIN="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$TERFIN/scripts/logs"; mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/android-build-$(date -u +%Y%m%dT%H%M%SZ).log"
exec > >(tee -a "$LOG") 2>&1
echo "== build-android-local $(date -u +%FT%TZ) =="
trap 'rc=$?; echo "== exit $rc (log: $LOG) =="; exit $rc' EXIT

[ -n "$NOTES" ] || { echo "ERROR: release notes required (no silent builds)" >&2; exit 2; }
command -v flutter >/dev/null || { echo "ERROR: flutter not on PATH" >&2; exit 2; }

# core-client sibling of the terfin checkout; override with CORE_CLIENT=/path.
CORE_CLIENT="${CORE_CLIENT:-$(cd "$TERFIN/.." && pwd)/core-client}"
[ -f "$CORE_CLIENT/pubspec.yaml" ] || { echo "ERROR: core-client not found at $CORE_CLIENT (set CORE_CLIENT=)" >&2; exit 2; }

echo "[1/4] checkout android branch + pull"
git -C "$CORE_CLIENT" checkout android
[ -n "$NO_PULL" ] || git -C "$CORE_CLIENT" pull --ff-only

VERSION="$(grep -m1 '^version:' "$CORE_CLIENT/pubspec.yaml" | sed -E 's/^version:[[:space:]]*//; s/\+.*$//')"
[ -n "$VERSION" ] || { echo "ERROR: could not read version from pubspec.yaml" >&2; exit 2; }
echo "      version = $VERSION"

echo "[2/4] flutter build apk --release"
( cd "$CORE_CLIENT" && flutter build apk --release )
SRC_APK="$CORE_CLIENT/build/app/outputs/flutter-apk/app-release.apk"
[ -f "$SRC_APK" ] || { echo "ERROR: build produced no app-release.apk" >&2; exit 2; }

# Version-stamped name so terfin keeps one artifact per release.
OUT_APK="$(dirname "$SRC_APK")/Moonfin_Android_v${VERSION}.apk"
cp -f "$SRC_APK" "$OUT_APK"
echo "[3/4] built $OUT_APK"

echo "[4/4] publish to terfin"
PUB_ARGS=(android "$OUT_APK" "$VERSION" "$NOTES")
[ -n "$NO_PUSH" ] && PUB_ARGS+=(--no-push)
"$TERFIN/scripts/publish-build.sh" "${PUB_ARGS[@]}"
echo "Done. android v$VERSION built + published."
