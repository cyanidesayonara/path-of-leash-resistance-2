"""tools/play_queue.py: one list of everything awaiting a playtest (backlog
T3). Run: python -m unittest discover -s tests/tools"""

import sys
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402
import play_queue  # noqa: E402


def pr(number, title, labels=(), draft=False, head="b"):
    return {"number": number, "title": title, "labels": [{"name": n} for n in labels], "isDraft": draft,
            "headRefName": head}


CARD_COMMIT = """Tune the yank

Why it changes.

Feel card:

1. Do: hold back. Expect: the yank eases in. `--players=2`
2. Do: let go. Expect: full reel.
"""


class QueueTest(unittest.TestCase):
    def test_prs_take_their_state_from_labels(self):
        got = play_queue.from_prs([pr(1, "a"), pr(2, "b", ["playtested"]), pr(3, "c", ["needs-work"])])
        self.assertEqual([e.state for e in got], ["to play", "playtested", "needs work"])
        self.assertEqual(got[0].name, "PR 1")

    def test_a_branch_card_comes_from_its_newest_commit_with_one(self):
        body = play_queue.branch_card(["Docs only", CARD_COMMIT, "## Feel card\n\n1. Do: old. Expect: old."])
        items = play.feel_card(body)
        self.assertEqual(len(items), 2)
        self.assertEqual(items[0].options, ["--players=2"])
        self.assertEqual(play_queue.branch_card(["No card here", "Nor here"]), "")

    def test_branches_skip_main_other_sessions_open_prs_and_empty_ones(self):
        branches = [
            ("main", ["x"]),
            ("claude/sharp-pasteur", ["x"]),
            ("tune/whirl", ["x"]),
            ("merged/already", []),
            ("tools/queue", [CARD_COMMIT]),
        ]
        got = play_queue.from_branches(branches, {"tune/whirl"})
        self.assertEqual([e.key for e in got], ["tools/queue"])
        self.assertEqual(got[0].title, "Tune the yank")
        self.assertTrue(got[0].card)

    def test_order_to_play_first_drafts_last_prs_before_branches(self):
        entries = play_queue.ordered(
            play_queue.from_prs([pr(5, "done", ["playtested"]), pr(6, "draft", draft=True), pr(7, "fail", ["needs-work"])])
            + play_queue.from_branches([("local", ["Subject"])], set())
            + play_queue.from_prs([pr(8, "new")])
        )
        self.assertEqual([e.name for e in entries], ["PR 8", "local", "PR 7", "PR 5", "PR 6"])

    def test_enter_takes_the_next_unplayed_and_a_position_picks(self):
        entries = play_queue.ordered(play_queue.from_prs([pr(8, "new"), pr(9, "newer")])
                                     + play_queue.from_branches([("local", ["Subject"])], set()))
        self.assertEqual(play_queue.pick(entries, "").name, "PR 8")
        entries[0].result = "pass"
        self.assertEqual(play_queue.pick(entries, "").name, "PR 9")
        self.assertEqual(play_queue.pick(entries, " 3 ").name, "local")
        self.assertIsNone(play_queue.pick(entries, "4"))
        self.assertIsNone(play_queue.pick(entries, "q"))
        for e in entries:
            e.result = "pass"
        self.assertIsNone(play_queue.pick(entries, ""), "all played: Enter quits")

    def test_the_listing_says_where_each_plays_from_and_what_was_played(self):
        entries = play_queue.ordered(play_queue.from_prs([pr(8, "Whirl")])
                                     + play_queue.from_branches([("local", ["Subject"])], set()))
        entries[0].result = "fail"
        text = play_queue.listing(entries)
        self.assertIn("PR 8  Whirl  [to play; CI build]  played now: fail", text)
        self.assertIn("local  Subject  [to play; from source, no feel card: free play]", text)

    def test_one_sitting_plays_one_after_another_until_quit(self):
        prs = [pr(8, "Whirl")]
        branches = [("tools/queue", [CARD_COMMIT])]
        with mock.patch.object(play_queue, "open_prs", return_value=prs), \
                mock.patch.object(play_queue, "local_branches", return_value=branches), \
                mock.patch.object(play, "play_pr", return_value="pass") as one_pr, \
                mock.patch.object(play, "play_branch", return_value="fail") as one_branch, \
                mock.patch("builtins.input", side_effect=["", "", "q"]), \
                mock.patch("builtins.print") as shown:
            self.assertEqual(play_queue.run(), 0)
        one_pr.assert_called_once_with(8, console=False)
        self.assertEqual(one_branch.call_args.args[0], "tools/queue")
        self.assertTrue(play.feel_card(one_branch.call_args.args[2]))
        last = shown.call_args_list[-1].args[0]
        self.assertIn("played now: pass", last)
        self.assertIn("played now: fail", last)

    def test_an_empty_queue_says_so(self):
        with mock.patch.object(play_queue, "open_prs", return_value=[]), \
                mock.patch.object(play_queue, "local_branches", return_value=[]), \
                mock.patch("builtins.print") as shown:
            self.assertEqual(play_queue.run(), 0)
        self.assertIn("Nothing awaits a playtest", shown.call_args.args[0])

    def test_no_pr_number_opens_the_queue(self):
        with mock.patch.object(play_queue, "run", return_value=0) as queue:
            self.assertEqual(play.main([]), 0)
        queue.assert_called_once_with(False)


if __name__ == "__main__":
    unittest.main()
