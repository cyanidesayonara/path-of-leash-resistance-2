"""tools/attribution.py: whose names a commit message may carry."""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))

import attribution  # noqa: E402

HIS = "Co-authored-by: Santtu Nykänen <29153474+cyanidesayonara@users.noreply.github.com>"


class AttributionTest(unittest.TestCase):
    def test_his_own_line_from_a_squash_merge_passes(self):
        self.assertEqual(attribution.foreign(f"Add a cat (#1)\n\nHe purrs.\n\n{HIS}\n"), [])

    def test_anyone_else_fails(self):
        for line in (
            "Co-authored-by: Somebody <somebody@example.com>",
            "co-authored-by: Santtu Nykänen <noreply@anthropic.com>",
            "Generated-by: a tool",
            "Assisted-by: a tool",
            HIS + " and Somebody <somebody@example.com>",
        ):
            self.assertEqual(attribution.foreign(f"Add a cat\n\n{HIS}\n{line}\n"), [line])


if __name__ == "__main__":
    unittest.main()
