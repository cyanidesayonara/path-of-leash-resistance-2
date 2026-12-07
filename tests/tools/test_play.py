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

    def test_sub_bullets_join_their_item_and_fences_are_skipped(self):
        body = "## Feel card\n\n1. one `--players=2`\n   - detail\n```\n# x\n2. no\n```\n2. two\n"
        items = play.feel_card(body)
        self.assertEqual([it.text.split()[0] for it in items], ["one", "two"])
        self.assertIn("detail", items[0].text)

    def test_only_allowed_options_pass_and_backslashes_survive(self):
        text = r"`--players=2 --out=C:\x --save-replay=y --layout=res://a\b.json --drive=d`"
        self.assertEqual(play.options(text), ["--players=2", r"--layout=res://a\b.json"])

    def test_no_card_and_empty_body(self):
        self.assertEqual(play.feel_card("## What\n\n1. not a card item\n"), [])
        self.assertEqual(play.feel_card(None), [])

    def test_do_expect_and_no_game(self):
        it = play.Item("Do: run into the lamppost `--players=2`. Expect: a clean stop.")
        self.assertEqual(it.do, "run into the lamppost")
        self.assertEqual(play.Item("Do: run `python tools/play.py`. Expect: x").do, "run `python tools/play.py`")
        self.assertEqual(it.expect, "a clean stop")
        self.assertFalse(it.no_game)
        off = play.Item("(no game) Do: open the proof comment. Expect: the sheet shows inline.")
        self.assertTrue(off.no_game)
        self.assertEqual(off.do, "open the proof comment")
        old = play.Item("Slide along the facades: no sticking.")
        self.assertEqual((old.do, old.expect), ("Slide along the facades: no sticking", ""))

    def test_card_text_says_what_to_do_see_and_press(self):
        it = play.Item("Do: run east. Expect: the camera follows. `--players=2`", options=["--players=2"])
        text = play.card_text("PR 3: x", 2, 4, it)
        self.assertIn("Item 2 of 4", text)
        self.assertIn("Expect: the camera follows", text)
        self.assertIn("Starts with: --players=2", text)
        self.assertIn(play.CONTROLS, text)
        self.assertNotIn(play.CONTROLS, play.card_text("t", 1, 1, play.Item("(no game) Do: a. Expect: b.")))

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


    def test_cached_exe_still_fetches_missing_sheets(self):
        import json
        import tempfile
        from unittest import mock

        root = Path(tempfile.mkdtemp())
        dest = root / "play" / "pr-5-abcdef1"
        dest.mkdir(parents=True)
        (dest / play.EXE).write_bytes(b"exe")
        calls = []

        def fake_gh(*args):
            calls.append(args)
            if args[:2] == ("run", "list"):
                return json.dumps([{"databaseId": 42, "status": "completed", "conclusion": "success"}])
            if args[:2] == ("run", "download") and play.SHEETS in args:
                sheets = dest / "sheets"
                sheets.mkdir(exist_ok=True)
                (sheets / "rope.jpg").write_bytes(b"jpg")
            return ""

        with mock.patch.object(play, "OUT", root), mock.patch.object(play, "gh", side_effect=fake_gh):
            got = play.ci_build(5, "abcdef1234567")
        self.assertEqual(got, dest / play.EXE)
        self.assertTrue(any(play.SHEETS in c for c in calls))
        self.assertFalse(any(play.ARTIFACT in c for c in calls))


class ProofCommentTest(unittest.TestCase):
    def test_body_says_what_changed_and_points_at_the_sheets(self):
        found = [
            ("street", [{"name": "01", "status": "same"}, {"name": "02", "status": "changed"}]),
            ("plaza", [{"name": "01", "status": "new"}]),
        ]
        text = proof_comment.body("o/r", 7, "a" * 40, "b" * 40, found, "99")
        self.assertTrue(text.startswith(proof_comment.MARKER))
        self.assertIn("changed: 02.", text)
        self.assertIn("no before run", text)
        self.assertIn("actions/runs/99", text)
        self.assertIn("python tools/play.py 7", text)
        self.assertIn("`polr2://pr/7`", text)
        self.assertNotIn("![", text, "no images in comments")
        self.assertNotIn("pr-media", text)

    def test_sheets_become_small_jpegs(self):
        import tempfile
        from PIL import Image
        root = Path(tempfile.mkdtemp())
        (root / "proof" / "street").mkdir(parents=True)
        Image.new("RGB", (3200, 900)).save(root / "proof" / "street" / "sheet.png")
        proof_comment.write_sheets(root / "proof", [("street", [])], root / "sheets")
        with Image.open(root / "sheets" / "street.jpg") as out:
            self.assertEqual(out.width, proof_comment.SHEET_WIDTH)
            self.assertEqual(out.height, 450)

    def test_nothing_changed(self):
        text = proof_comment.body("o/r", 1, "a" * 40, "b" * 40, [("s", [{"name": "01", "status": "same"}])])
        self.assertIn("nothing changed.", text)


if __name__ == "__main__":
    unittest.main()
