"""End-to-end CLI checks. All keys and reports are disposable fixtures."""
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

CLI = Path(__file__).resolve().parents[1] / "redsentinel.sh"


class Evidence(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)

    def cli(self, *args, status=0, epoch="0"):
        result = subprocess.run(
            ["bash", CLI, *args], cwd=self.root, timeout=5, capture_output=True,
            env=dict(os.environ, SOURCE_DATE_EPOCH=epoch))
        self.assertEqual(result.returncode, status, result.stderr)
        self.assertNotIn(b"Traceback", result.stderr)
        return result.stdout

    def test_authentication(self):
        self.cli("keygen", "a.key")
        self.cli("keygen", "b.key")
        key = self.root / "a.key"
        self.assertEqual(key.stat().st_mode & 0o777, 0o600)
        original = key.read_bytes()
        self.cli("keygen", "a.key", status=2)
        self.assertEqual(key.read_bytes(), original)
        report = self.root / "report"
        report.write_bytes(b"X" * 1200000)
        args = ("report", "a.key", "tag")
        self.cli("seal", *args)
        self.cli("seal", *args, status=2)
        self.cli("verify-seal", *args)
        self.cli("verify-seal", "report", "b.key", "tag", status=1)
        report.write_bytes(b"changed")
        self.cli("verify-seal", *args, status=1)
        key.chmod(0o644)
        self.cli("verify-seal", *args, status=2)
        (self.root / "link").symlink_to("b.key")
        self.cli("seal", "report", "link", "new", status=2)

    def test_comparison(self):
        tree = self.root / "tree"
        tree.mkdir()
        item = tree / ".env"
        item.touch(mode=0o600)
        self.cli("audit", "--path", "tree", "--output", "old")
        item = item.rename(tree / "public")
        item.chmod(0o606)
        self.cli("audit", "--path", "tree", "--output", "new")
        args = ("compare", "old/local-audit.json", "new/local-audit.json")
        result = json.loads(self.cli(*args, "--json", "--fail-on-increase", status=1))
        self.assertEqual(result["delta"]["findings"], 0)
        self.assertTrue(result["increased"])
        self.assertIn(b"world_writable", self.cli(*args))
        self.cli("compare", args[1], args[1], "--fail-on-increase")
        for comparison in (True, False):
            filename = str(comparison) + ".html"
            options = ("dashboard", args[2], "--output", filename)
            self.cli(*options, *(["--before", args[1]] if comparison else []))
            page = (self.root / filename).read_text()
            self.assertIn('lang="en"', page)
            self.assertEqual("<td>+1</td>" in page, comparison)
            self.assertNotIn("<script", page)
            self.assertNotIn(".env", page)
            self.cli(*options, status=2)
        for invalid in ["x" * 16385, "{}", '{"a":1,"a":2}', "[]"]:
            (self.root / args[2]).write_text(invalid)
            self.cli(*args, status=2)

    def test_reproducible(self):
        (self.root / "list").write_text("localhost")
        for name in ["first", "second"]:
            self.cli("scope", "--file", "list", "--output", name)
            self.cli("report", "--input", name)
        data = (self.root / "first/summary.md").read_bytes()
        self.assertEqual(data, (self.root / "second/summary.md").read_bytes())
        self.assertIn(b"1970-01-01T00:00:00Z", data)
        self.cli("report", "--input", "first", epoch="invalid", status=2)
        self.cli("report", "--input", "first", "--output", "first/scope-validated.txt", status=2)


if __name__ == "__main__":
    unittest.main()
