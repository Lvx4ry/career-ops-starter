"""Offline synthetic archives. No user home, credentials, network or Docker."""
import io
import sys
import tarfile
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'scripts/ubuntu'))
from recover import stage


class Recovery(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.files = {
            'kit/career-ops-revision.txt': b'test-revision',
            'kit/install.sh': b'exit 9',
            'kit/voz.md': b'synthetic',
            'career-ops/config/profile.yml': b'fixture: true',
            'career-ops/data/private/criterio.txt': b'synthetic',
            'career-ops/cv.md': b'synthetic',
            'career-ops/portals.yml': b'fixture: true',
            'career-ops/data/evaluaciones.json': b'[]',
        }

    def run_stage(self, **kwargs):
        path = self.root / 'fixture.tgz'
        with tarfile.open(path, 'w:gz') as tar:
            for name, data in self.files.items():
                member = tarfile.TarInfo(name)
                member.size = len(data)
                tar.addfile(member, io.BytesIO(data))
        stage(path, self.root, 'test-revision', **kwargs)

    def test_legacy_and_newer_host(self):
        self.files['career-ops/data/private/voz.md'] = b'synthetic'
        newer = self.root / 'latest.json'
        newer.write_bytes(b'[1]')
        self.run_stage(evaluations=newer)
        self.assertEqual((self.root / 'selected/voice.md').read_bytes(), b'synthetic')
        self.assertEqual((self.root / 'career-ops/data/evaluaciones.json').read_bytes(), b'[1]')
        self.assertFalse((self.root / 'selected/install.sh').exists())

    def test_cv_attachments(self):
        for lang in ('en', 'es'):
            self.files[f'kit/cv-{lang}.pdf'] = b'%PDF-' + lang.encode()
        self.run_stage()
        for lang in ('en', 'es'):
            self.assertEqual((self.root / f'selected/cv-{lang}.pdf').read_bytes(),
                             self.files[f'kit/cv-{lang}.pdf'])

    def test_empty_attachment(self):
        self.files['kit/cv-es.pdf'] = b''
        with self.assertRaises(ValueError):
            self.run_stage()

    def test_modern(self):
        self.files['kit/voice.md'] = self.files.pop('kit/voz.md')
        self.run_stage()
        self.assertEqual((self.root / 'career-ops/data/private/voice.md').read_bytes(), b'synthetic')

    def test_external(self):
        del self.files['kit/voz.md']
        ref = self.root / 'reference.md'
        ref.write_bytes(b'synthetic')
        self.run_stage(guide=ref)

    def test_missing(self):
        del self.files['kit/voz.md']
        with self.assertRaisesRegex(ValueError, 'Missing voice'):
            self.run_stage()

    def test_conflict(self):
        self.files['kit/voice.md'] = b'different'
        with self.assertRaisesRegex(ValueError, 'Conflicting'):
            self.run_stage()

    def test_template(self):
        self.files['career-ops/cv.md'] = b'Replace this template'
        with self.assertRaisesRegex(ValueError, 'template'):
            self.run_stage()

    def test_personalized_destination(self):
        (self.root / 'voice.md').write_bytes(b'existing')
        with self.assertRaisesRegex(ValueError, 'Profile conflict'):
            self.run_stage(profile=self.root)
        self.assertEqual((self.root / 'voice.md').read_bytes(), b'existing')

    def test_revision(self):
        self.files['kit/career-ops-revision.txt'] = b'other'
        with self.assertRaisesRegex(ValueError, 'revision'):
            self.run_stage()

    def test_outside_data(self):
        self.files['career-ops/scan.mjs'] = b'not data'
        with self.assertRaisesRegex(ValueError, 'Unexpected app'):
            self.run_stage()


if __name__ == '__main__':
    unittest.main()
