"""Every barri is lived in, and nothing it is filled with stands in a walk's
way (docs/specs/street-life.md)."""

import functools
import json
import math
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import passing  # noqa: E402
import street_life  # noqa: E402
import gen_badalona  # noqa: E402
import gen_gotic  # noqa: E402
import gen_gracia  # noqa: E402
import gen_raval  # noqa: E402
from bends import shape  # noqa: E402

THINGS = 10.0  # within 10 m of the longest walk, for each 100 m of it
PEOPLE = 3.0
BENT = {
    "gracia_loop": gen_gracia,
    "gotic": gen_gotic,
    "raval": gen_raval,
    "badalona": gen_badalona,
}


@functools.cache
def built() -> dict:
    """Every barri's layout with its streets straight; made once, and only read."""
    out = {}
    for name in street_life.BARRIS:
        path = ROOT / "data" / "layouts" / f"{name}.json"
        doc = json.loads(path.read_text(encoding="utf-8"))
        if any("bend" in s for d in doc["districts"] for s in d["surfaces"]):
            doc = street_life.dress(shape(BENT[name].build()))  # its streets straight
        out[name] = doc
    return out


class StreetLifeTest(unittest.TestCase):
    def layouts(self):
        for name, doc in built().items():
            yield name, doc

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

    def test_everything_by_a_wall_can_be_walked_past(self):
        faces = {yaw: (nx, nz) for nx, nz, yaw in street_life.FACES.values()}
        for name, doc in self.layouts():
            town = street_life.Town(doc)
            for d in doc["districts"]:
                for p in d["props"]:
                    if p["id"].startswith("life_"):
                        size = street_life.KINDS[p["kind"]].get("size", [0.6, 0, 0.6])
                        self.assertTrue(town.passable(p["x"], p["z"], *faces[p["yaw"]], size[2]), f"{name}: {p['id']}")

    def test_the_passage_behind_the_painted_wall_stays_open(self):
        # bin bags stood here and nobody got to the hidden spot (the mission bots, 2026-12-26)
        doc = dict(self.layouts())["sant_adria"]
        self.assertFalse(street_life.Town(doc).passable(145.5, 97.43, 0, 1, 0.7))

    def test_every_barri_has_litter_and_something_to_eat(self):
        litter = {}
        for name, doc in self.layouts():
            town = street_life.Town(doc)
            things = [p for d in doc["districts"] for p in d["props"] if p["kind"] in street_life.LITTER]
            food = [a for a in town.anchors if a["kind"] == "snack"]
            litter[name] = len(things) / town.walked()
            self.assertGreaterEqual(len(food), 3, name)
            for a in food:
                self.assertIn(a["label"], street_life.FOODS)
                gap = min(street_life._seg_gap((a["x"], a["z"]), s) for s in town.walks)
                self.assertLessEqual(gap, street_life.FOOD_OFF[1], f"{name}: {a['id']} is within a leash of a walk")
                self.assertGreaterEqual(gap, street_life.FOOD_OFF[0], f"{name}: {a['id']} is worth a detour")
        self.assertGreater(litter["gotic"], 2 * litter["sitges"], "a grimy barri is littered, a spotless one is not")

    def test_nobody_stands_on_the_sea(self):
        for name, doc in self.layouts():
            swim = doc.get("swim", {})
            swim = swim if "shore" in swim else {}  # a pond lies higher than a valley beside it
            for d in doc["districts"] if swim else []:
                for a in d["anchors"]:
                    if a["kind"] in ("stand", "sit", "snack", "litter"):
                        self.assertGreater(a.get("y", 0), swim["level"], f"{name}: {a['id']}")

    def test_every_layout_has_a_place_in_the_table(self):
        named = set(street_life.BARRIS) | {
            "placa_del_sol",
            "test_street",
            "dollhouse_gracia",
            "dollhouse_sagrada",
            "dollhouse_metro",
        }  # where the tests and 2.5D cross-section stages live
        self.assertEqual({p.stem for p in (ROOT / "data" / "layouts").glob("*.json")}, named)

    def test_filling_is_the_same_each_time(self):
        def bare(doc):
            for d in doc["districts"]:
                d["props"] = [p for p in d["props"] if not p["id"].startswith(("life_", "litter_", "manta_", "shell_game_"))]
                d["anchors"] = [
                    a
                    for a in d["anchors"]
                    if a["kind"] not in ("sit", "stand", "snack", "sell", "hawk", "cheat") and not a["id"].startswith(passing.OWN)
                ]
            return doc

        for name, doc in self.layouts():
            if name in ("raval", "gotic", "tibidabo"):
                again = street_life.dress(bare(json.loads(json.dumps(doc))), name)
                self.assertEqual(json.dumps(again, sort_keys=True), json.dumps(doc, sort_keys=True), name)

    def test_whatever_is_for_sale_has_a_seller(self):
        for name, doc in self.layouts():
            folk = [a for d in doc["districts"] for a in d["anchors"]]
            for d in doc["districts"]:
                for p in d["props"]:
                    want = {"manta": "hawk", "shell_game": "cheat"}.get(p["kind"])
                    if want:
                        near = [a for a in folk if a["kind"] == want and math.dist((a["x"], a["z"]), (p["x"], p["z"])) < 1.2]
                        self.assertEqual(len(near), 1, f"{name}: {p['id']}")
        stalls = [a for _, doc in self.layouts() for d in doc["districts"] for a in d["anchors"] if a["kind"] == "sell"]
        self.assertGreater(len(stalls), 20)

    def test_who_passes_by_keeps_clear_of_a_walk(self):
        """Across a walk or along it, but never up and down the line of it."""
        for name, doc in self.layouts():
            town = street_life.Town(doc)
            loops = {}
            for d in doc["districts"]:
                for a in d["anchors"]:
                    if a["id"].startswith(passing.OWN):
                        loops.setdefault(a["id"].rsplit("_", 1)[0], []).append((a["x"], a["z"]))
            self.assertGreater(len(loops), 3, name)
            for key, loop in loops.items():
                for a, b in zip(loop, loop[1:] + loop[:1]):
                    n = max(1, round(math.dist(a, b)))
                    at = [(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n + 1)]
                    on = [min(street_life._seg_gap(p, s) for s in town.walks) < 0.5 for p in at]
                    self.assertLess(sum(on), 8, f"{name}: {key} goes along a walk")


if __name__ == "__main__":
    unittest.main()
