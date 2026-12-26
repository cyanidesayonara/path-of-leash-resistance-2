"""tools/play.py reads feel cards the way PRs write them, and
tools/proof_comment.py says what changed. Run: python -m unittest discover -s tests/tools"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402
import proof_comment  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
import scratch_git  # noqa: E402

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

    def test_the_look_options_pass(self):
        text = "`--lens=full --gi=sdfgi --outline=1 --view=overview --rendering-method=mobile`"
        self.assertEqual(play.options(text), ["--lens=full", "--gi=sdfgi", "--outline=1", "--view=overview"])

    def test_a_boss_fight_can_start_at_a_part(self):
        text = "`--mission=res://data/bosses/el_drac.json --part=2`"
        self.assertEqual(play.options(text), ["--mission=res://data/bosses/el_drac.json", "--part=2"])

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


class EnterTest(unittest.TestCase):
    """A playtest runs on Enter: every prompt has a default (Santtu, 2026-12-07)."""

    def test_answers(self):
        self.assertEqual(play.answer(""), ("pass", ""))
        self.assertEqual(play.answer("  "), ("pass", ""))
        self.assertEqual(play.answer("p"), ("pass", ""))
        self.assertEqual(play.answer("F"), ("fail", ""))
        self.assertEqual(play.answer("f rope went through the bench"), ("fail", "rope went through the bench"))
        self.assertEqual(play.answer("s no pad here"), ("skip", "no pad here"))
        self.assertEqual(play.answer("r"), ("retry", ""))
        self.assertEqual(play.answer("p felt great"), ("pass", "felt great"))
        self.assertEqual(play.answer("felt great"), ("note", "felt great"))
        self.assertEqual(play.answer("esc did nothing"), ("note", "esc did nothing"))
        self.assertEqual(play.answer("r", retry=False), ("", ""))

    def test_yes_takes_the_default_on_enter(self):
        from unittest import mock
        with mock.patch("builtins.input", return_value=""):
            self.assertTrue(play.yes("Post?"))
            self.assertFalse(play.yes("Sheets?", default=False))
        with mock.patch("builtins.input", return_value="n"):
            self.assertFalse(play.yes("Post?"))

    def test_a_whole_card_on_enter_alone(self):
        import tempfile
        from unittest import mock
        items = [play.Item("Do: a. Expect: b."), play.Item("(no game) Do: c. Expect: d."), play.Item("Do: e.")]
        prompts = []

        def enter(prompt=""):
            prompts.append(prompt)
            return ""

        with mock.patch("builtins.input", side_effect=enter), mock.patch.object(play, "launch") as launch,                 mock.patch("builtins.print"):
            play.walk(items, ["game"], "PR 1", "build", Path(tempfile.mkdtemp()))
        self.assertEqual([it.result for it in items], ["pass", "pass", "pass"])
        self.assertEqual(launch.call_count, 2, "the no-game item starts nothing")
        self.assertEqual(len(prompts), 7, "one Enter to start each item, one to pass it, one to finish")

    def test_a_failure_asks_what_felt_wrong(self):
        import tempfile
        from unittest import mock
        items = [play.Item("Do: a. Expect: b.")]
        with mock.patch("builtins.input", side_effect=["", "f", "jitter at the pole", ""]),                 mock.patch.object(play, "launch"), mock.patch("builtins.print"):
            play.walk(items, ["game"], "PR 1", "build", Path(tempfile.mkdtemp()))
        self.assertEqual((items[0].result, items[0].note), ("fail", "jitter at the pole"))

    def test_a_note_alone_asks_pass_or_fail_and_enter_does_not_pass(self):
        import tempfile
        from unittest import mock
        items = [play.Item("Do: a. Expect: b."), play.Item("Do: c.")]
        answers = ["", "esc did nothing", "", "fine, it was the layout", "f", "", "nice and tight", "pass", ""]
        with mock.patch("builtins.input", side_effect=answers), mock.patch.object(play, "launch"), \
                mock.patch("builtins.print"):
            play.walk(items, ["game"], "PR 1", "build", Path(tempfile.mkdtemp()))
        self.assertEqual([(it.result, it.note) for it in items],
                         [("fail", "esc did nothing"), ("pass", "nice and tight")])

    def test_a_worktree_finds_godot_in_the_main_checkout(self):
        # Found in playtest: run from a worktree, play.py crashed looking for godot/.
        import os
        import tempfile
        from unittest import mock
        main = Path(tempfile.mkdtemp()) / "main"
        main.mkdir()
        scratch_git.run(main, "init", "-q")
        scratch_git.run(main, "-c", "user.name=t", "-c", "user.email=t@t", "commit", "-q", "--allow-empty", "-m", "x")
        tree = main.parent / "tree"
        scratch_git.run(main, "worktree", "add", "-q", "--detach", str(tree))
        (main / "godot").mkdir()
        (main / "godot" / play.EDITOR_NAME).write_bytes(b"")
        env = {k: v for k, v in os.environ.items() if k != "GODOT"}
        with mock.patch.dict(os.environ, env, clear=True):
            self.assertEqual(play.find_editor(tree).resolve(), (main / "godot" / play.EDITOR_NAME).resolve())
            self.assertEqual(play.find_editor(main), main / "godot" / play.EDITOR_NAME)
        with mock.patch.dict(os.environ, {"GODOT": "C:/g/Godot_v4.7-stable_win64_console.exe"}):
            self.assertEqual(play.find_editor(tree).name, play.EDITOR_NAME, "the window build, not the console")
        with mock.patch.object(play, "EDITOR", tree / "none.exe"):
            with self.assertRaises(SystemExit) as stop:
                play.need_editor()
            self.assertIn("set GODOT", str(stop.exception))

    def test_only_a_letter_or_the_word_answers_a_note(self):
        # Found in review: a first-letter match read "fine" as a fail.
        for text, want in (("p", "pass"), (" F ", "fail"), ("skip", "skip"), ("r", "retry"),
                           ("", ""), ("fine", ""), ("fine, it was the layout", ""), ("pretty broken", ""),
                           ("ok", "")):
            self.assertEqual(play.note_result(text), want, repr(text))
        self.assertEqual(play.note_result("r", retry=False), "")


class AtHeadTest(unittest.TestCase):
    """A "(no game)" item runs in this checkout, not the build: PR 26's
    playtest ran main's rope test and failed a change that held."""

    def setUp(self):
        import shutil
        import tempfile
        from unittest import mock
        self.repo = Path(tempfile.mkdtemp()) / "Nykänen repo"
        self.addCleanup(shutil.rmtree, self.repo.parent, ignore_errors=True)
        self.repo.mkdir()

        def git(*args):
            return scratch_git.run(self.repo, "-c", "user.name=t", "-c", "user.email=t@t", *args).strip()
        git("init", "-q", "-b", "main")
        git("commit", "-q", "--allow-empty", "-m", "main")
        git("switch", "-q", "-c", "pr")
        git("commit", "-q", "--allow-empty", "-m", "the pull request")
        self.head = git("rev-parse", "HEAD")
        git("switch", "-q", "main")
        self.git = git
        patch = mock.patch.object(play, "ROOT", self.repo)
        patch.start()
        self.addCleanup(patch.stop)
        self.items = [play.Item("(no game) Do: run the tests. Expect: ALL OK."), play.Item("Do: play. Expect: fun.")]

    def answer(self, yes):
        from unittest import mock
        return mock.patch.object(play, "yes", return_value=yes)

    def test_a_card_without_no_game_items_asks_nothing(self):
        with self.answer(True) as asked:
            self.assertEqual(play.at_head([play.Item("Do: play.")], self.head, ""), ("", ""))
        asked.assert_not_called()

    def test_at_the_head_already_asks_nothing(self):
        self.git("switch", "-q", "pr")
        with self.answer(True) as asked:
            self.assertEqual(play.at_head(self.items, self.head, ""), ("", ""))
        asked.assert_not_called()

    def test_switching_runs_them_at_the_head_and_comes_back(self):
        with self.answer(True):
            mark, back = play.at_head(self.items, self.head, "")
        self.assertEqual((mark, back), ("", "main"))
        self.assertEqual(self.git("rev-parse", "HEAD"), self.head)
        play.go_back(back)
        self.assertEqual(self.git("branch", "--show-current"), "main")

    def test_declining_marks_where_they_really_ran(self):
        with self.answer(False):
            mark, back = play.at_head(self.items, self.head, "")
        self.assertEqual(back, "")
        self.assertIn("checkout on main at", mark)
        self.assertIn(f"not {self.head[:7]}", mark)
        self.items[0].result, self.items[0].note = "fail", "rope budget"
        self.items[1].result = "pass"
        play.marked(self.items, mark)
        self.assertEqual(self.items[0].note, f"({mark}) rope budget")
        self.assertEqual(self.items[1].note, "", "an in-game item ran the build")

    def test_local_changes_go_in_the_mark(self):
        (self.repo / "runner.sh").write_text("a\n", encoding="utf-8")
        self.git("add", "runner.sh")
        self.git("commit", "-q", "-m", "runner")
        self.git("switch", "-q", "pr")
        self.git("merge", "-q", "main")
        head = self.git("rev-parse", "HEAD")
        (self.repo / "runner.sh").write_text("edited\n", encoding="utf-8")
        mark, back = play.at_head(self.items, head, "")
        self.assertEqual((mark, back), (f"checkout at {head[:7]} with local changes", ""))
        self.git("switch", "-q", "main")
        with self.answer(True):
            mark, back = play.at_head(self.items, head, "")
        self.assertEqual((mark, back), (f"checkout at {head[:7]} with local changes", "main"))
        self.assertEqual(self.git("rev-parse", "HEAD"), head)
        self.assertEqual((self.repo / "runner.sh").read_text(encoding="utf-8"), "edited\n", "the edit is kept")

    def test_a_detached_start_goes_back_to_its_commit(self):
        start = self.git("rev-parse", "HEAD")
        self.git("switch", "-q", "--detach", start)
        with self.answer(True):
            mark, back = play.at_head(self.items, self.head, "")
        self.assertEqual((mark, back), ("", start))
        play.go_back(back)
        self.assertEqual(self.git("rev-parse", "HEAD"), start)
        self.assertEqual(self.git("branch", "--show-current"), "")

    def test_a_switch_that_fails_says_so_and_marks(self):
        start = self.git("rev-parse", "HEAD")
        with self.answer(True):
            mark, back = play.at_head(self.items, "0" * 40, "")
        self.assertEqual(back, "")
        self.assertIn("not 0000000", mark)
        self.assertEqual(self.git("rev-parse", "HEAD"), start)
        self.assertEqual(self.git("branch", "--show-current"), "main")


if __name__ == "__main__":
    unittest.main()
