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

    def test_an_unknown_golden_is_refused(self) -> None:
        with self.assertRaises(SystemExit):
            golden.main(["bless", "nope", "--reason", "x"])


class ChangesTest(unittest.TestCase):
    def line(self, **kw) -> dict:
        base = {"platform": "Windows", "hashes": {"600": "a", "1200": "b"}, "pairs": [{"whirls": 1}]}
        base.update(kw)
        return base

    def test_what_moved_in_words(self) -> None:
        doc = {"pin": golden.pin(self.line())}
        self.assertEqual(golden.changes(doc, self.line()), [])
        moved = golden.changes(doc, self.line(hashes={"600": "a", "1200": "x"}, pairs=[{"whirls": 2}]))
        self.assertEqual(moved, ["moved at tick 1200 (10.0 s)", "pair 0: whirls 1 -> 2"])
        self.assertIn("pinned on Windows, played on Linux", golden.changes(doc, self.line(platform="Linux"))[0])
        self.assertIn("1 pairs pinned, 2 played",
                      golden.changes(doc, self.line(pairs=[{"whirls": 1}, {"whirls": 1}]))[-1])

    def test_default_expects_are_each_pairs_counts(self) -> None:
        self.assertEqual(golden.default_expects([{"whirls": 0, "flings": 1, "yanks": 2, "seconds": 3.0},
                                                 {"whirls": 4}]),
                         ["whirls/0 == 0", "flings/0 == 1", "yanks/0 == 2", "whirls/1 == 4"])
        self.assertEqual(golden.final_hash({"600": "a", "1320": "c", "1200": "b"}), "c")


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
