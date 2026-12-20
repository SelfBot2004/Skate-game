import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from asset_intake import validate


class IntakeTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.asset = self.payload("block.glb") | {
            "source": "https://example.test/block", "author": "Artist",
            "license": "CC0-1.0", "dimensions_m": [1, 2, 3],
            "lods": [self.payload("block_lod1.glb") | {"level": 1}],
            "collision": [self.payload("block_Col.glb") | {"kind": "collision"}],
            "notes": "Box collider; no grind surfaces.",
        }

    def payload(self, filename):
        data = filename.encode()
        (self.root / filename).write_bytes(data)
        return {"file": filename, "sha256": hashlib.sha256(data).hexdigest()}

    def test_cli_accepts_then_refuses_modified_payload(self):
        manifest = self.root / "manifest.json"
        manifest.write_text(json.dumps([self.asset]))
        args = [sys.executable, "-B", str(Path(__file__).with_name("asset_intake.py")),
                str(manifest), "--root", str(self.root)]
        self.assertEqual(subprocess.run(args, capture_output=True).returncode, 0)
        (self.root / "block_Col.glb").write_text("modified")
        bad = subprocess.run(args, capture_output=True, text=True)
        self.assertEqual(bad.returncode, 1)
        self.assertIn("SHA-256 mismatch", bad.stderr)

    def test_planar_and_duplicate_keys(self):
        self.assertTrue(validate(self.asset | {"dimensions_m": [2, 0, 3]}, self.root))
        with self.assertRaises(ValueError):
            validate(self.asset | {"dimensions_m": [0, 0, 3]}, self.root)
        manifest = self.root / "manifest.json"
        manifest.write_text('[{"author":"first","author":"second"}]')
        args = [sys.executable, "-B", str(Path(__file__).with_name("asset_intake.py")),
                str(manifest), "--root", str(self.root)]
        result = subprocess.run(args, capture_output=True, text=True)
        self.assertEqual(result.returncode, 1)
        self.assertIn("duplicate JSON key", result.stderr)

    def test_fails_closed(self):
        for field, value in (("license", "CC-BY-NC-4.0"), ("dimensions_m", [1, 1, float("nan")]),
                             ("file", "../other.glb"), ("source", "http://example.test/file"),
                             ("author", ""), ("collision", [self.payload("bad.glb") | {"kind": "grind"}]),
                             ("lods", [self.payload("badlod.glb") | {"level": 2}])):
            with self.subTest(field=field):
                with self.assertRaises(ValueError):
                    validate(self.asset | {field: value}, self.root)


if __name__ == "__main__":
    unittest.main()
