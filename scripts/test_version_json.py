"""python3 -m unittest scripts/test_version_json.py"""

import hashlib
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import version_json  # noqa: E402

PUBSPEC = "name: x\nversion: 1.3.0+15\n"
CERT = "AB:" * 31 + "AB"


class VersionJsonTest(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.apk = Path(folder.name) / "Staffeta_1.3.0-release.apk"
        self.apk.write_bytes(b"apk")

    def test_builds_all_fields(self):
        changelog = "# C\n\n## 1.3.0 – 2026\n\nNeu: **Updates** in\nder [App](https://x).\n\n### Liste\n- a\n\n## 1.2.0\n\nalt\n"
        info = version_json.build(self.apk, CERT, PUBSPEC, changelog)
        self.assertEqual(info["versionCode"], 15)
        self.assertEqual(info["versionName"], "1.3.0")
        self.assertEqual(info["apk"], "https://app.katschko.de/download/staffeta/Staffeta_1.3.0-release.apk")
        self.assertEqual(info["sha256"], hashlib.sha256(b"apk").hexdigest())
        self.assertEqual(info["cert_sha256"], "ab" * 32)
        self.assertEqual(info["notes"], "Neu: Updates in der App.")

    def test_list_first_means_no_notes(self):
        info = version_json.build(self.apk, CERT, PUBSPEC, "## 1.3.0\n\n- a\n")
        self.assertNotIn("notes", info)

    def test_rejects_missing_changelog_wrong_name_and_bad_cert(self):
        with self.assertRaises(ValueError):
            version_json.build(self.apk, CERT, PUBSPEC, "## 1.3.01\n\nx\n")
        with self.assertRaises(ValueError):
            version_json.build(Path("app.apk"), CERT, PUBSPEC, "## 1.3.0\n\nx\n")
        with self.assertRaises(ValueError):
            version_json.build(self.apk, "abc", PUBSPEC, "## 1.3.0\n\nx\n")


if __name__ == "__main__":
    unittest.main()
