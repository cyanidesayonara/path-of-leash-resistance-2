"""tools/sculpt/slim.py: a far solid loses its back, and nothing else does.
Needs numpy and scipy, which only the sculpting environment has: skipped
elsewhere. Run: python -m unittest discover -s tests/tools"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools" / "sculpt"))
try:
    import numpy as np
    import scipy  # noqa: F401
    import slim
except ImportError:
    np = None

CUBE = [(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)]
FACES = [
    (0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1),
    (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3),
]  # fmt: skip


@unittest.skipIf(np is None, "the sculpting environment only")
class SlimTest(unittest.TestCase):
    def kept(self, pos, idx):
        pos, idx = np.array(pos, dtype=float), np.array(idx)
        return slim._seen(pos, idx, np.zeros(len(pos), dtype=int))

    def test_a_far_solid_loses_its_back(self):
        far = np.array(CUBE) + [0.0, 0.0, -40.0]
        kept = self.kept(far, FACES)
        self.assertTrue(0 < kept.sum() < len(FACES))
        ahead = [i for i, f in enumerate(FACES) if all(CUBE[k][2] == 1 for k in f)]
        self.assertTrue(kept[ahead].all(), "the side toward the stage stays")

    def test_a_painted_sky_stays_whichever_way_it_faces(self):
        sheet = [(-9, 0, -40), (9, 0, -40), (9, 9, -40), (-9, 9, -40)]
        self.assertTrue(self.kept(sheet, [(0, 1, 2), (0, 2, 3)]).all())
        self.assertTrue(self.kept(sheet, [(0, 2, 1), (0, 3, 2)]).all())


if __name__ == "__main__":
    unittest.main()
