"""The GDScript runner reports a planted failure and exits nonzero."""

import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def godot() -> str | None:
    r = subprocess.run(["bash", "tools/godot.sh"], cwd=ROOT, capture_output=True, text=True)
    g = r.stdout.strip()
    if not g:
        return None
    return g if Path(g).is_absolute() else str(ROOT / g)


class RunnerTest(unittest.TestCase):
    def test_fixture_reports_one_pass_one_fail(self):
        g = godot()
        if g is None:
            self.skipTest("no Godot binary")
        r = subprocess.run(
            [g, "--headless", "--path", ".", "-s", "tools/run_tests.gd", "--",
             "--dir=res://tests/fixtures/runner"],
            cwd=ROOT, capture_output=True, text=True, timeout=120,
        )
        self.assertNotEqual(r.returncode, 0, r.stdout)
        self.assertIn("1 passed, 1 failed", r.stdout)
        self.assertIn("planted failure", r.stdout)


if __name__ == "__main__":
    unittest.main()
