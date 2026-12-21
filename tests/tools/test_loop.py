"""The loop (backlog 52, docs/specs/loop.md): tools/loop_walk.gd plays a new
save from the title through the first walk to the stamp and the opened
stations, quits, and resumes there. Bugs planted into a scratch copy of the
project make it fail and say why. Needs Godot, as run_tests.sh does.
Run: python -m unittest discover -s tests/tools"""

import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from test_drive_repeat import ROOT, godot  # noqa: E402
from test_monkey import scratch_copy  # noqa: E402
from tiers import full_tier  # noqa: E402

# a bug planted: the file, the text that works, the text that breaks it
PLANTS = {
    "stamp_opens_no_line": (
        "app/progression.gd",
        "\t\tfor n in neighbors(id):\n\t\t\treach[n] = true",
        "\t\tfor n in neighbors(id):\n\t\t\tpass",
    ),
    "save_never_continues": (
        "app/save_progress.gd",
        "\treturn not walks.is_empty() or last_station != START_STATION or not llista.is_empty()",
        "\treturn false",
    ),
}
# what the loop says when each planted bug bites
SAYS = {
    "stamp_opens_no_line": "loop: FAIL: the map opens park_guell",
    "save_never_continues": "loop: FAIL: the title offers Continue",
}


def loop_walk(project: Path) -> tuple[int, str]:
    """Plays tools/loop_walk.gd in `project` with user:// in a throwaway folder."""
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, APPDATA=home, XDG_DATA_HOME=home)
        cmd = [godot(), "--headless", "--fixed-fps", "60", "--path", str(project),
               "-s", "tools/loop_walk.gd"]
        run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=400, env=env)
    return run.returncode, f"{run.stdout}\n{run.stderr}"


def plant(project: Path, name: str) -> None:
    rel, fixed, bug = PLANTS[name]
    path = project / rel
    text = path.read_text(encoding="utf-8")
    if text.count(fixed) != 1:
        raise AssertionError(f"{name}: the working text is not in {rel} once; update PLANTS")
    path.write_text(text.replace(fixed, bug), encoding="utf-8", newline="\n")


class PlantsTest(unittest.TestCase):
    def test_each_plant_is_in_the_code_once(self):
        for name, (rel, fixed, _bug) in PLANTS.items():
            with self.subTest(plant=name):
                self.assertEqual((ROOT / rel).read_text(encoding="utf-8").count(fixed), 1)
        self.assertEqual(set(PLANTS), set(SAYS))


@full_tier
class LoopTest(unittest.TestCase):
    def test_loop_plays_and_planted_bugs_fail_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp) / "base"
            scratch_copy(base)
            # the walker plays the mission bot, which lives with the tests
            shutil.copytree(ROOT / "tests" / "lib", base / "tests" / "lib")
            projects = [ROOT]
            for name in PLANTS:
                project = Path(tmp) / name
                shutil.copytree(base, project)
                plant(project, name)
                projects.append(project)
            with ThreadPoolExecutor(len(projects)) as pool:
                runs = list(pool.map(loop_walk, projects))
        code, log = runs[0]
        self.assertNotIn("loop: FAIL", log, log[-3000:])
        self.assertIn("loop: all ok", log, log[-3000:])
        self.assertEqual(code, 0, log[-3000:])
        for name, (code, log) in zip(PLANTS, runs[1:]):
            with self.subTest(plant=name):
                self.assertEqual(code, 1, log[-3000:])
                self.assertIn(SAYS[name], log, log[-3000:])


if __name__ == "__main__":
    unittest.main()
