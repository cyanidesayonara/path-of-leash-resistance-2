"""The budget report's lens column (tools/contact_sheet.py, backlog 20)."""

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "tools"))
import contact_sheet  # noqa: E402


def spot(name: str, lens: float) -> dict:
    stat = {"mean": 5.0, "p95": 6.0, "max": 7.0}
    return {
        "name": name,
        "frame_ms": stat,
        "gpu_ms": stat,
        "cpu_ms": stat,
        "draw_calls": {"max": 300},
        "primitives": {"max": 9000},
        "lens_ms": {"mean": lens, "p95": lens * 1.5, "max": lens * 2},
    }


class BudgetTest(unittest.TestCase):
    def table(self, report: dict) -> list[str]:
        with tempfile.TemporaryDirectory() as d:
            path = contact_sheet.budget(Path(d), report, "low")
            return path.read_text(encoding="utf-8").splitlines()

    def test_the_lens_column_shows_its_own_time(self) -> None:
        lines = self.table({"budgets": [spot("on", 0.5), spot("off", 0.0)]})
        on = next(x for x in lines if x.startswith("| on "))
        off = next(x for x in lines if x.startswith("| off "))
        self.assertIn("| 0.50 / 0.75 |", on)
        self.assertIn("| - |", off)

    def test_a_report_from_before_the_lens_still_reads(self) -> None:
        old = spot("old", 0.0)
        del old["lens_ms"]
        lines = self.table({"budgets": [old]})
        self.assertTrue(any(x.startswith("| old ") and "| - |" in x for x in lines))

    def test_every_row_has_every_column(self) -> None:
        lines = self.table({"budgets": [spot("on", 0.5)], "proof": True})
        rows = [x for x in lines if x.startswith("|")]
        self.assertEqual({x.count("|") for x in rows}, {9})


if __name__ == "__main__":
    unittest.main()
