#!/usr/bin/env bash
# Restore a trusted encrypted backup into a clean home. Enter the key locally.
set -euo pipefail
umask 077
career_home="${CAREEROPS_HOME:-$HOME}"
backup=$(realpath "${1:?Path to encrypted backup required}")
[[ ! -e "$career_home/kit" && ! -e "$career_home/career-ops" ]] || { echo 'Use a clean account/home; existing data is never overwritten.' >&2; exit 2; }
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
read -rsp 'Recovery key: ' key
printf '\n'
printf '%s\n' "$key" | gpg --batch --pinentry-mode loopback --passphrase-fd 0 --decrypt "$backup" > "$tmp/backup.tgz"
python3 - "$tmp/backup.tgz" "$tmp" <<'PY'
import sys, tarfile
with tarfile.open(sys.argv[1], 'r:gz') as archive:
    for member in archive.getmembers():
        if member.name.split('/')[0] not in {'kit', 'career-ops'} or member.issym() or member.islnk():
            raise SystemExit('Unexpected archive entry; refusing extraction')
    archive.extractall(sys.argv[2], filter='data')
PY
cp -a "$tmp/kit" "$career_home/"
bash "$career_home/kit/install.sh"
cp -a "$tmp/career-ops/." "$career_home/career-ops/"
printf '%s\n' "$key" > "$career_home/.careerops-recovery"
unset key
echo 'Restored. Verify CVs, criteria and sent history. Recreate Windows SSH/account connections and run acceptance tests before scheduling.'
