"""The mission bots (backlog T13, tests/lib/mission_bot.gd): every mission
played by its bot, with a seed of noise in her input, meets every goal for
three stars; every mission's phone breaks when she sets out to break it,
and on the plaza lap by a hard fall; every item of every barri's Llista
(docs/specs/llista.md) but its combo is met by the same bot. PR 44's unbreakable phone (a hard fall
needing 3 m/s, out of reach of any fling), planted back into a scratch copy
of the project, fails the fall run. Needs Godot, as run_tests.sh does.
Run: python -m unittest discover -s tests/tools"""

import json
import os
import re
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

MISSIONS = sorted(p.stem for p in (ROOT / "data" / "missions").glob("*.json"))
LISTS = sorted(p.stem for p in (ROOT / "data" / "llista").glob("*.json"))
# the noise the full tier plays every mission with; the tool plays more
NOISY_SEED = 1
# dogs whose bodies differ (sim/dog_kind.gd), on the walks a slow one failed
KINDS = ("bulldog", "chihuahua", "galgo", "gos", "podenco", "ratonero", "corgi", "bichon")
KIND_MISSIONS = ("gotic_far", "park_guell_far", "volta_de_gracia")
# the mission whose break run must end in a hard fall (tools/mission_bots.gd FLINGS)
FALL_MISSION = "plaza_lap"
# PR 44: the fall once needed 3 m/s, which no fling from a plaza pole reached
PR44_PLANT = (
    "sim/human_autopilot.gd",
    "const HARD_FALL_SPEED := 1.2",
    "const HARD_FALL_SPEED := 3.0",
)
# one Godot process a core, at most 12: Godot runs a headless sim on one
WORKERS = max(1, min(12, os.cpu_count() or 2))
# CI's pull request job sets this: the bots take about 5 minutes on 12
# processes, too long for its 15-minute limit; ci.yml's mission-bots job runs
# them weekly, on a tag and by hand
SKIP_ON_CI = os.environ.get("POLR2_SKIP_BOTS") == "1"


def bots(project: Path, *args: str) -> tuple[int, str]:
    """Plays tools/mission_bots.gd in `project` with user:// in a throwaway folder."""
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, APPDATA=home, XDG_DATA_HOME=home)
        cmd = [godot(), "--headless", "--path", str(project), "-s", "tools/mission_bots.gd", "--", *args]
        run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=900, env=env)
    return run.returncode, f"{run.stdout}\n{run.stderr}"


def planted(dest: Path) -> Path:
    scratch_copy(dest)
    # the bot lives in tests/lib, which scratch_copy leaves out
    shutil.copytree(ROOT / "tests" / "lib", dest / "tests" / "lib")
    path, fixed, bug = PR44_PLANT
    f = dest / path
    text = f.read_text(encoding="utf-8")
    assert text.count(fixed) == 1, f"{path} no longer has {fixed!r}"
    f.write_text(text.replace(fixed, bug), encoding="utf-8", newline="\n")
    return dest


class PlantTest(unittest.TestCase):
    def test_the_planted_text_is_still_the_fix(self):
        path, fixed, _ = PR44_PLANT
        self.assertEqual((ROOT / path).read_text(encoding="utf-8").count(fixed), 1)

    def test_every_mission_is_found(self):
        self.assertIn(FALL_MISSION, MISSIONS)
        self.assertGreaterEqual(len(MISSIONS), 11)


@full_tier
@unittest.skipIf(SKIP_ON_CI, "CI's pull request job: ci.yml mission-bots plays them")
class MissionBotsTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        jobs = {}
        with ThreadPoolExecutor(max_workers=WORKERS) as pool:
            for m in MISSIONS:
                jobs[("goals", m)] = pool.submit(bots, ROOT, f"--mission={m}", f"--seeds={NOISY_SEED}")
                jobs[("break", m)] = pool.submit(bots, ROOT, f"--mission={m}", "--seeds=0", "--break")
            for k in KINDS:
                for m in KIND_MISSIONS:
                    jobs[(k, m)] = pool.submit(
                        bots, ROOT, f"--mission={m}", f"--seeds={NOISY_SEED}", f"--dog={k}")
            for l in LISTS:
                jobs[("llista", l)] = pool.submit(bots, ROOT, "--llista", f"--mission={l}", "--seeds=0")
            scratch = planted(Path(cls.tmp.name) / "pr44")
            jobs[("pr44", FALL_MISSION)] = pool.submit(
                bots, scratch, f"--mission={FALL_MISSION}", "--seeds=0", "--break")
            cls.runs = {k: f.result() for k, f in jobs.items()}

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def test_every_goal_of_every_mission_is_met(self):
        for m in MISSIONS:
            with self.subTest(mission=m):
                code, out = self.runs[("goals", m)]
                self.assertEqual(code, 0, out[-1500:])
                self.assertIn("3 stars", out)

    def test_every_kind_of_dog_finishes_the_long_walks(self):
        for k in KINDS:
            for m in KIND_MISSIONS:
                with self.subTest(dog=k, mission=m):
                    code, out = self.runs[(k, m)]
                    self.assertEqual(code, 0, out[-1500:])
                    self.assertIn("3 stars", out)

    def test_every_dog_that_differs_is_played(self):
        text = (ROOT / "sim" / "dog_kind.gd").read_text(encoding="utf-8")
        self.assertEqual(tuple(re.findall(r'^\t"(\w+)": \{', text, re.M)), KINDS)

    def test_every_llista_item_is_met(self):
        for l in LISTS:
            with self.subTest(llista=l):
                code, out = self.runs[("llista", l)]
                self.assertEqual(code, 0, out[-1500:])

    def test_every_mission_phone_breaks(self):
        for m in MISSIONS:
            with self.subTest(mission=m):
                code, out = self.runs[("break", m)]
                self.assertEqual(code, 0, out[-1500:])
                lessons = json.loads((ROOT / "data" / "missions" / f"{m}.json").read_text(encoding="utf-8")).get("lessons")
                self.assertIn("phone whole" if lessons else "phone broken", out)

    def test_the_plaza_phone_breaks_by_a_hard_fall(self):
        _, out = self.runs[("break", FALL_MISSION)]
        self.assertRegex(out, r"fling falls [1-9]")

    def test_pr44_unbreakable_phone_planted_back_fails_the_fall_run(self):
        code, out = self.runs[("pr44", FALL_MISSION)]
        self.assertEqual(code, 1, out[-1500:])
        self.assertRegex(out, r"fling falls 0\b")


if __name__ == "__main__":
    unittest.main()
