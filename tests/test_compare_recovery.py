import io
import tarfile
import unittest
from compare_recovery import compare, inventory, REQUIRED, EVAL, PRIVATE


class CompareTests(unittest.TestCase):
    def setUp(self):
        self.old = {name: b'x' for name in REQUIRED}
        self.old[PRIVATE + 'voz.md'] = b'x'
        for f in ['profile.yml','cv.md','criterio.txt','portals.yml']:
            self.old['kit/'+f] = b'x'
        self.old[EVAL] = b'old'
        self.new = dict(self.old)
        self.new['kit/voice.md'] = b'x'
        self.new[EVAL] = b'latest'

    def test_legacy(self):
        del self.old[PRIVATE + 'voice.md']
        self.new['kit/voice.md'] = b'x'
        self.old['kit/windows.ps1'] = b'script'
        counts, missing = compare(self.old, self.new, b'latest')
        self.assertEqual(missing, [])
        self.assertEqual(counts['kit difference'], 2)

    def test_revision(self):
        def record(data):
            buf = io.BytesIO()
            with tarfile.open(fileobj=buf, mode='w:gz') as archive:
                item = tarfile.TarInfo('kit/career-ops-revision.txt')
                item.size = len(data)
                archive.addfile(item, io.BytesIO(data))
            return inventory(buf.getvalue())
        rev = b'a' * 40
        self.assertEqual(record(rev), record(rev + b'\r\n'))
        self.assertNotEqual(record(rev), record(b'b' * 40))
        with self.assertRaises(ValueError):
            record(rev + b'extra')

    def test_attachment(self):
        name = 'kit/cv-es.pdf'
        self.old[name] = b'original'
        self.assertIn(name, compare(self.old, self.new, b'latest')[1])
        self.new[name] = b'changed'
        self.assertIn(name, compare(self.old, self.new, b'latest')[1])
        self.new[name] = b'original'
        self.assertFalse(compare(self.old, self.new, b'latest')[1])

    def test_missing(self):
        del self.new['career-ops/cv.md']
        self.assertIn('career-ops/cv.md', compare(self.old, self.new, b'latest')[1])

    def test_wrong_host(self):
        self.assertIn(EVAL, compare(self.old, self.new, b'other')[1])

    def test_voice(self):
        self.new['kit/voice.md'] = b'different'
        self.assertIn(PRIVATE+'voice.md', compare(self.old, self.new, b'latest')[1])

    def test_pipeline(self):
        self.old['career-ops/data/pipeline.md'] = b'a'
        self.new['career-ops/data/pipeline.md'] = b'b'
        self.assertTrue(compare(self.old, self.new, b'latest')[1])

    def test_archive(self):
        for path in ['kit/file', '../file']:
            data = io.BytesIO()
            with tarfile.open(fileobj=data, mode='w:gz') as t:
                t.addfile(tarfile.TarInfo(path), io.BytesIO())
            if path.startswith('kit/'):
                self.assertIn(path, inventory(data.getvalue()))
            else:
                with self.assertRaises(ValueError):
                    inventory(data.getvalue())


if __name__ == '__main__':
    unittest.main()
