"""tools/laptop_run.py: the laptop runs the suite (backlog T16).
Run: python -m unittest discover -s tests/tools"""

import datetime
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import laptop_run  # noqa: E402


def pr(number, sha, login="owner", draft=False, fork=False):
    return {"number": number, "headRefOid": sha, "isDraft": draft, "isCrossRepository": fork,
            "author": {"login": login}}


BUDGET_MD = """# Budget: gracia_loop (high, 16.7 ms a frame)

| Spot | Frame ms mean / p95 | GPU ms mean / p95 | CPU render ms mean | Draw calls | Primitives | Lens ms mean / p95 | Verdict |
|---|---|---|---|---|---|---|---|
| sol | 3.10 / 4.20 | 2.00 / 2.50 | 0.40 | 120 | 90000 | - | ok |
| overview | 15.00 / 19.80 | 14.00 / 18.00 | 1.20 | 400 | 900000 | 0.10 / 0.20 | OVER |
"""


class TargetsTest(unittest.TestCase):
    def test_main_and_the_owners_own_open_prs_run(self):
        prs = [pr(7, "b" * 40), pr(5, "a" * 40)]
        got = laptop_run.targets("owner", "m" * 40, prs, {})
        self.assertEqual([t.name for t in got], ["main", "pr-5", "pr-7"])
        self.assertEqual(got[1].ref, "pull/5/head")
        self.assertEqual(got[1].pr, 5)

    def test_a_strangers_fork_or_draft_never_runs(self):
        prs = [pr(1, "a" * 40, login="stranger"), pr(2, "b" * 40, fork=True), pr(3, "c" * 40, draft=True)]
        got = laptop_run.targets("owner", "m" * 40, prs, {})
        self.assertEqual([t.name for t in got], ["main"])

    def test_again_runs_every_head(self):
        state = {"m" * 40: {"result": "ok"}}
        got = laptop_run.targets("owner", "m" * 40, [], state, again=True)
        self.assertEqual([t.name for t in got], ["main"])

    def test_a_head_that_ran_already_does_not_run_again(self):
        state = {"m" * 40: {"result": "ok"}, "a" * 40: {"result": "the full tier"}}
        got = laptop_run.targets("owner", "m" * 40, [pr(5, "a" * 40), pr(6, "b" * 40)], state)
        self.assertEqual([t.name for t in got], ["pr-6"])


class ReportTest(unittest.TestCase):
    def test_the_first_failing_line_is_named(self):
        log = "ok   checks\nFAIL uids\n     tests/x.gd: no uid\nFAILED\n"
        self.assertEqual(laptop_run.first_failure(log), "FAIL uids")
        self.assertEqual(laptop_run.first_failure("SCRIPT ERROR: Parse Error: x\n"), "SCRIPT ERROR: Parse Error: x")
        self.assertEqual(laptop_run.first_failure("one\nlast words\n"), "last words")
        self.assertEqual(laptop_run.first_failure(""), "no output")

    def test_only_spots_over_budget_are_named(self):
        self.assertEqual(laptop_run.budget_over(BUDGET_MD), ["overview OVER (frame p95 19.80 ms)"])
        self.assertEqual(laptop_run.budget_over(BUDGET_MD.replace("OVER", "ok")), [])

    def test_a_budget_that_measured_nothing_fails(self):
        headless = BUDGET_MD.split("| sol")[0] + "| (headless run: no rendering, nothing measured) | | | | | | | |\n"
        self.assertEqual(laptop_run.budget_over(headless), ["nothing measured"])

    def test_a_posted_line_names_no_local_path_and_breaks_no_code_span(self):
        got = laptop_run.scrub("C:\\Users\\someone\\p\\x.gd: bad `@you`", ["C:\\Users\\someone"])
        self.assertEqual(got, "<local>\\p\\x.gd: bad '@you'")

    def test_a_failure_is_one_line(self):
        t = laptop_run.Target("pr-5", "pull/5/head", "abcdef1234" + "0" * 30, 5)
        line = laptop_run.comment(t, "the full tier", "FAIL uids", Path("pr-5-abcdef1-x.log"))
        self.assertEqual(line.count("\n"), 0)
        self.assertIn("abcdef1", line)
        self.assertIn("the full tier failed", line)


class StepAsideTest(unittest.TestCase):
    def test_a_running_godot_means_busy(self):
        self.assertTrue(laptop_run.busy("Godot_v4.7-stable_win64.exe   1234 Console  1  500,000 K"))
        self.assertFalse(laptop_run.busy("python.exe  4321 Console  1  50,000 K"))

    def test_the_game_itself_counts_as_busy(self):
        self.assertTrue(laptop_run.busy("PathOfLeashResistance2.exe   99 Console  1  400,000 K"))

    def test_a_live_lock_holds_and_a_dead_or_old_one_does_not(self):
        with tempfile.TemporaryDirectory() as d:
            lock = Path(d) / "lock"
            self.assertTrue(laptop_run.take_lock(lock, lambda pid: True))
            self.assertFalse(laptop_run.take_lock(lock, lambda pid: True), "a live run holds it")
            self.assertTrue(laptop_run.take_lock(lock, lambda pid: False), "a dead run's lock is taken over")
            old = laptop_run.LOCK_HOURS * 3600 + 1
            self.assertTrue(laptop_run.lock_stale("123", old, lambda pid: True))
            self.assertTrue(laptop_run.lock_stale("junk", 0, lambda pid: True))

    def test_the_task_starts_on_idle_on_mains_and_lets_the_run_stop_itself(self):
        xml = laptop_run.task_xml("C:/py/pythonw.exe", Path("C:/p/tools/laptop_run.py"))
        self.assertIn("<IdleTrigger>", xml)
        self.assertIn("<StopOnIdleEnd>false</StopOnIdleEnd>", xml)
        self.assertIn("<DisallowStartIfOnBatteries>true</DisallowStartIfOnBatteries>", xml)
        self.assertIn("--post --idle", xml)
        self.assertIn("/XML", laptop_run.schedule_command(Path("task.xml")))

    def test_the_tree_is_beside_the_project_not_in_it(self):
        self.assertNotIn(laptop_run.ROOT, laptop_run.TREE.parents)


if __name__ == "__main__":
    unittest.main()
