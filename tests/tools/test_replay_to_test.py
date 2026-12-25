"""tools/replay_to_test.py finds the failed item's replay, reads its header
and writes a case tests/scenario/test_replays.gd can run.
Run: python -m unittest discover -s tests/tools"""

import hashlib
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import replay_to_test as rt  # noqa: E402


def replay_bytes(seed=7, players=2, layout="test_street", ticks=5, version=1) -> bytes:
    """A replay as sim/replay.gd writes it, with one checkpoint."""
    def text(s: str) -> bytes:
        b = s.encode("utf-8")
        return struct.pack("<I", len(b)) + b

    frames = bytes(ticks * max(players, 1) * 3)
    return (b"PLR2" + struct.pack("<H", version) + struct.pack("<qB", seed, players) + text(layout)
            + text("0.0.1") + struct.pack("<I", 1) + struct.pack("<I", 600) + text("ab" * 32)
            + struct.pack("<I", len(frames)) + frames)


def playtest(root: Path, name: str, results: list[str]) -> Path:
    folder = root / name
    folder.mkdir(parents=True)
    rows = [{"text": f"Do: thing {i + 1}.", "result": r, "note": "tangled" if r == "fail" else ""}
            for i, r in enumerate(results)]
    (folder / "results.json").write_text(json.dumps(rows), encoding="utf-8")
    for i in range(len(results)):
        (folder / f"item-{i + 1}.plr2").write_bytes(replay_bytes())
    return folder


class HeaderTest(unittest.TestCase):
    def test_reads_what_the_sim_writes(self):
        head = rt.header(replay_bytes(seed=-3, players=2, layout="plaça", ticks=11))
        self.assertEqual(head, {"seed": -3, "players": 2, "layout": "plaça", "version": "0.0.1",
                                "ticks": 11})

    def test_knows_the_sims_newest_version(self):
        sim = (rt.ROOT / "sim" / "replay.gd").read_text(encoding="utf-8")
        self.assertIn(f"const VERSION := {rt.VERSION}\n", sim, "tools/replay_to_test.py VERSION")

    def test_reads_every_version_the_sim_has_written(self):
        for version in range(1, rt.VERSION + 1):
            self.assertEqual(rt.header(replay_bytes(ticks=4, version=version))["ticks"], 4)

    def test_refuses_anything_else(self):
        newer = replay_bytes(version=rt.VERSION + 1)
        for data in [b"PNG\x00" + bytes(40), newer, replay_bytes(version=0), replay_bytes(players=0)]:
            with self.assertRaises(ValueError):
                rt.header(data)


class ReadLinesTest(unittest.TestCase):
    def test_a_run_that_did_not_finish_never_holds(self):
        line = 'CASE {"case": "a", "failures": [], "pairs": [], "drifts_at": -1}'
        self.assertEqual(len(rt.read_lines(f"{line}\nCASES DONE 1\n")), 1)
        for text in [line, f"SCRIPT ERROR: Invalid call.\n{line}\nCASES DONE 1", ""]:
            with self.assertRaises(SystemExit):
                rt.read_lines(text)


class FindRunTest(unittest.TestCase):
    def test_a_pr_number_finds_the_newest_run_where_the_item_failed(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            playtest(root, "pr-15-aaaaaaa-20261208-1200", ["fail", "pass"])
            failed = playtest(root, "pr-15-bbbbbbb-20261208-1600", ["fail", "fail"])
            newest = playtest(root, "pr-15-ccccccc-20261208-2100", ["pass", "pass"])
            playtest(root, "pr-150-ddddddd-20261209-0900", ["fail", "fail"])
            self.assertEqual(rt.find_run("15", 1, root), failed)
            self.assertEqual(rt.find_run("15", 0, root), newest)
            self.assertEqual(rt.find_run(str(failed), 1, root), failed)
            with self.assertRaises(SystemExit):
                rt.find_run("16", 1, root)

    def test_the_item_and_where_it_came_from(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = playtest(Path(tmp), "pr-15-8968644-20261208-1613", ["pass", "fail"])
            src = rt.item_of(folder, 2)
            self.assertEqual((src["pr"], src["build"], src["item"], src["result"]),
                             ("15", "8968644", 2, "fail"))
            self.assertEqual(rt.case_name(src), "pr15-8968644-item2")
            with self.assertRaises(SystemExit):
                rt.item_of(folder, 3)


class ExpectTest(unittest.TestCase):
    def test_reads_the_grammar_replay_case_reads(self):
        good = ["own_wrap_time <= 0.1", "whirls/1 == 2", "dog_held > -1", rt.PROMISES]
        self.assertEqual(rt.check_expects(good, players=2), good)
        for bad in ["own_wrap_time<=0.1", "whirls =< 1", "Whirls == 1", "whirls == lots",
                    "whirls == 1e3", "whirls/1/2 == 1"]:
            with self.assertRaises(SystemExit):
                rt.check_expects([bad], players=2)

    def test_a_pair_the_replay_does_not_have_is_refused(self):
        with self.assertRaises(SystemExit) as e:
            rt.check_expects(["whirls/1 == 2"], players=1)
        self.assertIn("1 pair", str(e.exception))


class WriteCaseTest(unittest.TestCase):
    def test_the_case_names_its_replay_by_hash(self):
        with tempfile.TemporaryDirectory() as tmp:
            data = replay_bytes()
            path = rt.write_case(Path(tmp), "pr15-x-item1", data, {"pr": "15"}, ["whirls == 1"])
            case = json.loads(path.read_text(encoding="utf-8"))
            self.assertEqual(case["replay"], "pr15-x-item1.plr2")
            self.assertEqual(case["sha256"], hashlib.sha256(data).hexdigest())
            self.assertEqual(case["expect"], ["whirls == 1"])
            self.assertEqual(case["recorded"]["players"], 2)
            self.assertEqual((Path(tmp) / "pr15-x-item1.plr2").read_bytes(), data)

    def test_a_long_session_is_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            big = Path(tmp) / "long.plr2"
            big.write_bytes(replay_bytes(ticks=rt.MAX_BYTES // 6 + 1))
            with self.assertRaises(SystemExit) as e:
                rt.main([str(big), "--name", "long", "--expect", "whirls == 0"])
            self.assertIn("too long", str(e.exception))


if __name__ == "__main__":
    unittest.main()
