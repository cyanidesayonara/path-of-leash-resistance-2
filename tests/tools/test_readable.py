"""Readable at a distance (backlog T14, docs/ART_DIRECTION.md): the floors
in the doc are the code's, and PR 59's tiny overview labels and PR 60's
landmarks out of the overview, planted back into a scratch copy of the
project, fail the drives that hold them. The drives with a `readable` step
pass on the real code in test_drive_expects. Needs Godot, as run_tests.sh
does. Run: python -m unittest discover -s tests/tools"""

import json
import os
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import ROOT, godot  # noqa: E402
from test_monkey import scratch_copy  # noqa: E402
from tiers import full_tier  # noqa: E402

# a bug planted back: the file, the text fixed, the text that was there,
# the drive that must fail, the readable step that must fail in it and
# what its report must say
PLANTS = {
    "pr59_tiny_overview_labels": (
        "view/place_labels.gd",
        "const OVERVIEW_PIXEL_SIZE := 0.38",
        "const OVERVIEW_PIXEL_SIZE := 0.018",
        "gracia_loop",
        "readable:overview_labels",
        "floor for a place_label",
    ),
    "pr60_landmarks_out_of_the_overview": (
        "view/skyline_landmarks.gd",
        "\tvar sc := clampf(span / 260.0, 0.34, 1.0)\n\tvar pad := clampf(span * 0.42, 26.0, 150.0)",
        # PR 60's fixed scale and stand-off, whatever the layout's size
        "\tvar sc := clampf(span / 260.0, 1.0, 1.0)\n\tvar pad := clampf(span * 0.42, 190.0, 190.0)",
        "placa_del_sol",
        "readable:overview_landmarks",
        "out of frame",
    ),
}


def drive(project: Path, name: str, out: Path) -> tuple[int, dict, str]:
    """Plays tools/drives/<name>.json in `project` headless, as proof.sh does."""
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, APPDATA=home, XDG_DATA_HOME=home)
        cmd = [godot(), "--headless", "--fixed-fps", "60", "--path", str(project), "--",
               f"--drive=res://tools/drives/{name}.json", f"--out={out}", "--proof=1", "--fps=60"]
        run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=300, env=env)
    log = f"{run.stdout}\n{run.stderr}"
    report = out / "report.json"
    if not report.is_file():
        raise RuntimeError(f"{name} wrote no report:\n{log[-3000:]}")
    return run.returncode, json.loads(report.read_text(encoding="utf-8")), log


def doc_floors() -> dict[str, float]:
    text = (ROOT / "docs" / "ART_DIRECTION.md").read_text(encoding="utf-8")
    section = text.split("## Readable at a distance", 1)[1].split("\n## ", 1)[0]
    rows = re.finditer(r"^\| (\w+) \|[^|]*\| (\d+(?:\.\d+)?) \|$", section, re.M)
    return {m[1]: float(m[2]) for m in rows}


def code_floors() -> dict[str, float]:
    text = (ROOT / "view" / "readable.gd").read_text(encoding="utf-8")
    line = re.search(r"^const FLOORS := \{(.*)\}$", text, re.M)
    assert line, "no FLOORS in view/readable.gd"
    return {k: float(v) for k, v in re.findall(r'"(\w+)": (\d+(?:\.\d+)?)', line[1])}


class FloorsTest(unittest.TestCase):
    def test_the_doc_states_the_code_floors(self):
        self.assertEqual(doc_floors(), code_floors())
        self.assertIn("place_label", code_floors())
        self.assertIn("landmark", code_floors())

    def test_each_fix_is_in_the_code_once(self):
        for name, (rel, fixed, _bug, _drive, _step, _says) in PLANTS.items():
            with self.subTest(plant=name):
                self.assertEqual((ROOT / rel).read_text(encoding="utf-8").count(fixed), 1)

    def test_each_planted_drive_holds_its_step(self):
        for name, (_rel, _fixed, _bug, drv, step, _says) in PLANTS.items():
            with self.subTest(plant=name):
                doc = json.loads((ROOT / "tools" / "drives" / f"{drv}.json").read_text(encoding="utf-8"))
                names = [f"readable:{s.get('name')}" for s in doc["steps"] if s.get("do") == "readable"]
                self.assertIn(step, names)


@full_tier
class PlantedTest(unittest.TestCase):
    def test_each_planted_bug_fails_its_drive(self):
        for name, (rel, fixed, bug, drv, step, says) in PLANTS.items():
            with self.subTest(plant=name), tempfile.TemporaryDirectory() as tmp:
                project = Path(tmp) / "project"
                scratch_copy(project)
                path = project / rel
                path.write_text(path.read_text(encoding="utf-8").replace(fixed, bug), encoding="utf-8",
                                newline="\n")
                code, report, log = drive(project, drv, Path(tmp) / "out")
                failed = {e["path"]: e.get("why", "") for e in report["expects"] if not e["ok"]}
                self.assertIn(step, failed, log[-2000:])
                self.assertIn(says, failed[step])
                self.assertEqual(code, 1, log[-2000:])
                self.assertIn("readable failed at tick", log)
