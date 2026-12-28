"""The overlay and key monkey (backlog T12, docs/specs/overlays.md): seeded
runs of tools/monkey.gd hold every invariant, in a playtest and in
standalone play; PR 65's and PR 69's bugs, planted back into a scratch copy
of the project, make it fail and say why. Needs Godot, as run_tests.sh
does. Run: python -m unittest discover -s tests/tools"""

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
from tiers import full_tier  # noqa: E402

# what a headless run of the game reads: code, data, the class cache and
# the imported resources scripts need (the tilt-shift shader, the models)
COPIED = ["app", "data", "sim", "tools", "ui", "view", "world", "project.godot"]
CACHE = ["global_script_class_cache.cfg", "uid_cache.bin"]
IMPORTED = "tilt_shift.glsl-"
PRESSES = 150
MISSION = "res://data/missions/first_walk.json"
# the seed the planted bugs run on: it reaches all three within PRESSES
# (seed 1 misses PR 65's in 150 presses; a monkey is a net, not a proof)
PLANTED_SEED = 2
# a bug planted back: the file, the text fixed, the text that was there
PLANTS = {
    "pr65_esc_on_the_map": (
        "ui/transit_map.gd",
        "\tif keycode == KEY_ESCAPE:\n\t\tvisible = false\n\t\treturn true",
        "\tif keycode == KEY_ESCAPE:\n\t\tvisible = false\n\t\treturn false",
    ),
    "pr69_esc_in_photo_mode": (
        "app/session_ui.gd",
        "sess.photo_mode.active and code in [KEY_ESCAPE, KEY_SPACE, KEY_ENTER]",
        "sess.photo_mode.active and code in [KEY_SPACE, KEY_ENTER]",
    ),
    "pr69_photo_mode_from_the_dog": (
        "app/session.gd",
        "photo_mode.enter_from_camera(camera, world.dogs[0].position + Vector3.UP * 0.6)",
        "photo_mode.enter(world.dogs[0].position + Vector3.UP * 0.6, camera.global_position)",
    ),
}
# what the monkey says when each planted bug bites
SAYS = {
    "pr65_esc_on_the_map": "Escape ended the walk with [map] open",
    "pr69_esc_in_photo_mode": "Escape ended the walk with [photo] open",
    "pr69_photo_mode_from_the_dog": "into [photo]",
}


# where the imported files are that a script cannot load without
PRELOADED = ("view/models", "world")


def monkey(project: Path, *args: str) -> tuple[int, str]:
    """Plays tools/monkey.gd in `project` with user:// in a throwaway folder."""
    with tempfile.TemporaryDirectory() as home:
        env = dict(os.environ, APPDATA=home, XDG_DATA_HOME=home)
        cmd = [godot(), "--headless", "--fixed-fps", "60", "--path", str(project),
               "-s", "tools/monkey.gd", "--", *args]
        run = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace",
                             timeout=400, env=env)
    return run.returncode, f"{run.stdout}\n{run.stderr}"


def scratch_copy(dest: Path) -> None:
    for name in COPIED:
        src = ROOT / name
        if src.is_dir():
            shutil.copytree(src, dest / name, ignore=shutil.ignore_patterns("__pycache__"))
        elif src.is_file():
            shutil.copy2(src, dest / name)
    (dest / ".godot" / "imported").mkdir(parents=True)
    for name in CACHE:
        shutil.copy2(ROOT / ".godot" / name, dest / ".godot" / name)
    # the tilt-shift shader, and what the scripts preload: without one of them
    # a script does not load, and a drive never gets to its quit
    loaded = [p.name.removesuffix(".import") for d in PRELOADED for p in (ROOT / d).rglob("*.import")]
    for name in [IMPORTED, *loaded]:
        for f in (ROOT / ".godot" / "imported").glob(name + "*"):
            shutil.copy2(f, dest / ".godot" / "imported" / f.name)


def plant(project: Path, name: str) -> None:
    rel, fixed, bug = PLANTS[name]
    path = project / rel
    text = path.read_text(encoding="utf-8")
    if text.count(fixed) != 1:
        raise AssertionError(f"{name}: the fixed text is not in {rel} once; update PLANTS")
    path.write_text(text.replace(fixed, bug), encoding="utf-8", newline="\n")


class PlantsTest(unittest.TestCase):
    def test_a_scratch_copy_has_what_the_scripts_preload(self):
        """Without it a script does not load, and a drive runs into its time limit."""
        named = re.compile(r'preload\("res://([^"]+)"\)')
        for d in ("app", "ui", "view", "world", "sim"):
            for script in (ROOT / d).rglob("*.gd"):
                for rel in named.findall(script.read_text(encoding="utf-8")):
                    if (ROOT / f"{rel}.import").is_file():
                        self.assertTrue(rel.startswith(PRELOADED), f"{script.name} preloads {rel}")

    def test_each_fix_is_in_the_code_once(self):
        for name, (rel, fixed, _bug) in PLANTS.items():
            with self.subTest(plant=name):
                self.assertEqual((ROOT / rel).read_text(encoding="utf-8").count(fixed), 1)
        self.assertEqual(set(PLANTS), set(SAYS))


@full_tier
class MonkeyTest(unittest.TestCase):
    def test_every_invariant_holds(self):
        # seed 2 unplanted too: the plants below fail on it for their own reason
        runs_of = [("playtest", 1), ("standalone", 1), ("playtest", PLANTED_SEED)]
        with ThreadPoolExecutor(len(runs_of)) as pool:
            runs = list(pool.map(
                lambda run: monkey(ROOT, f"--monkey-mode={run[0]}", f"--monkey-seed={run[1]}",
                                   f"--presses={PRESSES}", f"--mission={MISSION}"),
                runs_of))
        for (mode, seed), (code, log) in zip(runs_of, runs):
            with self.subTest(mode=mode, seed=seed):
                self.assertNotIn("monkey FAIL", log, log[-3000:])
                self.assertIn(f"monkey OK: {PRESSES} presses", log, log[-3000:])
                self.assertEqual(code, 0, log[-3000:])

    def test_planted_bugs_fail_it(self):
        with tempfile.TemporaryDirectory() as tmp:
            base = Path(tmp) / "base"
            scratch_copy(base)
            projects = []
            for name in PLANTS:
                project = Path(tmp) / name
                shutil.copytree(base, project)
                plant(project, name)
                projects.append(project)
            with ThreadPoolExecutor(len(projects)) as pool:
                runs = list(pool.map(
                    lambda project: monkey(project, f"--monkey-seed={PLANTED_SEED}", f"--presses={PRESSES}"),
                    projects))
            for name, (code, log) in zip(PLANTS, runs):
                with self.subTest(plant=name):
                    self.assertEqual(code, 1, log[-3000:])
                    self.assertIn(SAYS[name], log, log[-3000:])


if __name__ == "__main__":
    unittest.main()
