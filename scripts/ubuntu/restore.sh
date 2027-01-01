#!/usr/bin/env bash
# Run from the current trusted kit, never from the encrypted archive.
set -euo pipefail
umask 077
root=${CAREEROPS_HOME:-$HOME}
src=$(cd "$(dirname "$0")" && pwd)
backup=$(realpath "${1:?Encrypted backup required}")
for name in kit career-ops .careerops-recovery; do
    [[ ! -e "$root/$name" && ! -L "$root/$name" ]] || { echo 'Use a clean destination' >&2; exit 2; }
done
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
source "$src/versions.env"
IFS= read -rsp 'Recovery key: ' key
echo
[[ -n "$key" ]]
printf '%s\n' "$key" | gpg --batch --no-symkey-cache --pinentry-mode loopback --passphrase-fd 0 -d "$backup" > "$tmp/input.tgz"
python3 "$src/recover.py" "$tmp/input.tgz" "$tmp" "$UPSTREAM_REVISION"
mkdir "$root/kit"
for file in versions.env install.sh buscar.sh backup.sh restore.sh recover.py package-lock.json; do
    install -m600 "$src/$file" "$root/kit/$file"
done
cp "$tmp/selected/"* "$root/kit/"
CAREEROPS_HOME="$root" CAREEROPS_KIT="$root/kit" bash "$root/kit/install.sh"
cp -a "$tmp/career-ops/." "$root/career-ops/"
python3 - "$tmp/career-ops" "$root/career-ops" <<'PY'
from pathlib import Path
from filecmp import cmp
import sys
source, target = map(Path, sys.argv[1:])
for f in source.rglob('*'):
    if f.is_file() and not cmp(f, target / f.relative_to(source), shallow=False):
        raise SystemExit('Recovery comparison failed')
PY
if [[ -n ${RECOVERY_PROFILE:-} ]]; then
    for name in profile.yml criterio.txt voice.md cv.md; do
        dst="$RECOVERY_PROFILE/$name"
        if [[ ! -e "$dst" ]]; then (set -C; cat "$tmp/selected/$name" > "$dst"); fi
        cmp -s "$tmp/selected/$name" "$dst" || { echo "Profile mismatch: $name" >&2; exit 2; }
    done
fi
printf '%s\n' "$key" > "$root/.careerops-recovery"
unset key
echo 'Restored. Check persistence and reconcile host checkpoints before activation.'
