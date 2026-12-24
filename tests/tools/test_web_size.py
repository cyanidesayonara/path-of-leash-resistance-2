"""The web build's own data fits the portal (docs/research/2026-12-21-web-build.md,
Size): CrazyGames takes at most 50 MB before play starts, uncompressed, and
the engine is 39.5 MB of that. Packs the game as the Web preset does, which
needs no export templates. Needs Godot, as run_tests.sh does.
Run: python -m unittest discover -s tests/tools"""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import godot  # noqa: E402
from tiers import full_tier  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
MOST = 10_000_000  # bytes: 50 MB less the engine, its script and its page


@full_tier
class WebSizeTest(unittest.TestCase):
    def test_the_pack_leaves_room_for_the_engine(self):
        with tempfile.TemporaryDirectory() as d:
            pack = Path(d) / "web.pck"
            got = subprocess.run(
                [godot(), "--headless", "--path", ".", "--export-pack", "Web", str(pack)],
                cwd=ROOT, capture_output=True, text=True, timeout=300,
            )  # fmt: skip
            self.assertTrue(pack.exists(), got.stdout[-2000:] + got.stderr[-2000:])
            size = pack.stat().st_size
        self.assertLessEqual(size, MOST, f"the web pack is {size / 1e6:.1f} MB")


if __name__ == "__main__":
    unittest.main()
