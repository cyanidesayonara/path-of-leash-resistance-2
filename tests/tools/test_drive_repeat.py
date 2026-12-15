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
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from tiers import full_tier  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
# follow camera shots of a moving dog: where wall-clock easing showed
DRIVE = "res://tools/drives/test_street.json"
# loose props knocked about by the dog
PLAZA = "res://tools/drives/placa_del_sol.json"


def godot() -> str:
    """$GODOT (run_tests.sh exports what tools/godot.sh found), else ask godot.sh."""
    g = os.environ.get("GODOT", "")
    if not g:
        # a bare "bash" from Python on Windows is WSL's, which godot.sh refuses
        sys.path.insert(0, str(ROOT / "tools"))
        import doctor
        bash = doctor.find_bash()[0] or "bash"
        got = subprocess.run([bash, "tools/godot.sh"], cwd=ROOT, capture_output=True, text=True)
        if got.returncode != 0:
            raise RuntimeError(f"no Godot: {got.stderr.strip()}")
        g = got.stdout.strip()
    return from_root(g)


def from_root(g: str) -> str:
    """godot.sh prints paths relative to the repository, which Windows cannot
    start from another folder; a bare name is left to PATH."""
    if Path(g).is_absolute() or ("/" not in g and "\\" not in g):
        return g
    return str(ROOT / g)


def play(exe: str, out: Path, fps: int, drive: str = DRIVE) -> dict:
    cmd = [exe, "--headless", "--fixed-fps", str(fps), "--path", str(ROOT), "--",
           f"--drive={drive}", f"--out={out}", "--proof=1", f"--fps={fps}"]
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


@full_tier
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

    def test_loose_props_do_not_depend_on_frame_time(self):
        """Engine physics paced by --fps: the same steps at any frame rate,
        so the props land in the same spots, and the dog's run moved one."""
        exe = godot()
        with tempfile.TemporaryDirectory() as tmp:
            fast = play(exe, Path(tmp) / "fast", 60, PLAZA)
            faster = play(exe, Path(tmp) / "faster", 1000, PLAZA)
        loose = fast["states"][0]["loose"]
        self.assertTrue(loose)
        self.assertEqual(loose, faster["states"][0]["loose"])
        x, _, z = loose["pot_2"]
        self.assertGreater(abs(x - 44.0) + abs(z - 22.0), 0.05, f"pot_2 still at {loose['pot_2']}")



class GodotPathTest(unittest.TestCase):
    """run_tests.sh exports GODOT as godot.sh prints it: relative to the
    repository in a checkout with godot/, which only passed in worktrees."""

    def test_a_relative_path_is_made_absolute_from_the_repository(self):
        self.assertEqual(from_root("godot/G.exe"), str(ROOT / "godot/G.exe"))

    def test_an_absolute_path_and_a_bare_name_are_kept(self):
        self.assertEqual(from_root(str(ROOT / "G.exe")), str(ROOT / "G.exe"))
        self.assertEqual(from_root("godot"), "godot")


if __name__ == "__main__":
    unittest.main()
