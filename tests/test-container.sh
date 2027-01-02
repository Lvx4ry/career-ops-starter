#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" SCAN_OUTPUT="$tmp/out" SCAN_PROFILE="$tmp/profile" SCAN_SOURCE="$tmp/src"
mkdir -p "$HOME" "$SCAN_OUTPUT" "$SCAN_PROFILE" "$SCAN_SOURCE"
entry="$root/scripts/docker/entry.sh"
cp "$root"/scripts/ubuntu/{*.sh,versions.env,recover.py} "$SCAN_SOURCE/"
for f in cv.md profile.yml criterio.txt voice.md; do echo synthetic > "$SCAN_PROFILE/$f"; done
echo '{}' > "$SCAN_SOURCE/package-lock.json"
cat > "$SCAN_SOURCE/install.sh" <<'INSTALL'
set -eu
source "$HOME/kit/versions.env"
echo "$UPSTREAM_REVISION" > "$HOME/kit/career-ops-revision.txt"
mkdir -p "$HOME/career-ops/"{config,data/private}
cd "$HOME/career-ops"
for f in config/profile.yml portals.yml cv.md; do echo synthetic > "$f"; done
echo 'console.log("New offers added: 0")' > scan.mjs
INSTALL
if bash "$entry" status; then exit 1; fi
if [[ ${1:-} == --mock-backup ]]; then
    echo 'Synthetic fixture only, no encryption or recovery test'
    echo 'echo synthetic > "$1/respaldo.tar.gz.gpg"' > "$SCAN_SOURCE/backup.sh"
fi
bash "$entry" init
if bash "$entry" init; then exit 1; fi
echo '{}' > "$SCAN_OUTPUT/evaluaciones.json"
bash "$entry" scan
for f in pipeline.md ultima.log ultima-ok respaldo.tar.gz.gpg; do test -s "$SCAN_OUTPUT/$f"; done
cmp "$SCAN_OUTPUT/evaluaciones.json" "$HOME/career-ops/data/evaluaciones.json"
cp "$SCAN_OUTPUT/ultima-ok" "$tmp/last"
echo 'console.log("no summary")' > "$HOME/career-ops/scan.mjs"
if bash "$entry" scan; then exit 1; fi
cmp "$tmp/last" "$SCAN_OUTPUT/ultima-ok"
if [[ ${1:-} == --mock-backup ]]; then
    echo 'PASS synthetic scan, duplicate init refusal, failed summary'
    exit 0
fi
mkdir "$tmp/restore"
key=$(cat "$HOME/.careerops-recovery")
HOME="$tmp/restore" CAREEROPS_HOME="$tmp/restore" bash "$SCAN_SOURCE/restore.sh" "$SCAN_OUTPUT/respaldo.tar.gz.gpg" <<< "$key"
cmp "$HOME/career-ops/data/evaluaciones.json" "$tmp/restore/career-ops/data/evaluaciones.json"
cmp "$SCAN_PROFILE/voice.md" "$tmp/restore/kit/voice.md"
if HOME="$tmp/restore" CAREEROPS_HOME="$tmp/restore" bash "$SCAN_SOURCE/restore.sh" "$SCAN_OUTPUT/respaldo.tar.gz.gpg" </dev/null; then exit 1; fi
echo 'PASS synthetic scan, duplicate init refusal, failed summary, encrypted recovery'
