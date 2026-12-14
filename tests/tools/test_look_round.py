"""tools/look_round.py: the weekly look round (docs/PROCESS.md, Playtesting
by risk; backlog T10). Run: python -m unittest discover -s tests/tools"""

import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import look_round  # noqa: E402
import play  # noqa: E402

CARD = "## Feel card\n\n1. Do: walk Placa del Sol. Expect: grime on the facades.\n" \
       "2. Do: zoom out. Expect: the lamps read as Gracia's.\n"


def pr(number, labels=("look",), merged="2026-12-14T10:00:00Z", body=CARD, title="Lamps"):
    return {"number": number, "title": title, "body": body, "labels": [{"name": n} for n in labels],
            "headRefOid": f"{number:040d}", "mergedAt": merged}


class LookRoundTest(unittest.TestCase):
    def test_pending_is_merged_look_not_yet_played_oldest_first(self):
        prs = [pr(12), pr(9), pr(10, labels=("look", "playtested")), pr(11, labels=("look", "needs-work")),
               pr(13, labels=()), pr(14, merged=None)]
        self.assertEqual([p["number"] for p in look_round.pending(prs)], [9, 12])

    def test_items_carry_their_pull_request(self):
        items = look_round.round_items([pr(9), pr(12, body="no card")])
        self.assertEqual([it.source for it in items], ["PR 9", "PR 9"])
        self.assertEqual(len(look_round.of_pr(items, 9)), 2)
        self.assertEqual(look_round.of_pr(items, 12), [])

    def test_listing_counts_items_and_names_a_missing_card(self):
        text = look_round.listing([pr(9), pr(12, body="")])
        self.assertIn("PR 9  Lamps  [2 items]", text)
        self.assertIn("PR 12  Lamps  [no feel card: not played]", text)

    def test_a_bug_says_what_failed_and_where_the_replay_is(self):
        it = play.Item("Do: zoom out. Expect: the lamps read.", source="PR 9", result="fail", note="tiny")
        self.assertEqual(look_round.bug_title(it), "Look round: the lamps read")
        body = look_round.bug_body(it, "look-round-20261214-1200")
        for want in ("PR 9", "zoom out", "tiny", "out/playtest/look-round-20261214-1200/", "AGENTS.md"):
            self.assertIn(want, body)

    def test_nothing_pending_plays_nothing(self):
        with mock.patch.object(look_round, "merged_looks", return_value=[pr(9, labels=("look", "playtested"))]), \
                mock.patch.object(play, "play_card") as walk, mock.patch("builtins.print"):
            self.assertEqual(look_round.run(), 0)
        walk.assert_not_called()

    def test_a_round_plays_every_card_on_main_then_posts_each_and_opens_bugs(self):
        prs = [pr(9), pr(12, title="Grime")]

        def walk(items, game, title, build, folder, console, free):
            for it in items:
                it.result = "pass"
            items[2].result, items[2].note = "fail", "too clean"

        calls = []

        def fake_gh(*args):
            calls.append(args)
            return "https://example.invalid/issues/1\n" if args[:2] == ("issue", "create") else ""

        with tempfile.TemporaryDirectory() as tmp, \
                mock.patch.object(look_round, "merged_looks", return_value=prs), \
                mock.patch.object(look_round, "offer_sheets"), \
                mock.patch.object(play, "OUT", Path(tmp)), mock.patch.object(play, "ROOT", Path(tmp)), \
                mock.patch.object(play, "source_tree", return_value=Path(tmp) / "tree") as tree, \
                mock.patch.object(look_round.subprocess, "run"), \
                mock.patch.object(play, "play_card", side_effect=walk) as played, \
                mock.patch.object(play, "yes", return_value=True), \
                mock.patch.object(play, "gh", side_effect=fake_gh), \
                mock.patch("builtins.print"):
            self.assertEqual(look_round.run(), 0)
        tree.assert_called_once_with("origin/main", "src-main")
        self.assertEqual(len(played.call_args.args[0]), 4)
        comments = [c for c in calls if c[:2] == ("pr", "comment")]
        self.assertEqual([c[2] for c in comments], ["9", "12"])
        labels = {c[2]: c[4] for c in calls if c[:2] == ("pr", "edit")}
        self.assertEqual(labels, {"9": "playtested", "12": "needs-work"})
        bugs = [c for c in calls if c[:2] == ("issue", "create")]
        self.assertEqual(len(bugs), 1)
        self.assertIn("missing-check", bugs[0])
        self.assertIn("PR 12", bugs[0][5])


if __name__ == "__main__":
    unittest.main()
