#!/usr/bin/env bash
# Isolated install + encrypted backup roundtrip. Downloads pinned dependencies.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
stage=$(mktemp -d "${TMPDIR:-/tmp}/careerops-starter-test-XXXXXX")
trap 'rm -rf -- "$stage"' EXIT
mkdir -p "$stage/kit"
cp "$repo"/scripts/ubuntu/* "$stage/kit/"
cp "$repo/config/upstream-package-lock.json" "$stage/kit/package-lock.json"
cp "$repo/config/profile.example.yml" "$stage/kit/profile.yml"
cp "$repo/config/portals.example.yml" "$stage/kit/portals.yml"
cp "$repo/config/criterio.example.txt" "$stage/kit/criterio.txt"
cp "$repo/config/cv.example.md" "$stage/kit/cv.md"
cp "$repo/config/voice.example.md" "$stage/kit/voice.md"
for file in "$repo"/scripts/ubuntu/*.sh; do bash -n "$file"; done
CAREEROPS_HOME="$stage" bash "$stage/kit/install.sh"
printf '# Pipeline\n\n## Pending\n' > "$stage/career-ops/data/pipeline.md"
printf '[{"url":"https://example.com/job","enviada":true,"correo_id":"fixture"}]\n' > "$stage/career-ops/data/evaluaciones.json"
CAREEROPS_HOME="$stage" bash "$stage/kit/backup.sh"
gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$stage/.careerops-recovery" --decrypt "$stage/resultados/respaldo.tar.gz.gpg" > "$stage/roundtrip.tgz"
mkdir "$stage/restored"
tar -xzf "$stage/roundtrip.tgz" -C "$stage/restored"
cmp "$stage/career-ops/data/evaluaciones.json" "$stage/restored/career-ops/data/evaluaciones.json"
cmp "$stage/career-ops/config/profile.yml" "$stage/restored/career-ops/config/profile.yml"
if tar -tzf "$stage/roundtrip.tgz" | grep -q 'careerops-recovery'; then echo 'Recovery key leaked into backup' >&2; exit 1; fi
# Exercise the real scanner wrapper deterministically with a local fake scanner.
printf 'console.log("New offers added: 0");\n' > "$stage/career-ops/scan.mjs"
CAREEROPS_HOME="$stage" bash "$stage/kit/buscar.sh"
[[ -s "$stage/resultados/ultima-ok" ]]
old=$(cat "$stage/resultados/ultima-ok")
printf 'process.exit(7);\n' > "$stage/career-ops/scan.mjs"
if CAREEROPS_HOME="$stage" bash "$stage/kit/buscar.sh"; then echo 'Failed scanner accepted' >&2; exit 1; fi
[[ "$(cat "$stage/resultados/ultima-ok")" == "$old" ]]
mkdir "$stage/clean-home"
cat "$stage/.careerops-recovery" | CAREEROPS_HOME="$stage/clean-home" bash "$stage/kit/restore.sh" "$stage/resultados/respaldo.tar.gz.gpg"
cmp "$stage/career-ops/data/evaluaciones.json" "$stage/clean-home/career-ops/data/evaluaciones.json"
cmp "$stage/.careerops-recovery" "$stage/clean-home/.careerops-recovery"
if CAREEROPS_HOME="$stage/clean-home" bash "$stage/kit/restore.sh" "$stage/resultados/respaldo.tar.gz.gpg"; then echo 'Restore overwrote existing installation' >&2; exit 1; fi
echo 'PASS: pinned clean install, dependency lock, config validation, encrypted backup, clean reinstall/restore, sent-history roundtrip, overwrite protection, success/failure scan markers.'
