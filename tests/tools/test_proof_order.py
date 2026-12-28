"""tools/proof_order.py: the proof plays what a change touches first and starts
the rest somewhere else each time. Run: python -m unittest discover -s tests/tools"""

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent / "tools"))
import proof_comment  # noqa: E402
import proof_order  # noqa: E402


def write(root: Path, path: str, doc: dict) -> None:
    (root / path).parent.mkdir(parents=True, exist_ok=True)
    (root / path).write_text(json.dumps(doc), encoding="utf-8")


class ProofOrder(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        for name in "abcd":
            write(self.root, f"tools/drives/{name}.json", {"layout": f"res://data/layouts/{name}.json"})
            write(self.root, f"data/layouts/{name}.json", {"manifest": {"style": name}})
        write(self.root, "tools/drives/m.json", {"mission": "res://data/missions/m.json"})
        write(self.root, "data/missions/m.json", {"layout": "res://data/layouts/c.json"})

    def order(self, changed, head="0"):
        return proof_order.order(self.root, list("mdcba"), set(changed), head)

    def test_what_changed_comes_first(self):
        self.assertEqual(self.order([]), list("abcdm"))
        self.assertEqual(self.order(["tools/drives/d.json"])[0], "d")
        self.assertEqual(self.order(["data/missions/m.json"])[0], "m")
        self.assertEqual(self.order(["data/layouts/c.json"])[:2], ["c", "m"], "a mission's layout too")
        self.assertEqual(self.order(["data/styles/b.json"])[0], "b")
        self.assertEqual(self.order(["README.md"]), list("abcdm"))

    def test_each_commit_starts_the_rest_somewhere_else(self):
        firsts = {self.order([], head=f"{n:x}")[0] for n in range(5)}
        self.assertEqual(firsts, set("abcdm"), "so every drive is first some time")
        turned = self.order(["data/styles/b.json"], head="3")
        self.assertEqual(turned, list("bdmac"), "what changed still comes first")
        self.assertEqual(proof_order.order(self.root, [], set(), "3"), [])

    def test_the_comment_names_what_did_not_run(self):
        found = [("a", [{"name": "01", "status": "same"}])]
        text = proof_comment.body("o/r", 1, "a" * 40, "b" * 40, found, "", ["c", "d"])
        self.assertIn("**No pictures this time**", text)
        self.assertIn("c, d", text)
        self.assertNotIn("No pictures", proof_comment.body("o/r", 1, "a" * 40, "b" * 40, found))


if __name__ == "__main__":
    unittest.main()
