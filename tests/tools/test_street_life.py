"""Every barri is lived in, and nothing it is filled with stands in a walk's
way (docs/specs/street-life.md)."""

import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import street_life  # noqa: E402

THINGS = 10.0  # within 10 m of the longest walk, for each 100 m of it
PEOPLE = 3.0


class StreetLifeTest(unittest.TestCase):
    def layouts(self):
        for name in street_life.BARRIS:
            path = ROOT / "data" / "layouts" / f"{name}.json"
            yield name, json.loads(path.read_text(encoding="utf-8"))

    def test_no_barri_is_barren(self):
        for name, doc in self.layouts():
            with self.subTest(barri=name):
                _, things, people = street_life.fullness(doc)
                self.assertGreaterEqual(things, THINGS)
                self.assertGreaterEqual(people, PEOPLE)

    def test_nothing_stands_in_a_walks_way(self):
        for name, doc in self.layouts():
            town = street_life.Town(doc)
            for d in doc["districts"]:
                for p in d["props"]:
                    if p["id"].startswith("life_"):
                        gap = min(street_life._seg_gap((p["x"], p["z"]), s) for s in town.walks)
                        self.assertGreaterEqual(gap, street_life.WALK, f"{name}: {p['id']}")

    def test_every_layout_has_a_place_in_the_table(self):
        named = set(street_life.BARRIS) | {"placa_del_sol", "test_street"}  # where the tests live
        self.assertEqual({p.stem for p in (ROOT / "data" / "layouts").glob("*.json")}, named)

    def test_filling_is_the_same_each_time(self):
        def bare(doc):
            for d in doc["districts"]:
                d["props"] = [p for p in d["props"] if not p["id"].startswith("life_")]
                d["anchors"] = [a for a in d["anchors"] if a["kind"] not in ("sit", "stand")]
            return doc

        for name, doc in self.layouts():
            if name in ("raval", "gotic", "tibidabo"):
                again = street_life.dress(bare(json.loads(json.dumps(doc))), name)
                self.assertEqual(json.dumps(again, sort_keys=True), json.dumps(doc, sort_keys=True), name)


if __name__ == "__main__":
    unittest.main()
