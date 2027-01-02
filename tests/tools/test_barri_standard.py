import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
STANDARD_BARRIS = (
    "gracia_loop",
    "gotic",
    "barceloneta",
    "eixample",
    "park_guell",
    "raval",
    "sagrada_familia",
)


class BarriStandardTest(unittest.TestCase):
    def test_upgraded_barris_have_musicians_letters_and_pests(self) -> None:
        for name in STANDARD_BARRIS:
            data = json.loads((ROOT / "data" / "layouts" / f"{name}.json").read_text(encoding="utf-8"))
            anchors = [a for d in data.get("districts", []) for a in d.get("anchors", [])]
            kinds = [a.get("kind") for a in anchors]
            self.assertGreaterEqual(kinds.count("musician"), 1, f"{name} needs a musician anchor")
            self.assertEqual(kinds.count("letter"), 5, f"{name} needs 5 LEASH letter anchors")
            self.assertGreaterEqual(kinds.count("pickpocket"), 2, f"{name} needs 2 pickpockets")
            self.assertGreaterEqual(kinds.count("pest_dog"), 2, f"{name} needs 2 unfriendly dogs")

    def test_barceloneta_demo_walk_includes_sea_goal(self) -> None:
        mission = json.loads((ROOT / "data" / "missions" / "barceloneta_walk.json").read_text(encoding="utf-8"))
        ids = [g.get("id") for g in mission.get("goals", [])]
        self.assertIn("swim_sea", ids)


if __name__ == "__main__":
    unittest.main()
