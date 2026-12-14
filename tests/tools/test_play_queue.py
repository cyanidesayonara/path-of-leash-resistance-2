"""tools/play_queue.py: one list of everything awaiting a playtest (backlog
T3). Run: python -m unittest discover -s tests/tools"""

import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import play  # noqa: E402
import play_queue  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
import scratch_git  # noqa: E402
from tiers import full_tier  # noqa: E402


def pr(number, title, labels=(), draft=False, head="b", state="OPEN", body=""):
    return {"number": number, "title": title, "labels": [{"name": n} for n in labels], "isDraft": draft,
            "headRefName": head, "state": state, "body": body}


CARD_COMMIT = """Tune the yank

Why it changes.

Feel card:

1. Do: hold back. Expect: the yank eases in. `--players=2`
2. Do: let go. Expect: full reel.
"""


class QueueTest(unittest.TestCase):
    def test_look_and_none_are_left_out_and_counted(self):
        prs = [pr(8, "Whirl", body="Play: feel\n"), pr(9, "Lamps", labels=("look",)),
               pr(10, "Grime", body="## Play\n\nPlay: look\n"), pr(11, "Docs", body="- Play: none\n"),
               pr(12, "Old", body="no play line")]
        branches = [("art/x", ["Play: look\n\nFeel card:\n\n1. Do: a. Expect: b.", "older"]),
                    ("rope/y", ["Tune it"])]
        entries, left = play_queue.split(play_queue.ordered(
            play_queue.from_prs(prs) + play_queue.from_branches(branches, set())))
        self.assertEqual([e.name for e in entries], ["PR 8", "PR 12", "rope/y"])
        self.assertEqual(sorted(e.name for e in left), ["PR 10", "PR 11", "PR 9", "art/x"])
        line = play_queue.left_out_line(left)
        self.assertIn("3 look and 1 none", line)
        self.assertIn("--look-round", line)
        self.assertEqual(play_queue.left_out_line([]), "")

    def test_a_commented_play_line_is_no_level(self):
        self.assertEqual(play_queue.level_of(set(), "<!-- Play: look -->"), "")

    def test_a_sitting_with_only_look_changes_says_so(self):
        with mock.patch.object(play_queue, "all_prs", return_value=[pr(9, "Lamps", labels=("look",))]), \
                mock.patch.object(play_queue, "local_branches", return_value=[]), \
                mock.patch("builtins.print") as shown:
            self.assertEqual(play_queue.run(), 0)
        said = " ".join(c.args[0] for c in shown.call_args_list)
        self.assertIn("Nothing awaits", said)
        self.assertIn("1 look", said)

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

    def test_a_branch_is_titled_by_its_first_commit(self):
        got = play_queue.from_branches([("b", ["Review fixes", "Add the queue"])], set())
        self.assertEqual(got[0].title, "Add the queue")

    def test_order_to_play_first_drafts_last_prs_before_branches(self):
        entries = play_queue.ordered(
            play_queue.from_prs([pr(5, "done", ["playtested"]), pr(6, "draft", draft=True), pr(7, "fail", ["needs-work"])])
            + play_queue.from_branches([("local", ["Subject"])], set())
            + play_queue.from_prs([pr(8, "new")])
        )
        self.assertEqual([e.name for e in entries], ["PR 8", "local", "PR 7", "PR 5", "PR 6"])

    def test_the_oldest_pull_request_is_next_up(self):
        # gh lists the newest first
        entries = play_queue.ordered(play_queue.from_prs([pr(14, "newer"), pr(13, "older"), pr(9, "oldest")]))
        self.assertEqual([e.name for e in entries], ["PR 9", "PR 13", "PR 14"])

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
        with mock.patch.object(play_queue, "all_prs", return_value=prs), \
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

    def test_merged_and_closed_heads_stay_out(self):
        prs = [pr(8, "open", head="a"), pr(5, "merged", head="b", state="MERGED"), pr(4, "shut", head="c", state="CLOSED")]
        branches = [("a", ["x"]), ("b", ["x"]), ("c", ["x"]), ("d", ["x"])]
        with mock.patch.object(play_queue, "all_prs", return_value=prs), \
                mock.patch.object(play_queue, "local_branches", return_value=branches):
            self.assertEqual([e.name for e in play_queue.gather()], ["PR 8", "d"])

    def test_offline_the_local_branches_still_list(self):
        failing = mock.Mock(side_effect=subprocess.CalledProcessError(1, "gh"))
        with mock.patch.object(play_queue, "all_prs", failing), \
                mock.patch.object(play_queue, "local_branches", return_value=[("d", ["x"])]), \
                mock.patch("builtins.print") as shown:
            self.assertEqual([e.name for e in play_queue.gather()], ["d"])
        self.assertIn("GitHub unreachable", shown.call_args.args[0])

    def test_a_failed_play_is_marked_and_the_sitting_goes_on(self):
        prs = [pr(8, "first"), pr(9, "second")]
        with mock.patch.object(play_queue, "all_prs", return_value=prs), \
                mock.patch.object(play_queue, "local_branches", return_value=[]), \
                mock.patch.object(play, "play_pr", side_effect=[SystemExit("No Godot"), "pass"]) as one_pr, \
                mock.patch("builtins.input", side_effect=["", "", "q"]), \
                mock.patch("builtins.print") as shown:
            self.assertEqual(play_queue.run(), 0)
        self.assertEqual([c.args[0] for c in one_pr.call_args_list], [8, 9])
        last = shown.call_args_list[-1].args[0]
        self.assertIn("PR 8  first  [to play; CI build]  played now: error", last)
        self.assertIn("played now: pass", last)

    def test_a_declined_play_reads_skipped(self):
        with mock.patch.object(play, "play_pr", return_value=""):
            self.assertEqual(play_queue.play_one(play_queue.from_prs([pr(8, "a")])[0], False), "skipped")

    def test_an_empty_queue_says_so(self):
        with mock.patch.object(play_queue, "all_prs", return_value=[]), \
                mock.patch.object(play_queue, "local_branches", return_value=[]), \
                mock.patch("builtins.print") as shown:
            self.assertEqual(play_queue.run(), 0)
        self.assertIn("Nothing awaits a playtest", shown.call_args.args[0])

    def test_no_pr_number_opens_the_queue(self):
        with mock.patch.object(play_queue, "run", return_value=0) as queue:
            self.assertEqual(play.main([]), 0)
        queue.assert_called_once_with(False)


