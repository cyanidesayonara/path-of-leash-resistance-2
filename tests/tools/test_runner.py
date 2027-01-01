"""The GDScript runner reports a planted failure and exits nonzero, and its
tiers split the files by their TIER constant."""

import os
import subprocess
import sys
import tempfile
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
    def test_fixture_reports_a_pass_a_failure_and_a_script_error(self):
        g = godot()
        if g is None:
            self.skipTest("no Godot binary")
        r = subprocess.run(
            [g, "--headless", "--path", ".", "-s", "tools/run_tests.gd", "--",
             "--dir=res://tests/fixtures/runner"],
            cwd=ROOT, capture_output=True, text=True, timeout=120,
        )
        self.assertNotEqual(r.returncode, 0, r.stdout)
        self.assertIn("1 passed, 2 failed", r.stdout)
        self.assertIn("planted failure", r.stdout)
        self.assertIn("script error: Out of bounds", r.stdout)


def run_tiers(*args: str) -> subprocess.CompletedProcess:
    g = godot()
    if g is None:
        raise unittest.SkipTest("no Godot binary")
    return subprocess.run(
        [g, "--headless", "--path", ".", "-s", "tools/run_tests.gd", "--",
         "--dir=res://tests/fixtures/tiers", *args],
        cwd=ROOT, capture_output=True, text=True, timeout=120,
    )


class TierTest(unittest.TestCase):
    def test_no_tier_runs_every_file(self):
        r = run_tiers()
        self.assertEqual(r.returncode, 0, r.stdout)
        self.assertIn("4 passed, 0 failed", r.stdout)

    def test_the_fast_tier_skips_a_file_marked_full(self):
        r = run_tiers("--tier=fast", "--filter=full")
        self.assertIn("0 passed, 0 failed", r.stdout)
        r = run_tiers("--tier=fast", "--filter=fast")
        self.assertIn("1 passed, 0 failed", r.stdout)

    def test_the_slow_tier_runs_only_files_marked_full(self):
        r = run_tiers("--tier=slow", "--filter=fast")
        self.assertIn("0 passed, 0 failed", r.stdout)
        r = run_tiers("--tier=slow", "--filter=full")
        self.assertIn("1 passed, 0 failed", r.stdout)

    def test_boss_fights_run_only_among_the_bouts(self):
        for tier, ran in (("fast", 0), ("slow", 0), ("bouts", 1)):
            r = run_tiers(f"--tier={tier}", "--filter=bouts")
            self.assertIn(f"{ran} passed, 0 failed", r.stdout, tier)

    def test_parts_deal_each_file_to_one_process(self):
        ran = [run_tiers(f"--part={k}/2") for k in (1, 2)]
        self.assertIn("2 passed, 0 failed", ran[0].stdout)
        self.assertIn("2 passed, 0 failed", ran[1].stdout)
        r = run_tiers("--part=3/2")
        self.assertNotEqual(r.returncode, 0, r.stdout)

    def test_what_is_timed_runs_with_nothing_beside_it(self):
        for tier, ran in (("fast", 0), ("slow", 0), ("bouts", 0), ("timed", 1)):
            r = run_tiers(f"--tier={tier}", "--filter=timed")
            self.assertIn(f"{ran} passed, 0 failed", r.stdout, tier)

    def test_run_tests_sh_finds_every_bout(self):
        """It starts them by a glob one folder deep; one deeper would never run."""
        marked = {p for p in (ROOT / "tests").rglob("test_*.gd")
                  if 'const TIER := "bouts"' in p.read_text(encoding="utf-8")
                  and "fixtures" not in p.parts}
        self.assertTrue(marked)
        self.assertEqual(marked - set((ROOT / "tests").glob("*/test_*.gd")), set())

    def test_an_unknown_tier_fails(self):
        r = run_tiers("--tier=quick")
        self.assertNotEqual(r.returncode, 0, r.stdout)
        self.assertIn("unknown --tier=quick", r.stdout)



PLANTED = """import unittest
from tiers import full_tier


class Planted(unittest.TestCase):
    def test_fast(self):
        pass

    @full_tier
    def test_full(self):
        pass
"""


class PythonTierTest(unittest.TestCase):
    """@full_tier (tests/tools/tiers.py) skips under run_tests.sh --fast."""

    def run_planted(self, tier: str) -> str:
        with tempfile.TemporaryDirectory() as d:
            (Path(d) / "test_planted.py").write_text(PLANTED, encoding="utf-8")
            env = dict(os.environ, POLR2_TIER=tier, PYTHONPATH=str(ROOT / "tests" / "tools"))
            r = subprocess.run([sys.executable, "-m", "unittest", "discover", "-s", d, "-v"],
                               capture_output=True, text=True, env=env, timeout=60)
            return r.stderr

    def test_fast_skips_a_full_tier_test(self):
        out = self.run_planted("fast")
        self.assertIn("test_full", out)
        self.assertIn("skipped", out)
        self.assertIn("OK (skipped=1)", out)

    def test_otherwise_it_runs(self):
        self.assertIn("Ran 2 tests", self.run_planted(""))
        self.assertNotIn("skipped", self.run_planted(""))



class RunTestsArgsTest(unittest.TestCase):
    """run_tests.sh refuses what it cannot run as asked, before it starts:
    `rope --fast` once ran the full tier with the filter rope."""

    def run_sh(self, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run(["bash", "tools/run_tests.sh", *args], cwd=ROOT,
                              capture_output=True, text=True, timeout=60)

    def test_an_unknown_option_stops_the_run(self):
        r = self.run_sh("--quick")
        self.assertEqual(r.returncode, 2, r.stdout)
        self.assertIn("unknown option --quick", r.stdout)

    def test_two_filters_stop_the_run(self):
        r = self.run_sh("rope", "whirl")
        self.assertEqual(r.returncode, 2, r.stdout)
        self.assertIn("one FILTER only", r.stdout)


if __name__ == "__main__":
    unittest.main()
