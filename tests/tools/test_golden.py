"""tools/golden.py keeps a replay as a golden with its pin and blesses it
again only with a reason. Godot is replaced by a fake runner that plays
"today's sim" from a dict. Run: python -m unittest discover -s tests/tools"""

import io
import json
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import golden  # noqa: E402
import replay_to_test as rt  # noqa: E402
from test_replay_to_test import replay_bytes  # noqa: E402

sys.path.insert(0, str(Path(__file__).resolve().parent))
import scratch_git  # noqa: E402

PAIR = {"whirls": 2, "flings": 2, "yanks": 1, "dog_held": 3.45, "seconds": 10.0}


class Today:
    """What the fake runner plays: hashes, numbers, and the case's own
    failures (an unmet expectation, a breach)."""

    def __init__(self) -> None:
        self.hashes = {"600": "a" * 64, "1200": "b" * 64}
        self.pairs = [dict(PAIR)]
        self.case_failures: list[str] = []
        self.platform = "Windows"
        self.played: list[dict] = []

    def run_cases(self, folder: Path, case: str = "", golden_mode: bool = False) -> list[dict]:
        doc = json.loads((folder / f"{case}.json").read_text(encoding="utf-8"))
        self.played.append(doc)
        line = {"case": case, "pairs": [dict(p) for p in self.pairs], "hashes": dict(self.hashes),
                "platform": self.platform, "case_failures": list(self.case_failures), "file_problems": [],
                "drifts_at": -1, "failures": list(self.case_failures)}
        if "pin" in doc:
            line["failures"] += golden.changes(doc, line)
        else:
            line["file_problems"] = ["no pin"]
        return [line]


