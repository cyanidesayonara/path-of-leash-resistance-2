"""tools/play.py hands a feel card to the game and takes its results back
(docs/specs/playtest.md); a build without the in-game playtest falls back
to the terminal walk. Run: python -m unittest discover -s tests/tools"""

import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402


def items():
    return [
        play.Item("Do: run round the bench `--players=2 --overlay=1`. Expect: it lies on top.", ["--players=2", "--overlay=1"]),
        play.Item("(no game) Do: read the comment. Expect: it names the link."),
        play.Item("free play"),
    ]


class CardJsonTest(unittest.TestCase):
    def test_the_card_the_game_reads(self):
        card = json.loads(play.card_json(items(), "PR 7: bars", "CI build of c1040a1"))
        self.assertEqual(card["title"], "PR 7: bars")
        self.assertEqual(card["build"], "CI build of c1040a1")
        first, second, third = card["items"]
        self.assertEqual(first, {"do": "run round the bench", "expect": "it lies on top", "no_game": False,
                                 "options": ["--players=2", "--overlay=1"]})
        self.assertTrue(second["no_game"])
        self.assertEqual(second["do"], "read the comment")
        self.assertEqual(third["expect"], "")


class ResultsTest(unittest.TestCase):
    def test_results_fold_into_the_items(self):
        its = items()
        ok = play.take_results(its, json.dumps({"items": [
            {"result": "pass", "note": "nice", "replay": "item-1.plr2"},
            {"result": "fail", "note": "it does not", "replay": ""},
            {"result": "", "note": "", "replay": ""},
        ]}))
        self.assertTrue(ok)
        self.assertEqual([(it.result, it.note) for it in its], [("pass", "nice"), ("fail", "it does not"), ("", "")])

    def test_flags_fold_into_their_items_and_free_play(self):
        its = items()
        flag = {"replay": "item-2-flag-1.plr2", "tick": 3000, "seconds": 25.0, "from": 5.0, "note": "spun"}
        free: list[dict] = []
        ok = play.take_results(its, json.dumps({"items": [
            {"result": "pass", "note": "", "replay": ""},
            {"result": "fail", "note": "x", "replay": "", "flags": [
                flag, {"note": "no replay named"}, 3, dict(flag, **{"from": None}), dict(flag, seconds="25"),
                dict(flag, note=7), dict(flag, seconds=True)]},
            {"result": "", "note": "", "replay": "", "flags": "nonsense"},
        ], "free_flags": [dict(flag, replay="free-flag-1.plr2")]}), free)
        self.assertTrue(ok)
        self.assertEqual([len(it.flags) for it in its], [0, 1, 0], "malformed flags are dropped")
        self.assertEqual(its[1].flags[0]["note"], "spun")
        self.assertEqual([f["replay"] for f in free], ["free-flag-1.plr2"])
        text = play.results_markdown("PR 3: x", "source", its, "2026-12-09", free)
        self.assertIn("### Flagged moments", text)
        self.assertIn("| 2 | 0:25 (from 0:05) | spun | item-2-flag-1.plr2 |", text)
        self.assertIn("| free play | 0:25 (from 0:05) | spun | free-flag-1.plr2 |", text)
        self.assertIn("--flag", text)
        self.assertNotIn("Flagged moments", play.results_markdown("PR 3: x", "source", items(), "2026-12-09"))

    def test_a_flag_alone_is_saved(self):
        (play.ROOT / "out").mkdir(exist_ok=True)
        with tempfile.TemporaryDirectory(dir=play.ROOT / "out") as tmp, mock.patch("sys.stdout"):
            folder = Path(tmp)
            free = [{"replay": "free-flag-1.plr2", "tick": 120, "seconds": 1.0, "from": 0.0, "note": "look"}]
            self.assertEqual(play.finish([play.Item("free play")], "This checkout", "source", folder, None, free),
                             "partial")
            self.assertIn("free-flag-1.plr2", (folder / "results.md").read_text(encoding="utf-8"))
            self.assertEqual(json.loads((folder / "free_flags.json").read_text(encoding="utf-8")), free)
            self.assertEqual(play.finish([play.Item("free play")], "t", "source", folder / "none", None, []), "")

    def test_a_replay_name_cannot_break_the_table(self):
        it = play.Item("x", result="pass", flags=[{"replay": "a|b.plr2", "seconds": 1, "from": 0, "note": "c|d"}])
        self.assertIn("| c/d | a/b.plr2 |", play.results_markdown("t", "b", [it], "2026-12-09"))

    def test_flags_alone_are_posted_without_touching_the_label(self):
        (play.ROOT / "out").mkdir(exist_ok=True)
        free = [{"replay": "free-flag-1.plr2", "tick": 120, "seconds": 1.0, "from": 0.0, "note": "look"}]
        with tempfile.TemporaryDirectory(dir=play.ROOT / "out") as tmp, mock.patch("sys.stdout"),                 mock.patch.object(play, "yes", return_value=True), mock.patch.object(play, "gh") as gh:
            play.finish([play.Item("free play")], "PR 9: x", "source", Path(tmp), 9, free)
        calls = [c.args for c in gh.call_args_list]
        self.assertEqual(len(calls), 1, calls)
        self.assertEqual(calls[0][:3], ("pr", "comment", "9"))

    def test_an_old_build_without_flags_still_reads(self):
        its = items()
        free = [{"replay": "stale.plr2", "seconds": 1}]
        self.assertTrue(play.take_results(its, json.dumps({"items": [{"result": "pass"}, {}, {}]}), free))
        self.assertEqual((its[0].flags, free), ([], []))

    def test_bad_results_change_nothing(self):
        for text in ("", "[]", '{"items": 3}', '{"items": [{"result": "pass"}]}'):
            its = items()
            self.assertFalse(play.take_results(its, text), text)
            self.assertTrue(all(it.result == "" for it in its), text)
        its = items()
        self.assertTrue(play.take_results(its, '{"items": [{"result": "maybe"}, {}, {"result": "skip"}]}'))
        self.assertEqual([it.result for it in its], ["", "", "skip"], "unknown results are ignored")

    def test_card_paths_stay_in_the_game_folders(self):
        text = "Do: x. `--replay=user://a.plr2 --layout=//host/share/x.json --replay=C:/x.plr2 --players=2`"
        self.assertEqual(play.options(text), ["--replay=user://a.plr2", "--players=2"])


