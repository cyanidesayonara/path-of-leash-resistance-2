"""tools/pr_check.py catches each missing ladder rung and accepts a rung
skipped with a reason. Run: python -m unittest discover -s tests/tools"""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import pr_check  # noqa: E402
import scratch_git  # noqa: E402

CARD = (
    "## Play\n\nPlay: feel\n\n## Feel card\n\n1. Do: run at the lamppost. Expect: a clean stop.\n"
    "2. Do: slide along a facade. Expect: no sticking.\n"
    "3. (no game) Do: open the proof comment. Expect: the sheet shows.\n\n## Checklist\n\n- [ ] x\n"
)
FULL = CARD + (
    "\n## Ladder\n\n- Spec: docs/specs/rope.md\n- Proof: tools/drives/rope.json\n"
    "- Budget: high 2.1 ms, low 14.0 ms\n- Review: two findings, both fixed\n"
)
FEEL = (3, 5)
EXISTS = {"docs/specs/rope.md", "tools/drives/rope.json"}.__contains__


def run(body, changes):
    return pr_check.check(body, changes, FEEL, EXISTS)


class PrCheckTest(unittest.TestCase):
    def test_docs_only_needs_just_the_card(self):
        self.assertEqual(run(CARD, [("M", "docs/IDEAS.md")]), [])
        self.assertTrue(any("feel card: 0" in p for p in run("Play: feel\n", [("M", "docs/IDEAS.md")])))

    def test_play_none_needs_no_card_but_a_card_still_takes_its_shape(self):
        self.assertEqual(run("Play: none\n", [("M", "docs/IDEAS.md")]), [])
        self.assertTrue(any("feel card: 1" in p for p in run("Play: none\n\n## Feel card\n\n1. x\n", [])))

    def test_a_missing_play_line_is_named(self):
        self.assertTrue(any(p.startswith("play: no") for p in run(CARD.replace("Play: feel", ""), [])))
        commented = CARD.replace("Play: feel", "<!-- Play: feel -->")
        self.assertTrue(any(p.startswith("play: no") for p in run(commented, [])))

    def test_files_set_the_lowest_play_level(self):
        done = [("A", "tests/t.gd"), ("A", "changelog.d/x.md")]
        look = FULL.replace("Play: feel", "Play: look")
        none = FULL.replace("Play: feel", "Play: none")
        self.assertEqual(run(look, [("M", "world/lamp.gd"), *done]), [])
        self.assertIn("play: 'none' but world/lamp.gd", " ".join(run(none, [("M", "world/lamp.gd"), *done])))
        for felt in ("sim/rope.gd", "ui/map.gd", "data/missions/sol.json", "view/camera_rig.gd", "app/session.gd"):
            self.assertIn(f"play: 'look' but {felt}", " ".join(run(look, [("M", felt), *done])), felt)
        self.assertEqual(run(FULL.replace("Play: feel", "Play: choice"), [("M", "sim/rope.gd"), *done]), [])
        tooling = [("M", "app/drive.gd"), ("A", "app/drive_expect.gd"), ("M", "app/CLAUDE.md"), *done]
        self.assertFalse([p for p in run(none, tooling) if p.startswith("play:")])

    def test_a_lower_play_level_passes_with_a_reason(self):
        body = FULL.replace("Play: feel", "Play: look") + "\n- Skipped play: a comment in the rope code\n"
        self.assertEqual(run(body, [("M", "sim/rope.gd"), ("A", "tests/t.gd"), ("A", "changelog.d/x.md")]), [])

    def test_card_items_in_comments_do_not_count(self):
        body = "## Feel card\n\n<!-- 1. a\n2. b\n3. c -->\n1. real\n"
        self.assertTrue(any("feel card: 1" in p for p in run(body, [])))

    def test_a_full_feature_passes(self):
        changes = [("A", "sim/rope.gd"), ("M", "view/rope_view.gd"), ("A", "tests/scenario/test_rope.gd"),
                   ("A", "changelog.d/x.md")]
        self.assertEqual(run(FULL, changes), [])

    def test_each_missing_rung_is_named(self):
        changes = [("A", "sim/rope.gd"), ("M", "view/rope_view.gd")]
        got = " ".join(run(CARD, changes))
        for rung in ("tests:", "spec:", "proof:", "budget:", "review:", "changelog:"):
            self.assertIn(rung, got)

    def test_a_named_spec_or_drive_must_exist(self):
        body = FULL.replace("rope.md", "nope.md").replace("rope.json", "nope.json")
        changes = [("A", "sim/rope.gd"), ("M", "view/v.gd"), ("A", "tests/t.gd"), ("A", "changelog.d/x.md")]
        got = " ".join(run(body, changes))
        self.assertIn("spec:", got)
        self.assertIn("proof:", got)

    def test_skipped_with_a_reason_passes_but_bare_skipped_does_not(self):
        changes = [("M", "tools/check.py")]
        self.assertTrue(run(CARD, changes))
        self.assertEqual(run(CARD + "\n- Skipped tests: a comment fix\n", changes), [])
        self.assertTrue(run(CARD + "\n- Skipped tests:\n", changes))

    def test_budget_needs_a_number_in_ms(self):
        changes = [("M", "view/v.gd"), ("A", "tests/t.gd"), ("A", "changelog.d/x.md")]
        body = FULL.replace("- Budget: high 2.1 ms, low 14.0 ms", "- Budget: fine")
        self.assertTrue(any("budget:" in p for p in run(body, changes)))

    def test_the_unedited_template_does_not_pass(self):
        template = (pr_check.ROOT / ".github" / "pull_request_template.md").read_text(encoding="utf-8")
        changes = [("M", "view/v.gd"), ("A", "tests/t.gd"), ("A", "changelog.d/x.md")]
        got = " ".join(run(template, changes))
        for rung in ("play:", "feel card:", "proof:", "budget:", "review:"):
            self.assertIn(rung, got)

    def test_an_empty_review_or_skip_line_does_not_reach_the_next_line(self):
        changes = [("M", "sim/a.gd"), ("A", "tests/t.gd"), ("A", "changelog.d/x.md")]
        empty_review = CARD + "\n- Review:\n- Polish left: x\n"
        self.assertTrue(any("review:" in p for p in run(empty_review, changes)))
        self.assertTrue(run(CARD + "\n- Skipped tests:\n- next\n", [("M", "tools/check.py")]))

    def test_sub_bullets_and_fenced_lines_are_not_items(self):
        body = (
            "## Feel card\n\n1. one\n   - detail\n2. two\n"
            "```\n# not a heading\n3. not an item\n```\n3. three\n"
        )
        self.assertEqual(pr_check.feel_items(body), 3)

    def test_items_need_one_do_and_one_expect_and_stand_alone(self):
        def problems(item):
            return " ".join(pr_check.item_problems(f"## Feel card\n\n1. {item}\n"))
        self.assertEqual(problems("Do: run east. Expect: the camera follows."), "")
        self.assertIn("Do: <one action>", problems("Run east and check the camera."))
        self.assertIn("one Expect", problems("Do: run. Expect: a stop. Expect: a bark."))
        self.assertIn("another item", problems("Do: play item 4 again. Expect: same."))
        self.assertIn("characters", problems("Do: run. Expect: " + "x" * 250))

    def test_uncommitted_and_untracked_work_counts_as_changed(self):
        with tempfile.TemporaryDirectory() as tmp:
            repo = Path(tmp)
            who = ["-c", "user.name=t", "-c", "user.email=t@example.invalid"]
            (repo / "README.md").write_text("x\n", encoding="utf-8")
            scratch_git.run(repo, "init", "-q")
            scratch_git.run(repo, "add", "-A")
            scratch_git.run(repo, *who, "commit", "-qm", "base")
            base = scratch_git.run(repo, "rev-parse", "HEAD").strip()
            (repo / "world").mkdir()
            (repo / "world" / "lamp.gd").write_text("x\n", encoding="utf-8")
            (repo / "README.md").write_text("y\n", encoding="utf-8")
            changes = sorted(pr_check.changed_files(base, repo))
            self.assertEqual(changes, [("A", "world/lamp.gd"), ("M", "README.md")])
            self.assertTrue(any("budget" in p for p in run(CARD, changes)))

    def test_feel_range_reads_process(self):
        self.assertEqual(pr_check.feel_range(pr_check.ROOT), (3, 5))


if __name__ == "__main__":
    unittest.main()
