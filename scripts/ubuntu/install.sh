#!/usr/bin/env bash
# Run as the intended unprivileged Ubuntu user after preparing ~/kit.
set -euo pipefail
umask 077
career_home="${CAREEROPS_HOME:-$HOME}"
kit="${CAREEROPS_KIT:-$career_home/kit}"
source "$kit/versions.env"
[[ "$(uname -m)" == x86_64 ]] || { echo 'Reference installer supports Linux x86_64; adapt deliberately for another architecture.' >&2; exit 2; }
for tool in curl tar sha256sum gpg openssl flock python3; do command -v "$tool" >/dev/null || { echo "Missing prerequisite: $tool" >&2; exit 2; }; done
if [[ ${1:-} != --dependencies-only ]]; then
    for file in profile.yml criterio.txt cv.md voice.md portals.yml package-lock.json; do [[ -s "$kit/$file" ]] || { echo "Missing $kit/$file" >&2; exit 2; }; done
fi
src="$career_home/career-ops"
[[ ! -e "$src" ]] || { echo 'Existing installation found. Refusing to overwrite it; use a new account/home for a clean install.' >&2; exit 2; }
if [[ -n ${CAREEROPS_BASE:-} ]]; then
    cmp "$kit/versions.env" "$CAREEROPS_BASE/versions.env"
    cmp "$kit/package-lock.json" "$CAREEROPS_BASE/package-lock.json"
    [[ ! -e "$career_home/.local" ]] || exit 2
    cp -a "$CAREEROPS_BASE"/{career-ops,.local} "$career_home/"
else
    tmp=$(mktemp -d)
    trap 'rm -rf -- "$tmp"' EXIT
    curl -fsSL --retry 3 "https://codeload.github.com/$UPSTREAM_REPOSITORY/tar.gz/$UPSTREAM_REVISION" -o "$tmp/source.tar.gz"
    printf '%s  %s\n' "$UPSTREAM_SHA256" "$tmp/source.tar.gz" | sha256sum -c -
    mkdir -p "$src" "$career_home/.local"
    tar -xzf "$tmp/source.tar.gz" --strip-components=1 -C "$src"
    archive="node-$NODE_VERSION-linux-x64.tar.xz"
    curl -fsSL --retry 3 "https://nodejs.org/dist/$NODE_VERSION/$archive" -o "$tmp/$archive"
    curl -fsSL --retry 3 "https://nodejs.org/dist/$NODE_VERSION/SHASUMS256.txt" -o "$tmp/SHA256SUMS"
    (cd "$tmp" && awk -v file="$archive" '$2 == file' SHA256SUMS | sha256sum -c -)
    tar -xJf "$tmp/$archive" --strip-components=1 -C "$career_home/.local"
    export PATH="$career_home/.local/bin:$PATH"
    cp "$kit/package-lock.json" "$src/package-lock.json"
    (cd "$src" && npm ci --ignore-scripts --no-audit --no-fund)
    if [[ ${1:-} == --dependencies-only ]]; then
        cp "$kit"/{versions.env,package-lock.json} "$career_home/"
        exit 0
    fi
fi
export PATH="$career_home/.local/bin:$PATH"
cd "$src"
install -m 600 "$kit/profile.yml" config/profile.yml
install -m 600 "$kit/portals.yml" portals.yml
install -m 600 "$kit/cv.md" cv.md
mkdir -p data/private
for name in profile.yml criterio.txt cv.md voice.md; do install -m 600 "$kit/$name" "data/private/$name"; done
# CV documents are optional and explicitly staged by the owner.
if [[ -d "$kit/documents" ]]; then cp -a "$kit/documents" data/private/; fi
node validate-portals.mjs
printf '%s\n' "$UPSTREAM_REVISION" > "$kit/career-ops-revision.txt"
echo 'Installed. Browser/PDF features are optional: install Playwright browser/dependencies only if the chosen workflow needs them. No schedule or email was enabled.'
