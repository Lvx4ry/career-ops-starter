#!/usr/bin/env bash
set -euo pipefail
umask 077
career_home="${CAREEROPS_HOME:-$HOME}"
state="${1:-$career_home/resultados}"
mkdir -p "$state"
key="$career_home/.careerops-recovery"
if [[ ! -e "$key" ]]; then openssl rand -hex 32 > "$key"; fi
[[ -s "$key" ]] || { echo 'Recovery key exists but is empty; investigate before creating another key.' >&2; exit 2; }
chmod 600 "$key"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
tar --exclude='career-ops/data/cache' --exclude='career-ops/data/parser-output' --exclude='kit/career-ops.tar.gz' \
  -czf "$tmp/backup.tgz" -C "$career_home" career-ops/data career-ops/config/profile.yml career-ops/portals.yml career-ops/cv.md kit
gpg --batch --pinentry-mode loopback --passphrase-file "$key" --symmetric --cipher-algo AES256 -o "$tmp/backup.gpg" "$tmp/backup.tgz"
gpg --batch --quiet --pinentry-mode loopback --passphrase-file "$key" --decrypt "$tmp/backup.gpg" > "$tmp/roundtrip.tgz"
cmp "$tmp/backup.tgz" "$tmp/roundtrip.tgz"
install -m 600 "$tmp/backup.gpg" "$state/respaldo.tar.gz.gpg.tmp"
mv "$state/respaldo.tar.gz.gpg.tmp" "$state/respaldo.tar.gz.gpg"
sha256sum "$state/respaldo.tar.gz.gpg"