class GoldenTest(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.today = Today()
        for patch in [
            mock.patch.object(golden, "GOLDENS", self.root / "goldens"),
            mock.patch.object(golden, "SCRATCH", self.root / "scratch"),
            mock.patch.object(golden, "commit", lambda: "abc1234"),
            mock.patch.object(rt, "run_cases",
                              lambda folder, case="", golden=False: self.today.run_cases(folder, case, golden)),
            mock.patch("sys.stdout", new_callable=io.StringIO),
        ]:
            patch.start()
            self.addCleanup(patch.stop)
        self.replay = self.root / "moment.plr2"
        self.replay.write_bytes(replay_bytes(players=1))

    def add(self, *extra: str) -> int:
        return golden.main(["add", str(self.replay), "--name", "whirl-off-post", "--moment", "it whirls",
                            *extra])

    def doc(self) -> dict:
        return json.loads((self.root / "goldens" / "whirl-off-post.json").read_text(encoding="utf-8"))


class AddTest(GoldenTest):
    def test_add_pins_today_and_holds_the_counts(self) -> None:
        self.assertEqual(self.add(), 0)
        doc = self.doc()
        self.assertEqual(doc["expect"], ["whirls/0 == 2", "flings/0 == 2", "yanks/0 == 1"])
        self.assertEqual(doc["pin"], {"platform": "Windows", "hashes": self.today.hashes,
                                      "numbers": self.today.pairs})
        self.assertEqual(len(doc["blessings"]), 1)
        bless = doc["blessings"][0]
        self.assertEqual((bless["reason"], bless["commit"], bless["platform"], bless["final"]),
                         ("added: it whirls", "abc1234", "Windows", "b" * 64))
        self.assertTrue((self.root / "goldens" / "whirl-off-post.plr2").is_file())
        self.assertEqual(len(self.today.played), 2, "played once to pin, once as the golden it writes")

    def test_a_flagged_moment_becomes_a_golden(self) -> None:
        folder = self.root / "pr-21-abc1234-20261209-1200"
        folder.mkdir()
        flag = {"replay": "item-2-flag-1.plr2", "tick": 600, "seconds": 5.0, "from": 0.0, "note": "it spun"}
        (folder / "results.json").write_text(json.dumps([
            {"text": "Do: one.", "result": "pass", "note": ""},
            {"text": "Do: two.", "result": "pass", "note": "", "flags": [flag]},
        ]), encoding="utf-8")
        (folder / "item-2.plr2").write_bytes(replay_bytes(players=1, ticks=9))
        (folder / "item-2-flag-1.plr2").write_bytes(replay_bytes(players=1, ticks=4))
        self.assertEqual(golden.main(["add", str(folder), "2", "--flag", "1", "--name", "spin",
                                      "--moment", "it spun"]), 0)
        doc = json.loads((self.root / "goldens" / "spin.json").read_text(encoding="utf-8"))
        self.assertEqual(doc["recorded"]["ticks"], 4, "the flag's replay, not the try's")
        self.assertEqual(doc["source"]["flag"], flag)
        self.assertEqual(doc["source"]["pr"], "21")
        for bad in (["2", "--flag", "2"], ["2", "--flag", "0"]):  # no such flag; flags count from 1
            with self.assertRaises(SystemExit):
                golden.main(["add", str(folder), *bad, "--name", "spin2", "--moment", "x"])
        (folder / "item-1-flag-1.plr2").write_bytes(replay_bytes(players=1, ticks=4))
        with self.assertRaises(SystemExit):  # the file is there, but results.json lists no such flag
            golden.main(["add", str(folder), "1", "--flag", "1", "--name", "spin3", "--moment", "x"])
        with self.assertRaises(SystemExit):  # a file is played as it is
            golden.main(["add", str(folder / "item-2-flag-1.plr2"), "--flag", "1", "--name", "spin4",
                         "--moment", "x"])
        self.assertFalse(any((self.root / "goldens" / f"spin{n}.json").exists() for n in (2, 3, 4)))

    def test_expect_replaces_the_counts(self) -> None:
        self.add("--expect", "dog_held <= 4")
        self.assertEqual(self.doc()["expect"], ["dog_held <= 4"])

    def test_a_golden_needs_a_name_and_a_moment(self) -> None:
        for args in (["--name", "Whirl Off", "--moment", "x"], ["--name", "ok", "--moment", "  "]):
            with self.assertRaises(SystemExit):
                golden.main(["add", str(self.replay), *args])
        self.assertFalse((self.root / "goldens").exists())

    def test_an_existing_golden_is_replaced_only_with_force(self) -> None:
        self.add()
        with self.assertRaises(SystemExit):
            self.add()
        self.assertEqual(self.add("--force"), 0)

    def test_a_moment_with_no_events_needs_its_own_expectation(self) -> None:
        self.today.pairs = [{"whirls": 0, "flings": 0, "yanks": 0, "dog_held": 0.1}]
        with self.assertRaises(SystemExit):
            self.add()
        self.assertEqual(self.add("--expect", "dog_held <= 0.3"), 0)

    def test_a_golden_that_fails_today_is_not_written(self) -> None:
        self.today.case_failures = ["pair 0: whirls is 2.0, expected == 3"]
        with self.assertRaises(SystemExit):
            self.add("--expect", "whirls == 3")
        self.assertFalse((self.root / "goldens" / "whirl-off-post.json").exists())


class BlessTest(GoldenTest):
    def setUp(self) -> None:
        super().setUp()
        self.add()
        self.before = self.doc()

    def test_nothing_moved_writes_nothing(self) -> None:
        self.assertEqual(golden.main(["bless", "whirl-off-post", "--reason", "why not"]), 0)
        self.assertEqual(self.doc(), self.before)

    def test_without_a_reason_it_only_shows_what_moved(self) -> None:
        self.today.hashes["1200"] = "c" * 64
        self.assertEqual(golden.main(["bless", "--all"]), 2)
        self.assertEqual(self.doc(), self.before)

    def test_with_a_reason_it_pins_today_and_keeps_the_reason(self) -> None:
        self.today.hashes["1200"] = "c" * 64
        self.today.pairs[0]["dog_held"] = 3.5
        self.assertEqual(golden.main(["bless", "whirl-off-post", "--reason", "a softer plant"]), 0)
        doc = self.doc()
        self.assertEqual(doc["pin"]["hashes"]["1200"], "c" * 64)
        self.assertEqual(doc["pin"]["numbers"][0]["dog_held"], 3.5)
        self.assertEqual([b["reason"] for b in doc["blessings"]], ["added: it whirls", "a softer plant"])
        self.assertEqual(doc["blessings"][-1]["final"], "c" * 64)

    def test_a_moment_that_is_gone_is_not_blessed(self) -> None:
        self.today.hashes["600"] = "d" * 64
        self.today.case_failures = ["pair 0: whirls is 1.0, expected == 2"]
        self.assertEqual(golden.main(["bless", "whirl-off-post", "--reason", "tuning"]), 1)
        self.assertEqual(self.doc(), self.before)

    def test_a_new_expectation_can_be_blessed_with_its_reason(self) -> None:
        self.today.pairs[0]["whirls"] = 3
        self.assertEqual(golden.main(["bless", "whirl-off-post", "--reason", "a third whirl now",
                                      "--expect", "whirls/0 == 3"]), 0)
        self.assertEqual(self.doc()["expect"], ["whirls/0 == 3"])

    def test_new_expectations_alone_are_blessed(self) -> None:
        self.assertEqual(golden.main(["bless", "whirl-off-post", "--reason", "hold the plant too",
                                      "--expect", "dog_held/0 <= 4"]), 0)
        doc = self.doc()
        self.assertEqual(doc["expect"], ["dog_held/0 <= 4"])
        self.assertEqual(doc["blessings"][-1]["reason"], "hold the plant too")
        self.assertEqual(golden.audit(doc, self.before), [])

    def test_a_blessing_records_where_it_was_made(self) -> None:
        self.today.platform = "Linux"
        self.today.hashes["1200"] = "c" * 64
        self.assertEqual(golden.main(["bless", "--all", "--reason", "tuning"]), 0)
        doc = self.doc()
        self.assertEqual((doc["pin"]["platform"], doc["blessings"][-1]["platform"]), ("Linux", "Linux"))
        self.assertEqual(golden.audit(doc, self.before), [])

    def test_an_unknown_golden_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            golden.main(["bless", "nope", "--reason", "x"])


class TrimTest(GoldenTest):
    def setUp(self) -> None:
        self.ticks = 1300
        super().setUp()
        self.replay.write_bytes(replay_bytes(players=1, ticks=self.ticks))
        self.add()
        self.before = self.doc()

    def test_cut_keeps_the_start_and_the_checkpoints_inside_it(self) -> None:
        data = replay_bytes(players=2, ticks=self.ticks)
        short = golden.cut(data, 700)
        self.assertEqual(rt.header(short)["ticks"], 700)
        self.assertEqual(rt.header(short)["players"], 2)
        # 700 keeps the checkpoint at 600 (tick, length, 64 hex); 500 drops it.
        self.assertEqual(len(golden.cut(data, 500)), len(short) - 200 * 2 * 3 - (4 + 4 + 64))

    def test_a_cut_outside_the_replay_is_refused(self) -> None:
        for ticks in (0, self.ticks, self.ticks + 1):
            with self.assertRaises(SystemExit):
                golden.cut(replay_bytes(players=1, ticks=self.ticks), ticks)

    def test_trim_needs_a_reason(self) -> None:
        with self.assertRaises(SystemExit):
            golden.main(["trim", "whirl-off-post", "--seconds", "5"])
        self.assertEqual(self.doc(), self.before)

    def test_trim_cuts_pins_and_keeps_the_reason(self) -> None:
        self.today.hashes = {"600": "a" * 64}
        self.today.pairs[0]["whirls"] = 1
        self.assertEqual(golden.main(["trim", "whirl-off-post", "--seconds", "5", "--reason", "the moment"]), 0)
        doc = self.doc()
        data = (self.root / "goldens" / "whirl-off-post.plr2").read_bytes()
        self.assertEqual(rt.header(data)["ticks"], 600)
        self.assertEqual(doc["recorded"]["ticks"], 600)
        self.assertIn("whirls/0 == 1", doc["expect"])
        self.assertEqual(doc["blessings"][-1]["reason"], "the moment")
        self.assertEqual(golden.audit(doc, self.before), [])

    def test_a_trim_that_loses_the_moment_writes_nothing(self) -> None:
        self.today.case_failures = ["pair 0: whirls is 0.0, expected == 2"]
        with self.assertRaises(SystemExit):
            golden.main(["trim", "whirl-off-post", "--seconds", "5", "--reason", "x", "--expect", "whirls/0 == 2"])
        self.assertEqual(self.doc(), self.before)


class ChangesTest(unittest.TestCase):
    def line(self, **kw) -> dict:
        base = {"platform": "Windows", "hashes": {"600": "a", "1200": "b"}, "pairs": [{"whirls": 1}]}
        base.update(kw)
        return base

    def test_what_moved_in_words(self) -> None:
        doc = {"pin": golden.pin(self.line())}
        self.assertEqual(golden.changes(doc, self.line()), [])
        moved = golden.changes(doc, self.line(hashes={"600": "a", "1200": "x"}, pairs=[{"whirls": 2}]))
        self.assertEqual(moved, ["moved by tick 1200 (10.0 s), the first checkpoint that differs",
                                 "pair 0: whirls 1 -> 2"])
        self.assertEqual(golden.changes(doc, self.line(platform="Linux")), [], "the same sim everywhere")
        self.assertIn("1 pairs pinned, 2 played",
                      golden.changes(doc, self.line(pairs=[{"whirls": 1}, {"whirls": 1}]))[-1])

    def test_default_expects_are_each_pairs_counts(self) -> None:
        self.assertEqual(golden.default_expects([{"whirls": 0, "flings": 1, "yanks": 2, "seconds": 3.0},
                                                 {"whirls": 4}]),
                         ["whirls/0 == 0", "flings/0 == 1", "yanks/0 == 2", "whirls/1 == 4"])
        self.assertEqual(golden.final_hash({"600": "a", "1320": "c", "1200": "b"}), "c")


class AuditTest(unittest.TestCase):
    """A golden file changes its pin, expectations or replay only with a new
    blessing (tools/check.py and tools/pr_check.py run audit_tree)."""

    def blessed(self) -> dict:
        line = {"platform": "Windows", "hashes": {"600": "a", "1200": "b"}, "pairs": [{"whirls": 1}]}
        return {"replay": "x.plr2", "sha256": "s", "expect": ["whirls/0 == 1"], "pin": golden.pin(line),
                "blessings": [golden.blessing(line, "added", "abc", "2026-12-08")]}

    def test_a_blessed_golden_passes(self) -> None:
        self.assertEqual(golden.audit(self.blessed()), [])
        self.assertEqual(golden.audit(self.blessed(), self.blessed()), [])

    def test_a_hand_edit_fails_even_with_final_matched(self) -> None:
        old = self.blessed()
        new = self.blessed()
        new["pin"]["hashes"]["1200"] = "c"
        new["blessings"][-1]["final"] = "c"
        self.assertIn("without a new blessing", " ".join(golden.audit(new, old)))
        loosened = self.blessed()
        loosened["expect"] = ["whirls/0 >= 0"]
        self.assertIn("without a new blessing", " ".join(golden.audit(loosened, old)))

    def test_a_proper_blessing_passes_and_history_is_kept(self) -> None:
        old = self.blessed()
        new = self.blessed()
        line = {"platform": "Windows", "hashes": {"600": "a", "1200": "c"}, "pairs": [{"whirls": 1}]}
        new["pin"] = golden.pin(line)
        new["blessings"].append(golden.blessing(line, "slower hand", "def", "2026-12-09"))
        self.assertEqual(golden.audit(new, old), [])
        new["blessings"][0]["reason"] = "rewritten"
        self.assertIn("earlier blessing", " ".join(golden.audit(new, old)))

    def test_each_rule_on_its_own(self) -> None:
        cases = {
            "never blessed": lambda d: d.update(blessings=[]),
            "without a reason": lambda d: d["blessings"][-1].update(reason=" "),
            "last blessed": lambda d: d["blessings"][-1].update(final="z"),
        }
        for want, damage in cases.items():
            doc = self.blessed()
            damage(doc)
            self.assertIn(want, " ".join(golden.audit(doc)), want)

    def test_audit_tree_reads_the_base_from_git(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "tests" / "goldens").mkdir(parents=True)
            path = root / "tests" / "goldens" / "g.json"
            golden.write_json(path, self.blessed())
            root_git = ["-c", "user.name=t", "-c", "user.email=t@t", "-c", "core.autocrlf=false"]
            scratch_git.run(root, "init", "-q")
            scratch_git.run(root, *root_git, "add", "-A")
            scratch_git.run(root, *root_git, "commit", "-qm", "base")
            edited = self.blessed()
            edited["pin"]["hashes"]["1200"] = "c"
            edited["blessings"][-1]["final"] = "c"
            golden.write_json(path, edited)
            self.assertEqual(golden.audit_tree(root, None), [])
            self.assertIn("without a new blessing", " ".join(golden.audit_tree(root, "HEAD")))


class RepoGoldensTest(unittest.TestCase):
    """The goldens in tests/goldens/ are well formed: blessed with reasons,
    their replays where they say and unchanged."""

    def test_every_golden_is_blessed_and_whole(self) -> None:
        import hashlib
        files = sorted(golden.GOLDENS.glob("*.json"))
        self.assertTrue(files)
        for path in files:
            doc = json.loads(path.read_text(encoding="utf-8"))
            data = (golden.GOLDENS / doc["replay"]).read_bytes()
            self.assertEqual(hashlib.sha256(data).hexdigest(), doc["sha256"], path.name)
            self.assertTrue(doc["moment"].strip(), path.name)
            self.assertTrue(all(b["reason"].strip() for b in doc["blessings"]), path.name)
            self.assertEqual(doc["blessings"][-1]["final"], golden.final_hash(doc["pin"]["hashes"]), path.name)
            self.assertLessEqual(len(data), rt.MAX_BYTES, path.name)


if __name__ == "__main__":
    unittest.main()
