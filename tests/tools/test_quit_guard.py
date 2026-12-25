"""Quitting (app/quit_guard.gd): Godot 4.7 hangs for good when it quits with
low-priority jobs still queued, as the shaders it compiles in the background
are. The guard waits for them. The bare quit is kept as the planted bug: the
day it stops hanging, the engine is fixed and the guard can go. Needs Godot.
Run: python -m unittest discover -s tests/tools"""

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

QUIT = """extends SceneTree


func _initialize() -> void:
	for i in 24:
		WorkerThreadPool.add_task(OS.delay_msec.bind(40), false)
	if OS.get_cmdline_user_args().has("--guard"):
		var script: GDScript = load("res://quit_guard.gd")
		var guard: Node = script.new()
		root.add_child(guard)
	quit()
"""
LIMIT = 15  # s; the jobs themselves take one


def quits(project: Path, *args: str) -> bool:
    cmd = [godot(), "--headless", "--path", str(project), "-s", "quit.gd", "--", *args]
    try:
        subprocess.run(cmd, capture_output=True, timeout=LIMIT)
    except subprocess.TimeoutExpired:
        return False
    return True


@full_tier
class QuitGuardTest(unittest.TestCase):
    def test_a_quit_with_shaders_queued_hangs_and_the_guard_lets_it_out(self):
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp)
            (project / "project.godot").write_text("config_version=5\n", encoding="utf-8")
            (project / "quit.gd").write_text(QUIT, encoding="utf-8")
            shutil.copy2(ROOT / "app" / "quit_guard.gd", project / "quit_guard.gd")
            with ThreadPoolExecutor(2) as pool:
                bare = pool.submit(quits, project)
                guarded = pool.submit(quits, project, "--guard")
        self.assertTrue(guarded.result(), "the guard does not let the game quit")
        self.assertFalse(bare.result(), "Godot quits by itself now: QuitGuard can go")

    def test_the_game_has_the_guard_first(self):
        main = (ROOT / "app" / "main.gd").read_text(encoding="utf-8")
        ready = main.split("func _ready() -> void:\n", 1)[1]
        self.assertEqual(ready.split("\n", 1)[0].strip(), "add_child(QuitGuard.new())")


if __name__ == "__main__":
    unittest.main()
