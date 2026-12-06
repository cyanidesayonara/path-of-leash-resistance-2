"""tools/play.py reads feel cards the way PRs write them, and
tools/proof_comment.py says what changed. Run: python -m unittest discover -s tests/tools"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402
import proof_comment  # noqa: E402

BODY = """## What

Something.

## Feel card

<!-- 3-5 numbered things for Santtu to try by hand. -->

1. `godot/Godot_v4.7-stable_win64_console.exe --path . -- --players=2` and run
   both dogs into the lamppost: they stop cleanly.
2. Slide along the facades: no sticking.
3. Replay with `-- --replay=user://replays/last.plr2`: it matches.
- [ ] Add `--overlay=1 --players=2`: the colours line up.

## Checklist

- [ ] Tests pass
"""


class FeelCardTest(unittest.TestCase):
    def test_items_continuations_and_the_next_heading(self):
        items = play.feel_card(BODY)
        self.assertEqual(len(items), 4)
        self.assertIn("both dogs into the lamppost", items[0].text)
        self.assertFalse(any("Tests pass" in it.text for it in items))

    def test_game_options_come_from_backticks_only(self):
        items = play.feel_card(BODY)
        self.assertEqual(items[0].options, ["--players=2"])
        self.assertEqual(items[1].options, [])
        self.assertEqual(items[2].options, ["--replay=user://replays/last.plr2"])
        self.assertEqual(items[3].options, ["--overlay=1", "--players=2"])

    def test_no_card_and_empty_body(self):
        self.assertEqual(play.feel_card("## What\n\n1. not a card item\n"), [])
        self.assertEqual(play.feel_card(None), [])

    def test_summary(self):
        a, b = play.Item("a", result="pass"), play.Item("b", result="pass")
        self.assertEqual(play.summary([a, b]), "pass")
        b.result = "skip"
        self.assertEqual(play.summary([a, b]), "partial")
        b.result = "fail"
        self.assertEqual(play.summary([a, b]), "fail")
        self.assertEqual(play.summary([]), "partial")

    def test_results_markdown_escapes_pipes_and_points_at_replays(self):
        items = [play.Item("a | b", result="fail", note="jitter")]
        text = play.results_markdown("PR 3: x", "CI build of abc1234", items, "2026-12-06")
        self.assertTrue(text.startswith(play.PLAYTEST_MARKER))
        self.assertIn("a \\| b", text)
        self.assertIn("needs work", text)
        self.assertIn("out/playtest/", text)


class ProofCommentTest(unittest.TestCase):
    def test_body_says_what_changed_and_links_the_sheet(self):
        found = [
            ("street", [{"name": "01", "status": "same"}, {"name": "02", "status": "changed"}]),
            ("plaza", [{"name": "01", "status": "new"}]),
        ]
        text = proof_comment.body("o/r", 7, "a" * 40, "b" * 40, found)
        self.assertTrue(text.startswith(proof_comment.MARKER))
        self.assertIn("Changed: 02.", text)
        self.assertIn("No before run", text)
        self.assertIn("blob/pr-media/pr-7/aaaaaaa/street.jpg?raw=true", text)
        self.assertIn("python tools/play.py 7", text)

    def test_nothing_changed(self):
        text = proof_comment.body("o/r", 1, "a" * 40, "b" * 40, [("s", [{"name": "01", "status": "same"}])])
        self.assertIn("Nothing changed.", text)


if __name__ == "__main__":
    unittest.main()
