"""The web build's own data fits the portal (docs/research/2026-12-21-web-build.md,
Size): 20 MB for all that is ours (decision 56). CrazyGames takes at most 50 MB
before play starts, and gets a build tools/pack_web.py has squeezed. Packs the game as the Web preset does, which
needs no export templates. Needs Godot, as run_tests.sh does.
Run: python -m unittest discover -s tests/tools"""

import json
import subprocess
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import godot  # noqa: E402
from tiers import full_tier  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
MOST = 20_000_000  # bytes, before anything squeezes it


def packed(to: Path) -> Path:
    got = subprocess.run(
        [godot(), "--headless", "--path", ".", "--export-pack", "Web", str(to)],
        cwd=ROOT, capture_output=True, text=True, timeout=300,
    )  # fmt: skip
    assert to.exists(), got.stdout[-2000:] + got.stderr[-2000:]
    return to


@full_tier
class WebSizeTest(unittest.TestCase):
    def test_the_pack_leaves_room_for_the_engine(self):
        with tempfile.TemporaryDirectory() as d:
            size = packed(Path(d) / "web.pck").stat().st_size
        self.assertLessEqual(size, MOST, f"the web pack is {size / 1e6:.1f} MB")

    def test_the_data_is_packed_tight_and_says_the_same(self):
        """addons/tight_data cuts the white space out of data/, nothing else."""
        with tempfile.TemporaryDirectory() as d, zipfile.ZipFile(packed(Path(d) / "web.zip")) as z:
            names = set(z.namelist())
            for f in sorted((ROOT / "data").rglob("*.json")):
                rel = f.relative_to(ROOT).as_posix()
                self.assertIn(rel, names)
                was, now = f.read_bytes(), z.read(rel)
                self.assertEqual(json.loads(now), json.loads(was), rel)
                self.assertNotIn(b"\n", now, f"{rel} is packed as it is written")
            self.assertFalse([n for n in names if n.startswith("addons/")], "the tool ships")


if __name__ == "__main__":
    unittest.main()