class PlayPathTest(unittest.TestCase):
    def test_a_number_and_its_flags_reach_play_pr(self):
        for argv, want in [(["3"], (3, False, False)), (["3", "--source"], (3, True, False)),
                           (["3", "--console"], (3, False, True))]:
            with mock.patch.object(play, "play_pr", return_value="pass") as one:
                self.assertEqual(play.main(argv), 0)
            self.assertEqual(one.call_args.args, want, argv)

    def test_declining_source_plays_nothing(self):
        info = '{"number": 3, "title": "t", "body": "", "headRefOid": "abcdef1234"}'
        with mock.patch.object(play, "gh", return_value=info), \
                mock.patch.object(play, "ci_build", return_value=None), \
                mock.patch.object(play, "yes", return_value=False), \
                mock.patch.object(play, "source_tree") as tree, mock.patch("builtins.print"):
            self.assertEqual(play.play_pr(3), "")
        tree.assert_not_called()


def git(repo, *args, input=None):
    return scratch_git.run(repo, *args, input=input)


@full_tier
class BranchesInARepoTest(unittest.TestCase):
    """local_branches and play_branch against a real repository."""

    def setUp(self):
        self.repo = Path(tempfile.mkdtemp())
        git(self.repo, "init", "-q", "-b", "main")
        git(self.repo, "config", "user.email", "t@example.com")
        git(self.repo, "config", "user.name", "T")
        git(self.repo, "commit", "-q", "--allow-empty", "-m", "base")
        git(self.repo, "switch", "-q", "-c", "tools/queue")
        git(self.repo, "commit", "-q", "--allow-empty", "-m", "Add the queue\n\nWhy.\n\nMore why.")
        git(self.repo, "commit", "-q", "--allow-empty", "-F", "-", input=CARD_COMMIT)
        git(self.repo, "switch", "-q", "-c", "claude/session", "main")
        git(self.repo, "commit", "-q", "--allow-empty", "-m", "theirs")
        git(self.repo, "switch", "-q", "main")
        self.root = mock.patch.object(play, "ROOT", self.repo)
        self.root.start()

    def tearDown(self):
        self.root.stop()

    def test_branches_with_slashes_and_multi_paragraph_messages(self):
        got = dict(play_queue.local_branches())  # no origin: counted from main
        self.assertEqual(list(got), ["tools/queue"])
        self.assertEqual(len(got["tools/queue"]), 2)
        self.assertTrue(got["tools/queue"][0].startswith("Tune the yank"))
        self.assertIn("More why.", got["tools/queue"][1])
        entry = play_queue.from_branches(list(got.items()), set())[0]
        self.assertEqual(entry.title, "Add the queue")
        self.assertEqual(len(play.feel_card(entry.card)), 2)

    def test_a_branch_whose_remote_was_deleted_after_its_merge_stays_out(self):
        remote = Path(tempfile.mkdtemp()) / "remote.git"
        git(remote.parent, "init", "-q", "--bare", str(remote))
        git(self.repo, "remote", "add", "origin", str(remote))
        git(self.repo, "push", "-q", "origin", "main", "tools/queue")
        git(self.repo, "branch", "-q", "--set-upstream-to=origin/tools/queue", "tools/queue")
        self.assertEqual([n for n, _ in play_queue.local_branches()], ["tools/queue"])
        git(self.repo, "push", "-q", "origin", "--delete", "tools/queue")
        self.assertEqual(play_queue.local_branches(), [], "upstream gone: merged and deleted")

    def test_play_branch_names_its_folders_without_slashes(self):
        head = git(self.repo, "rev-parse", "tools/queue").strip()
        with mock.patch.object(play, "source_tree", return_value=self.repo) as tree, \
                mock.patch.object(play, "play_card") as card, \
                mock.patch.object(play, "finish", return_value="pass") as done, mock.patch("builtins.print"):
            self.assertEqual(play.play_branch("tools/queue", "Add the queue", CARD_COMMIT.replace(
                "Feel card:", "## Feel card")), "pass")
        self.assertEqual(tree.call_args.args, (head, "src-branch-tools-queue"))
        folder = card.call_args.args[4]
        self.assertTrue(folder.name.startswith(f"branch-tools-queue-{head[:7]}-"), folder.name)
        self.assertIsNone(done.call_args.args[4], "nothing to post a branch on")


if __name__ == "__main__":
    unittest.main()
