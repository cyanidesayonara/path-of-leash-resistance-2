"""Letters the shop names of data/shop_names.json into one picture, two
columns of 24, white on black, which the facade shader reads its signs from
(docs/specs/barri-style.md, Houses). Needs Pillow.

Run: python tools/shop_signs.py"""

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAMES = ROOT / "data" / "shop_names.json"
OUT = ROOT / "world" / "textures" / "shop_signs.webp"
FACE = ROOT / "ui" / "fonts" / "BricolageGrotesque.ttf"
TRADES = ["greengrocer", "books", "bakery", "clothes", "bar", "plants"]  # the shader's order
EACH = 8
CELL = (384, 64)
COLUMNS = 2
MARGIN = 22  # px kept clear at each end of a name
SIZE = 46


def names() -> list[str]:
    said = json.loads(NAMES.read_text(encoding="utf8"))
    out = []
    for trade in TRADES:
        if len(said[trade]) != EACH:
            raise SystemExit(f"{trade}: {EACH} names, not {len(said[trade])}")
        out += said[trade]
    return out


def main() -> None:
    from PIL import Image, ImageDraw, ImageFont

    every = names()
    rows = len(every) // COLUMNS
    sheet = Image.new("L", (CELL[0] * COLUMNS, CELL[1] * rows))
    pen = ImageDraw.Draw(sheet)
    for i, name in enumerate(every):
        size = SIZE
        while True:
            face = ImageFont.truetype(str(FACE), size)
            face.set_variation_by_axes([14, 750, 90])  # optical size, weight, width
            if pen.textlength(name, font=face) <= CELL[0] - MARGIN * 2:
                break
            size -= 1
        x = (i % COLUMNS + 0.5) * CELL[0]
        y = (i // COLUMNS + 0.5) * CELL[1]
        pen.text((x, y), name, font=face, fill=255, anchor="mm")
    OUT.parent.mkdir(exist_ok=True)
    sheet.convert("RGB").save(OUT, lossless=True)


if __name__ == "__main__":
    main()
