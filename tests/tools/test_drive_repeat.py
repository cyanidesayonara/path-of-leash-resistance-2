"""A drive on unchanged code gives the same shots however fast frames are
drawn: CI's proof compares shots between two runs, and anything that eases
by the wall clock shows up there as a change nobody made. Plays a follow
camera drive headless twice, once at 60 and once at 1000 frames a second
of real time (Godot's --fixed-fps), and compares the camera pose each shot
was drawn from. At 1000 a shot's settle frames all fall inside one physics
tick, which is how engine physics interpolation held the camera at its old
spot on fast frames. Needs Godot, as run_tests.sh does.
Run: python -m unittest discover -s tests/tools"""

import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# follow camera shots of a moving dog: where wall-clock easing showed
DRIVE = "res://tools/drives/test_street.json"


def godot() -> str:
    """$GODOT (run_tests.sh exports what tools/godot.sh found), else ask godot.sh."""
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    got = subprocess.run(["bash", "tools/godot.sh"], cwd=ROOT, capture_output=True, text=True)
    if got.returncode != 0:
        raise RuntimeError(f"no Godot: {got.stderr.strip()}")
    g = got.stdout.strip()
    return g if Path(g).is_absolute() else str(ROOT / g)


def play(exe: str, out: Path, fps: int) -> dict:
    cmd = [exe, "--headless", "--fixed-fps", str(fps), "--path", str(ROOT), "--",
           f"--drive={DRIVE}", f"--out={out}", "--proof=1"]
    try:
        run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8",
                             errors="replace", timeout=120)
        log = f"{run.stdout}\n{run.stderr}"
    except subprocess.TimeoutExpired as e:
        log = f"timed out\n{e.stdout!r}\n{e.stderr!r}"
    report = out / "report.json"
    if not report.is_file():
        raise RuntimeError(f"drive wrote no report:\n{log[-3000:]}")
    return json.loads(report.read_text(encoding="utf-8"))


class DriveRepeatTest(unittest.TestCase):
    def test_shots_do_not_depend_on_frame_time(self):
        exe = godot()
        with tempfile.TemporaryDirectory() as tmp:
            fast = play(exe, Path(tmp) / "fast", 60)
            faster = play(exe, Path(tmp) / "faster", 1000)
        self.assertEqual([s["hash"] for s in fast["states"]], [s["hash"] for s in faster["states"]])
        self.assertTrue(fast["shots"])
        for a, b in zip(fast["shots"], faster["shots"], strict=True):
            self.assertEqual(a["name"], b["name"])
            self.assertIn("camera", a)
            self.assertEqual(a["camera"], b["camera"], f"shot {a['name']} moved with frame time")


if __name__ == "__main__":
    unittest.main()
