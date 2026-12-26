"""Drives that expect (backlog T11): every drive in tools/drives/ with an
`expect` or `readable` (T14) step is a scenario test. Each plays headless in proof mode, as
tools/proof.sh plays them, and must end with exit code 0 and every expect
passed; a planted failing expect must exit 1 and say why. The expect
itself is tests/unit/test_drive_expect.gd's. Needs Godot, as run_tests.sh
does. Run: python -m unittest discover -s tests/tools"""

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import ROOT, godot  # noqa: E402
from tiers import full_tier  # noqa: E402

DRIVES = ROOT / "tools" / "drives"


def expecting() -> list[Path]:
    """The drives with at least one expect or readable step."""
    out = []
    for path in sorted(DRIVES.glob("*.json")):
        doc = json.loads(path.read_text(encoding="utf-8"))
        if any(st.get("do") in ("expect", "readable") for st in doc.get("steps", [])):
            out.append(path)
    return out


def play(exe: str, drive: str, out: Path) -> tuple[int, dict, str]:
    cmd = [exe, "--headless", "--fixed-fps", "60", "--path", str(ROOT), "--",
           f"--drive={drive}", f"--out={out}", "--proof=1", "--fps=60"]
    run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=300)
    log = f"{run.stdout}\n{run.stderr}"
    report = out / "report.json"
    if not report.is_file():
        raise RuntimeError(f"{drive} wrote no report:\n{log[-3000:]}")
    return run.returncode, json.loads(report.read_text(encoding="utf-8")), log


class ExpectingDrivesTest(unittest.TestCase):
    def test_some_drives_expect(self):
        names = [p.stem for p in expecting()]
        self.assertIn("yank_keeps_phone", names)
        self.assertIn("human_autopilot", names)
        self.assertIn("gracia_loop", names)
        self.assertIn("tibidabo", names)


@full_tier
class ExpectingDrivesPlayTest(unittest.TestCase):
    def test_every_expect_holds(self):
        exe = godot()
        for path in expecting():
            with self.subTest(drive=path.stem), tempfile.TemporaryDirectory() as tmp:
                code, report, log = play(exe, f"res://tools/drives/{path.name}", Path(tmp))
                failed = [e for e in report["expects"] if not e["ok"]]
                self.assertEqual(failed, [], f"{path.stem}: {json.dumps(failed, indent=1)}")
                self.assertTrue(report["expects"])
                self.assertEqual(code, 0, log[-2000:])

    def test_a_failing_expect_exits_1_and_says_why(self):
        exe = godot()
        with tempfile.TemporaryDirectory() as tmp:
            drive = Path(tmp) / "planted.json"
            drive.write_text(json.dumps({"steps": [
                {"do": "hold", "move": [0, 0], "ticks": 4},
                {"do": "expect", "path": "tick", "is": -1, "note": "planted"},
                {"do": "expect", "path": "tick", "min": 1},
                {"do": "quit"},
            ]}), encoding="utf-8")
            code, report, log = play(exe, drive.as_posix(), Path(tmp) / "out")
        self.assertEqual(code, 1, log[-2000:])
        self.assertEqual(report["failed"], 1)
        bad = report["expects"][0]
        self.assertFalse(bad["ok"])
        self.assertIn("expected -1", bad["why"])
        self.assertIn("expect failed at tick 4: tick", log)


if __name__ == "__main__":
    unittest.main()