class PlayCardTest(unittest.TestCase):
    def test_an_old_build_gets_the_terminal_walk(self):
        folder = Path(tempfile.mkdtemp())
        with mock.patch.object(play, "plays_in_game", return_value=False), \
                mock.patch.object(play, "walk_in_game") as in_game, mock.patch.object(play, "walk") as terminal:
            play.play_card(items(), ["game"], "t", "b", folder)
        in_game.assert_not_called()
        terminal.assert_called_once()

    def test_a_new_build_walks_in_the_game(self):
        folder = Path(tempfile.mkdtemp())

        def all_played(its, *args):
            for it in its:
                it.result = "pass"
            return True

        with mock.patch.object(play, "plays_in_game", return_value=True), \
                mock.patch.object(play, "walk_in_game", side_effect=all_played) as in_game, \
                mock.patch.object(play, "walk") as terminal:
            play.play_card(items(), ["game"], "t", "b", folder)
        in_game.assert_called_once()
        terminal.assert_not_called()

    def test_unplayed_items_after_the_game_play_in_the_terminal(self):
        folder = Path(tempfile.mkdtemp())
        its = items()

        def partly(its_, *args):
            its_[0].result = "pass"
            return True

        with mock.patch.object(play, "plays_in_game", return_value=True), \
                mock.patch.object(play, "walk_in_game", side_effect=partly), \
                mock.patch.object(play, "walk") as terminal, mock.patch("builtins.print"), \
                mock.patch("builtins.input", return_value="y"):
            play.play_card(its, ["game"], "t", "b", folder)
        terminal.assert_called_once()

    def test_the_probe_cannot_overwrite_the_last_replay(self):
        with mock.patch.object(play.subprocess, "run") as run:
            play.plays_in_game(["old.exe"], Path(tempfile.mkdtemp()))
        cmd = run.call_args.args[0]
        self.assertTrue(any(a.startswith("--replay=") and a.endswith("no-such-replay.plr2") for a in cmd),
                        "an old build quits on a missing replay before it records")

    def test_no_results_from_the_game_never_fall_back_silently(self):
        # Found in playtest: the game closed early, the terminal walk took
        # over, and its items (Esc, the verdict line) could not be done there.
        for reply, walked in (("", False), ("n", False), ("y", True)):
            with mock.patch.object(play, "plays_in_game", return_value=True), \
                    mock.patch.object(play, "walk_in_game", return_value=False), \
                    mock.patch.object(play, "walk") as terminal, mock.patch("builtins.print"), \
                    mock.patch("builtins.input", return_value=reply) as asked:
                play.play_card(items(), ["game"], "t", "b", Path(tempfile.mkdtemp()))
            asked.assert_called_once()
            self.assertEqual(terminal.called, walked, f"reply {reply!r}")

    def test_console_skips_the_game(self):
        with mock.patch.object(play, "plays_in_game") as asked, mock.patch.object(play, "walk") as terminal:
            play.play_card(items(), ["game"], "t", "b", Path(tempfile.mkdtemp()), console=True)
        asked.assert_not_called()
        terminal.assert_called_once()

    def test_the_game_is_started_once_with_the_card(self):
        folder = Path(tempfile.mkdtemp())
        its = items()

        def game(cmd, **kwargs):
            card = Path(next(a for a in cmd if a.startswith("--playtest=")).split("=", 1)[1])
            out = Path(next(a for a in cmd if a.startswith("--playtest-out=")).split("=", 1)[1])
            n = len(json.loads(card.read_text(encoding="utf-8"))["items"])
            (out / "verdicts.json").write_text(json.dumps({"items": [{"result": "pass"}] * n}), encoding="utf-8")

        with mock.patch.object(play.subprocess, "run", side_effect=game) as run, \
                mock.patch.object(play, "user_dir", return_value=folder / "none"), mock.patch("builtins.print"):
            self.assertTrue(play.walk_in_game(its, ["game.exe"], "t", "b", folder))
        run.assert_called_once()
        self.assertEqual([it.result for it in its], ["pass"] * 3)


if __name__ == "__main__":
    unittest.main()
