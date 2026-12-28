"""The whole game with nothing but a pad (docs/specs/controls.md): on every
screen the D-pad reaches everything, A presses it and B goes back. Needs
Godot. Run: python -m unittest discover -s tests/tools"""

import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import ROOT, godot  # noqa: E402
from tiers import full_tier  # noqa: E402


@full_tier
class PadWalkTest(unittest.TestCase):
    def test_every_screen_works_with_a_pad_alone(self):
        with tempfile.TemporaryDirectory() as home:
            run = subprocess.run(
                [godot(), "--headless", "--fixed-fps", "60", "--path", str(ROOT), "-s", "tools/pad_walk.gd", "--",
                 f"--save={home}/save.json", f"--settings={home}/settings.cfg"],
                env=dict(os.environ, APPDATA=home, XDG_DATA_HOME=home),
                capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
        self.assertEqual(run.returncode, 0, run.stdout[-3000:])
        self.assertRegex(run.stdout, r"pad walk: 1\d screens, 0 failures")
        self.assertNotIn("SCRIPT ERROR", run.stdout + run.stderr)


if __name__ == "__main__":
    unittest.main()
