#!/usr/bin/env bash
# publish-build.sh — publish a finished Moonfin build to terfin (any platform).
#
# Run on the machine (or CI job) that produced the artifact — windows / android / ios / webos / web.
# (build-windows-local.ps1 is the local-Win11 convenience wrapper; CI uses this directly.)
# Copies the file into the platform folder, records version + sha256 + notes in updates.json
# (the manifest the app checks), prepends a CHANGELOG entry, and commits + pushes terfin.
#
# IDEMPOTENT: re-running with the same inputs is a no-op (updates.json is rewritten in place, the CHANGELOG
# entry is added only if absent, and git is committed/pushed only when something actually changed).
# LOGGED + UNATTENDED: every run tees full output to scripts/logs/<platform>-<timestamp>.log and exits with
# a clear code — no interactive prompts, nothing to babysit. Check the log; don't watch it.
#
# Usage:
#   scripts/publish-build.sh <platform> <artifact-path> <version> <notes> [--no-push]
#     platform : android | ios | lgtv-webos | web
#     example  : scripts/publish-build.sh android /builds/moonfin-3.1.0.apk 3.1.0 "picker fixes"
set -euo pipefail

PLATFORM="${1:-}"; ARTIFACT="${2:-}"; VERSION="${3:-}"; NOTES="${4:-}"; PUSH="${5:-}"

TERFIN="$(cd "$(dirname "$0")/.." && pwd)"
LOG_DIR="$TERFIN/scripts/logs"; mkdir -p "$LOG_DIR"
LOG="$LOG_DIR/${PLATFORM:-unknown}-$(date -u +%Y%m%dT%H%M%SZ).log"
# Tee everything (stdout+stderr) to the log for unattended runs.
exec > >(tee -a "$LOG") 2>&1
echo "== publish-build $(date -u +%FT%TZ) =="
trap 'rc=$?; echo "== exit $rc (log: $LOG) =="; exit $rc' EXIT

case "$PLATFORM" in windows|android|ios|lgtv-webos|web) ;; *)
  echo "ERROR: platform must be one of: windows android ios lgtv-webos web" >&2; exit 2 ;; esac
[ -n "$ARTIFACT" ] && [ -f "$ARTIFACT" ] || { echo "ERROR: artifact not found: $ARTIFACT" >&2; exit 2; }
[ -n "$VERSION" ] || { echo "ERROR: version required" >&2; exit 2; }
[ -n "$NOTES" ]   || { echo "ERROR: notes required (no silent builds)" >&2; exit 2; }
command -v python3 >/dev/null || { echo "ERROR: python3 required for the manifest edit" >&2; exit 2; }

TODAY="$(date -u +%Y-%m-%d)"
NAME="$(basename "$ARTIFACT")"
DEST_DIR="$TERFIN/$PLATFORM"; mkdir -p "$DEST_DIR"
cp -f "$ARTIFACT" "$DEST_DIR/$NAME"

# Integrity hash the app verifies before installing (terfin is no-auth LAN HTTP).
SHA256="$(sha256sum "$DEST_DIR/$NAME" | awk '{print tolower($1)}')"
FILE_REL="$PLATFORM/$NAME"
echo "platform=$PLATFORM version=$VERSION file=$FILE_REL sha256=$SHA256"

# Rewrite updates.json in place (idempotent — same inputs yield the same file).
python3 - "$TERFIN/updates.json" "$PLATFORM" "$VERSION" "$FILE_REL" "$SHA256" "$TODAY" "$NOTES" <<'PY'
import json, sys
path, platform, version, file_rel, sha256, today, notes = sys.argv[1:8]
with open(path) as f:
    m = json.load(f)
m["updatedAt"] = today
p = m["platforms"].setdefault(platform, {})
p.update(version=version, file=file_rel, sha256=sha256, date=today, notes=notes)
with open(path, "w") as f:
    json.dump(m, f, indent=2)
    f.write("\n")
PY

# Prepend a CHANGELOG entry ONLY if one for this platform+version isn't already there (idempotent).
CL="$TERFIN/CHANGELOG.md"
MARKER='<!-- NEW ENTRIES ARE PREPENDED BELOW THIS LINE -->'
HEADER="## $PLATFORM v$VERSION"
if [ -f "$CL" ] && grep -qF "$MARKER" "$CL" && ! grep -qF "$HEADER " "$CL"; then
  python3 - "$CL" "$MARKER" "$HEADER — $TODAY" "$NOTES" <<'PY'
import sys
path, marker, header, notes = sys.argv[1:5]
with open(path) as f: cl = f.read()
entry = "\n" + header + "\n\n" + notes + "\n"
with open(path, "w") as f: f.write(cl.replace(marker, marker + "\n" + entry, 1))
PY
  echo "CHANGELOG: added entry for $HEADER"
else
  echo "CHANGELOG: entry for $HEADER already present or marker missing — skipped"
fi

if [ "$PUSH" = "--no-push" ]; then
  echo "--no-push: staged locally, not committed/pushed."; exit 0
fi

git -C "$TERFIN" add "$FILE_REL" updates.json CHANGELOG.md
if git -C "$TERFIN" diff --cached --quiet; then
  echo "git: nothing changed — already published (idempotent no-op)."
else
  git -C "$TERFIN" commit -m "$PLATFORM v$VERSION — $NOTES"
  git -C "$TERFIN" push
  echo "Done. $PLATFORM v$VERSION published to terfin."
fi
