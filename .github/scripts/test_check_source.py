"""Exercise the source guard in disposable local Git repositories."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[2]
CHECK = ROOT / ".github/scripts/check_source.py"
SAMPLE = Path("Examples/Review-Synthetic.csv")


class SourceGuardTests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.repo = Path(temp.name)
        self.git("init", "-q")
        self.git("config", "core.hooksPath", str(self.repo / "no-hooks"))
        (self.repo / ".gitignore").write_bytes((ROOT / ".gitignore").read_bytes())
        (self.repo / SAMPLE).parent.mkdir()
        (self.repo / SAMPLE).write_bytes((ROOT / SAMPLE).read_bytes())
        self.commit()

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.repo).decode().strip()

    def commit(self):
        self.git("add", "-f", ".")
        self.git("-c", "user.name=Test", "-c", "user.email=test@example.org",
                 "commit", "--no-gpg-sign", "-qm", "Test fixture")
        return self.git("rev-parse", "HEAD")

    def scan(self):
        return subprocess.run([sys.executable, "-I", CHECK], cwd=self.repo, capture_output=True, text=True)

    def test_only_reviewed_sample_is_allowed(self):
        self.assertEqual(self.scan().returncode, 0)
        (self.repo / SAMPLE).write_text("different example")
        self.commit()
        self.assertIn("ignored file", self.scan().stderr)

    def test_removed_therapy_export_still_fails_without_logging_name(self):
        export = self.repo / "private-session.edf"
        export.write_text("fixture")
        bad = self.commit()
        export.unlink()
        self.commit()
        result = self.scan()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(bad[:12], result.stderr)
        self.assertNotIn(export.name, result.stdout + result.stderr)

    def test_key_in_ordinary_file(self):
        (self.repo / "notes.txt").write_text("-----BEGIN " + "PRIVATE KEY-----")
        self.commit()
        self.assertIn("private key", self.scan().stderr)
