"""The project's page (site/index.html) says things plainly and shows what exists.

Santtu asked for it without the stock patterns of a generated page: numbered
cards, badges, rows of figures. The ones a machine can see are held here.
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SITE = ROOT / "site"
PAGE = (SITE / "index.html").read_text(encoding="utf-8")
STYLE = (SITE / "style.css").read_text(encoding="utf-8")
WORDS = re.sub(r"<[^>]+>", " ", PAGE)

STOCK = {
    "a number standing in for a title": r"\b0\d\b",
    "a small line over every heading": r"class=\"[^\"]*(eyebrow|kicker|pill|badge|stat)",
    "dashes holding a sentence together": r"\s--\s|\u2014|&mdash;",
    "what the game is built with, sold as a feature": r"(?i)deterministic|120 Hz|vertical slice",
}


class SitePageTest(unittest.TestCase):
    def test_none_of_the_stock_patterns(self) -> None:
        for name, pattern in STOCK.items():
            with self.subTest(name):
                text = PAGE if "class=" in pattern else WORDS
                self.assertIsNone(re.search(pattern, text))

    def test_every_file_it_names_is_there(self) -> None:
        named = re.findall(r"(?:src|href)=\"([^\"#:]+)\"", PAGE)
        named += re.findall(r"url\(\"([^\"]+)\"\)", STYLE)
        for path in named:
            if path != "play/":  # built when the page goes up
                self.assertTrue((SITE / path).is_file(), path)

    def test_every_picture_is_described(self) -> None:
        for tag in re.findall(r"<img[^>]*>", PAGE):
            self.assertRegex(tag, r"alt=\"[^\"]{12,}\"")


if __name__ == "__main__":
    unittest.main()
