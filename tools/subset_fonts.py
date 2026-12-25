"""Cuts the two UI fonts down to the letters the game can show (half their
weight in the web pack, docs/research/2026-12-21-web-build.md).

Everything Latin that English, Catalan and Spanish could ever use stays, with
the punctuation and arrows, and the weight axis; Greek, Cyrillic, Vietnamese
and the alternate shapes go. tests/unit/test_words.gd finds a line that uses a
letter which is not there. Only for a new version of a font: get the whole one
from google/fonts first (docs/ASSETS.md).

Run: pip install fonttools==4.60.1; python tools/subset_fonts.py
"""

from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FONTS = ["ui/fonts/Inter.ttf", "ui/fonts/BricolageGrotesque.ttf"]
KEEP = [
    (0x20, 0x7E),
    (0xA0, 0x17F),  # accents, ç, ñ, l·l, ¿ and ¡
    (0x2BC, 0x2DD),  # loose accents
    (0x2010, 0x203A),  # dashes, quotes, the ellipsis
    (0x20AC, 0x20AC),
    (0x2116, 0x2122),
    (0x2190, 0x21A9),  # arrows
    (0x2212, 0x2265),
    (0x25A0, 0x25FF),  # squares, circles and triangles
    (0x2605, 0x2606),
    (0x2713, 0x2717),
]
FEATURES = ["kern", "liga", "ccmp", "locl", "mark", "mkmk", "tnum", "case", "calt"]


def main() -> None:
    from fontTools import subset  # only here: no other tool needs it

    for name in FONTS:
        path = ROOT / name
        before = path.stat().st_size
        options = subset.Options()
        options.layout_features = FEATURES
        options.name_IDs = ["*"]  # its license and its authors stay in it
        options.notdef_outline = True
        options.hinting = False  # Godot hints by itself
        font = subset.load_font(str(path), options)
        cut = subset.Subsetter(options)
        cut.populate(unicodes=[c for a, b in KEEP for c in range(a, b + 1)])
        cut.subset(font)
        subset.save_font(font, str(path), options)
        print(f"{name}: {before} to {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()
