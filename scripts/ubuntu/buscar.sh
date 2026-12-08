#!/usr/bin/env bash
set -euo pipefail
umask 077
career_home="${CAREEROPS_HOME:-$HOME}"
export PATH="$career_home/.local/bin:$PATH"
cd "$career_home/career-ops"
state="$career_home/resultados"
mkdir -p "$state" data
exec 9>"$state/busqueda.lock"
flock -n 9 || { echo 'Another scan is running.' >&2; exit 3; }
run=$(date -u +%Y%m%dT%H%M%SZ)
log="$state/$run.log"
node scan.mjs > "$log" 2>&1 || { tail -40 "$log"; exit 1; }
grep -Eq '^New offers added:[[:space:]]*[0-9]+[[:space:]]*$' "$log" || { echo 'Missing scanner summary; not marking success.' >&2; exit 1; }
cat "$log"
if [[ ! -s data/pipeline.md ]]; then printf '# Pipeline\n\n## Pending\n' > data/pipeline.md; fi
cp data/pipeline.md "$state/pipeline.md.tmp"
mv "$state/pipeline.md.tmp" "$state/pipeline.md"
cp "$log" "$state/ultima.log"
bash "$career_home/kit/backup.sh" "$state"
printf '%s\n' "$run" > "$state/ultima-ok.tmp"
mv "$state/ultima-ok.tmp" "$state/ultima-ok"
