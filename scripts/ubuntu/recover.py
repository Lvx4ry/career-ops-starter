"""Validate a private archive and stage data only. Never import its runtime."""
import shutil
import sys
import tarfile
from pathlib import Path

FIELDS = ('profile.yml', 'criterio.txt', 'cv.md', 'voice.md')
MARKERS = (b'configure-before-use', b'Example Candidate', b'Replace this template',
           b'Ask the candidate for a short writing sample')


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def content(path):
    require(path.is_file(), 'Missing ' + path.name)
    data = path.read_bytes().replace(b'\r\n', b'\n').strip()
    require(data and not any(m in data for m in MARKERS), 'Empty or template: ' + path.name)
    return data


def stage(archive, dest, revision, guide=None, profile=None, evaluations=None):
    with tarfile.open(archive, 'r:gz') as tar:
        seen = set()
        for member in tar.getmembers():
            p = Path(member.name)
            require(member.isfile() or member.isdir(), 'Unexpected member type')
            require(p.parts and p.parts[0] in ('kit', 'career-ops') and
                    '..' not in p.parts and '\\' not in member.name and p not in seen,
                    'Invalid or duplicate archive path')
            seen.add(p)
            if p.parts[0] == 'career-ops':
                require(p.parts[1:2] == ('data',) or p.as_posix() in (
                    'career-ops', 'career-ops/config', 'career-ops/config/profile.yml',
                    'career-ops/portals.yml', 'career-ops/cv.md'), 'Unexpected app file')
        tar.extractall(dest, filter='data')
    kit, app = dest / 'kit', dest / 'career-ops'
    private = app / 'data/private'
    require(revision and content(kit / 'career-ops-revision.txt') == revision.encode(),
            'Check upstream revision before migration')
    fields = {'profile.yml': app / 'config/profile.yml', 'criterio.txt': private / 'criterio.txt',
              'cv.md': app / 'cv.md', 'portals.yml': app / 'portals.yml'}
    voices = [root / name for root in (private, kit) for name in ('voice.md', 'voz.md')
              if (root / name).exists()]
    if guide is not None:
        voices.append(guide)
    require(voices, 'Missing voice guide. Supply a verified guide separately.')
    require(len({content(p) for p in voices}) == 1, 'Conflicting voice guides')
    fields['voice.md'] = voices[0]
    for name, src in fields.items():
        content(src)
        if profile and name in FIELDS and (profile / name).exists():
            require((profile / name).read_bytes() == src.read_bytes(), 'Profile conflict: ' + name)
    if evaluations:
        require(evaluations.is_file(), 'Missing host evaluations')
        import json
        json.loads(evaluations.read_text(encoding='utf-8-sig'))
        shutil.copyfile(evaluations, app / 'data/evaluaciones.json')
    selected = dest / 'selected'
    selected.mkdir()
    for filename in ('cv-en.pdf', 'cv-es.pdf'):
        pdf = kit / filename
        if pdf.exists():
            require(pdf.is_file() and pdf.stat().st_size > 0, 'Invalid CV attachment')
            shutil.copyfile(pdf, selected / filename)
    for name, src in fields.items():
        shutil.copyfile(src, selected / name)
    for name in FIELDS:
        if not (private / name).exists():
            shutil.copyfile(selected / name, private / name)
    label = 'external' if voices[0] == guide else voices[0].name
    print(f'Validated {len(seen)} entries; voice source: {label}')


if __name__ == '__main__':
    import os
    def optional(name):
        value = os.environ.get(name)
        return Path(value) if value else None

    stage(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3],
          optional('RECOVERY_VOICE'), optional('RECOVERY_PROFILE'), optional('RECOVERY_EVALUATIONS'))
