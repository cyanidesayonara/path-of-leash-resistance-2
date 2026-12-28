"""Draws world/textures/flags.webp: the real flags that fly on Badalona's town
hall (world/flag_cloth.gd), one under the other, 3:2 each. From the top:
Badalona's (quartered: two red bands across gold, two blue waves across white;
on its coat of arms the red ones stand upright, on the flag they do not), Catalonia's, Spain's and the European Union's. Flags are public
signs; Spain's arms are drawn small and plain, as one sees them from the square.
"""

import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "world" / "textures" / "flags.webp"
W, H = 384, 256
FINE = 4  # drawn this many times larger, then brought down
GOLD, RED = "#fcdd09", "#da121a"
SPAIN_RED, SPAIN_GOLD = "#aa151b", "#f1bf00"
TOWN_GOLD, TOWN_RED, TOWN_BLUE, TOWN_WHITE = "#f7d80b", "#f0100f", "#1046aa", "#f8f8f8"
EU_BLUE, EU_GOLD = "#003399", "#ffcc00"


def bands(d: ImageDraw.ImageDraw, x0: float, y0: float, x1: float, y1: float, hues: list[str]) -> None:
    high = (y1 - y0) / len(hues)
    for n, hue in enumerate(hues):
        d.rectangle([x0, y0 + n * high, x1, y0 + (n + 1) * high], fill=hue)


def scallops(x0: float, x1: float, mid: float, r: float) -> list[tuple[float, float]]:
    """A line of half circles, up and down in turn, with a crest where it starts."""
    out = []
    for k in range(241):
        x = x0 + (x1 - x0) * k / 240
        turn = round((x - x0) / (2 * r))
        off = x - x0 - turn * 2 * r
        rise = math.sqrt(max(r * r - off * off, 0.0))
        out.append((x, mid - rise if turn % 2 == 0 else mid + rise))
    return out


def badalona(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    q = h / 2
    r = q / 8  # each wave fills half its quarter's height, three to its width
    d.rectangle([0, 0, w, h], fill=TOWN_WHITE)
    for x, y in ((0, 0), (w / 2, q)):  # gold, two red bands across it
        bands(d, x, y, x + w / 2, y + q, [TOWN_GOLD, TOWN_RED, TOWN_GOLD, TOWN_RED, TOWN_GOLD])
    for x, y in ((w / 2, 0), (0, q)):  # white, two blue waves across it
        for n in (0, 4):
            top = scallops(x, x + w / 2, y + (n + 1) * r, r)
            d.polygon(top + [(px, py + 2 * r) for px, py in reversed(top)], fill=TOWN_BLUE)


def catalonia(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    bands(d, 0, 0, w, h, [GOLD, RED] * 4 + [GOLD])


def spain(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    bands(d, 0, 0, w, h, [SPAIN_RED, SPAIN_GOLD, SPAIN_GOLD, SPAIN_RED])
    x, y, u = w * 0.34, h * 0.5, h / 100
    for side in (-1, 1):  # the two pillars
        a = x + side * 15 * u
        d.rectangle([a - 2 * u, y - 11 * u, a + 2 * u, y + 13 * u], fill="#e4e2da")
        d.rectangle([a - 3 * u, y - 13 * u, a + 3 * u, y - 11 * u], fill="#c9a227")
        d.rectangle([a - 3 * u, y + 13 * u, a + 3 * u, y + 15 * u], fill="#c9a227")
        d.line([a - 3 * u, y + 5 * u, a + 3 * u, y + 1 * u], fill=SPAIN_RED, width=int(2.4 * u))
    shield = [x - 10 * u, y - 10 * u, x + 10 * u, y + 14 * u]
    d.rounded_rectangle(shield, radius=6 * u, fill=SPAIN_RED, outline="#7c0f14", width=int(0.8 * u))
    d.rectangle([x, y - 9 * u, x + 9 * u, y + 1 * u], fill="#e4e2da")
    d.rectangle([x - 9 * u, y + 1 * u, x, y + 9 * u], fill=SPAIN_GOLD)
    for n in (1, 3):
        d.rectangle([x - 9 * u + n * 1.8 * u, y + 1 * u, x - 9 * u + (n + 1) * 1.8 * u, y + 9 * u], fill=SPAIN_RED)
    d.rectangle([x - 6.5 * u, y - 7 * u, x - 2.5 * u, y - 2 * u], fill="#c9a227")
    d.ellipse([x - 3 * u, y - 2 * u, x + 3 * u, y + 5 * u], fill="#1b4f9c", outline=SPAIN_RED, width=int(u))
    d.pieslice([x - 8 * u, y - 21 * u, x + 8 * u, y - 7 * u], 180, 360, fill="#c9a227")
    d.rectangle([x - 8 * u, y - 14 * u, x + 8 * u, y - 11 * u], fill=SPAIN_RED)


def europe(d: ImageDraw.ImageDraw, w: int, h: int) -> None:
    d.rectangle([0, 0, w, h], fill=EU_BLUE)
    for n in range(12):
        a = math.tau * n / 12
        x, y = w / 2 + math.sin(a) * h / 3, h / 2 - math.cos(a) * h / 3
        d.polygon([(x + math.sin(b) * r, y - math.cos(b) * r) for b, r in
                   ((math.tau * k / 10, h / 18 * (1.0 if k % 2 == 0 else 0.382)) for k in range(10))], fill=EU_GOLD)


def main() -> None:
    sheet = Image.new("RGB", (W, H * 4))
    for n, draw in enumerate((badalona, catalonia, spain, europe)):
        big = Image.new("RGB", (W * FINE, H * FINE))
        draw(ImageDraw.Draw(big), W * FINE, H * FINE)
        sheet.paste(big.resize((W, H), Image.LANCZOS), (0, H * n))
    sheet.save(OUT, lossless=True)
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
