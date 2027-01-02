"""Compare two verified recovery-drill archives locally. Never extract or run them."""
import argparse
import hashlib
import io
import re
import subprocess
import tarfile
from collections import Counter
from pathlib import Path, PurePosixPath

APP = 'career-ops/'
PRIVATE = APP + 'data/private/'
EVAL = APP + 'data/evaluaciones.json'
REQUIRED = {APP + p for p in ('config/profile.yml', 'portals.yml', 'cv.md',
                              'data/private/criterio.txt', 'data/private/voice.md')}
REQUIRED.add('kit/career-ops-revision.txt')


def digest(stream):
    h = hashlib.sha256()
    for chunk in iter(lambda: stream.read(65536), b''):
        h.update(chunk)
    return h.digest()


def inventory(raw):
    result = {}
    with tarfile.open(fileobj=io.BytesIO(raw), mode='r:gz') as archive:
        for item in archive:
            p = PurePosixPath(item.name)
            name = str(p)
            if (p.is_absolute() or '..' in p.parts or not p.parts or
                    p.parts[0] not in ('kit', 'career-ops') or name in result):
                raise ValueError('Unexpected path or duplicate entry')
            if item.isdir():
                result[name] = None
            elif item.isfile():
                stream = archive.extractfile(item)
                if name == 'kit/career-ops-revision.txt':
                    revision = stream.read(43)
                    if not re.fullmatch(rb'[0-9a-f]{40}(?:\r?\n)?', revision):
                        raise ValueError('Invalid upstream revision')
                    stream = io.BytesIO(revision[:40])
                result[name] = digest(stream)
            else:
                raise ValueError('Unexpected member type')
    return result


def read_backup(path):
    # GPG prompts on the terminal. Keep decrypted bytes out of the filesystem.
    raw = subprocess.check_output(['gpg', '--no-symkey-cache', '--pinentry-mode',
                                   'loopback', '--decrypt', str(path.resolve())])
    return inventory(raw)


def compare(old, new, evaluations):
    stats = Counter()
    review = []
    for name in sorted(old.keys() | new.keys()):
        if name in old and name in new and old[name] == new[name]:
            status = 'same'
        elif old.get(name, False) is None or new.get(name, False) is None:
            status = 'directory' if name not in old or name not in new else 'review'
        elif name == EVAL and new.get(name) == evaluations:
            status = 'host evaluations'
        elif name in old and name.lower().endswith('.pdf'):
            status = 'review'
        elif name.startswith('kit/') and name != 'kit/career-ops-revision.txt':
            status = 'kit difference'
        elif name.startswith((APP+'data/cache/', APP+'data/parser-output/')) and name not in new:
            status = 'excluded cache'
        elif name.startswith(PRIVATE) and name not in old and new[name] == new.get('kit/'+name.split('/')[-1]):
            status = 'profile copy'
        else:
            status = 'review'
        stats[status] += 1
        if status == 'review':
            review.append(name)
    for name in sorted(REQUIRED):
        if not new.get(name) or new[name] == hashlib.sha256(b'').digest():
            review.append(name)
    for filename, source in [('profile.yml', APP+'config/profile.yml'), ('cv.md', APP+'cv.md'),
                             ('criterio.txt', PRIVATE+'criterio.txt'), ('portals.yml', APP+'portals.yml')]:
        if not old.get(source) or new.get('kit/'+filename) != old.get(source):
            review.append(source)
    voices = [old.get(prefix + name) for prefix in ('kit/', PRIVATE)
              for name in ('voz.md', 'voice.md') if old.get(prefix + name)]
    if not voices or any(new.get(PRIVATE+'voice.md') != v or new.get('kit/voice.md') != v for v in voices):
        review.append(PRIVATE+'voice.md')
    if new.get(EVAL) != evaluations:
        review.append(EVAL)
    if not old.get('kit/career-ops-revision.txt'):
        review.append('kit/career-ops-revision.txt')
    return stats, sorted(set(review))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('drill', type=Path, help='Private directory created by Test-RecoveryDrill')
    parser.add_argument('--details', action='store_true', help='Show filenames locally only')
    args = parser.parse_args()
    first = args.drill / '1'
    with (first / 'recovery-input/evaluaciones.json').open('rb') as f:
        expected = digest(f)
    old = read_backup(first / 'recovery.gpg')
    new = read_backup(first / 'recovery-output/respaldo.tar.gz.gpg')
    stats, review = compare(old, new, expected)
    print('Entries:', len(old), '->', len(new))
    print('Removed / added:', len(old.keys()-new.keys()), '/', len(new.keys()-old.keys()))
    print(dict(stats))
    if args.details:
        for name in sorted(old.keys() | new.keys()):
            if name not in old or name not in new or old[name] != new[name]:
                print('+' if name not in old else '-' if name not in new else '~', repr(name))
        for name in review:
            print('REVIEW', repr(name))
    if review:
        raise SystemExit('REVIEW: %d unexpected or missing entries' % len(review))
    print('PASS: checked application files and host evaluations. Review kit differences separately.')


if __name__ == '__main__':
    main()
