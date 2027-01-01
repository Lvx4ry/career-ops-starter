#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$HOME"
export CAREEROPS_HOME="$HOME"
unset CAREEROPS_KIT
src=${SCAN_SOURCE:-/source}
profile=${SCAN_PROFILE:-/profile}
out=${SCAN_OUTPUT:-/out}
exec 8>"$HOME/.container.lock"
flock -n 8 || { echo 'Instance busy' >&2; exit 3; }
ready() {
    [[ -s .ready && -s kit/career-ops-revision.txt && -d career-ops/data ]] ||
        { echo 'Initialize or restore into an empty volume first' >&2; exit 2; }
    grep -Fxq "UPSTREAM_REVISION=$(cat kit/career-ops-revision.txt)" "$src/versions.env" ||
        { echo 'Version mismatch, review migration' >&2; exit 2; }
}
empty_home() {
    [[ ! -e kit && ! -e career-ops && ! -e .careerops-recovery && ! -e .ready ]] ||
        { echo 'Refusing to overwrite persistent state' >&2; exit 2; }
}
publish() {
    local file
    for file in "$@"; do [[ -s resultados/$file ]] || exit 1; done
    for file in "$@"; do
        cp "resultados/$file" "$out/$file.partial"
        mv -f "$out/$file.partial" "$out/$file"
    done
}
case "${1:-status}" in
    init)
        empty_home
        mkdir kit
        cp -R "$src/." kit/
        for name in profile.yml criterio.txt cv.md voice.md; do
            install -m 600 "$profile/$name" "kit/$name"
        done
        bash kit/install.sh
        echo initialized > .ready
        ready ;;
    restore)
        empty_home
        bash "$src/restore.sh" /recovery.gpg
        echo restored > .ready
        ready ;;
    scan)
        ready
        install -m 600 "$profile/criterio.txt" career-ops/data/private/criterio.txt
        if [[ -s "$out/evaluaciones.json" ]]; then
            install -m 600 "$out/evaluaciones.json" career-ops/data/evaluaciones.json
        fi
        bash "$src/buscar.sh"
        publish pipeline.md ultima.log respaldo.tar.gz.gpg ultima-ok ;;
    backup)
        ready
        bash "$src/backup.sh"
        publish respaldo.tar.gz.gpg ;;
    status) ready; echo 'Scanner initialized' ;;
    *) echo 'Expected init, restore, scan, backup or status' >&2; exit 2 ;;
esac
