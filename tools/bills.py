"""Prints the sheet of bills pasted on a barri's walls and lampposts
(docs/specs/barri-style.md, Bills): lost dogs, rooms to let with strips to tear off,
concerts, lessons. Made up, all of them: no real name, number or date. What they say
stays as it is, as signs in a street do.

Run: python tools/bills.py   (writes world/textures/bills.webp; StreetBills.CELLS)"""

import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "world" / "textures" / "bills.webp"
FONT = ROOT / "ui" / "fonts" / "BricolageGrotesque.ttf"
CELLS = (4, 3)
CELL = (224, 316)  # px
SCALE = 3  # drawn larger, then brought down
PAD = 5  # px round each, see-through
INK = "#2b2a2c"
PAPER = "#efe9dc"


class Bill:
    def __init__(self, paper: str) -> None:
        self.w, self.h = (CELL[0] - PAD * 2) * SCALE, (CELL[1] - PAD * 2) * SCALE
        self.im = Image.new("RGBA", (self.w, self.h), paper)
        self.d = ImageDraw.Draw(self.im)

    def at(self, x: float, y: float) -> tuple[float, float]:
        return x * self.w, y * self.h

    def text(self, line: str, y: float, high: float, color: str = INK, x: float = 0.5, wide: float = 0.9) -> None:
        """`line` centered at `x`, as `high` as that or as wide as it may be."""
        size = high * self.h
        font = _font(size)
        long = self.d.textlength(line, font=font)
        if long > wide * self.w:
            font = _font(size * wide * self.w / long)
        self.d.text(self.at(x, y), line, font=font, fill=color, anchor="mm")

    def box(self, x0: float, y0: float, x1: float, y1: float, color: str) -> None:
        self.d.rectangle([*self.at(x0, y0), *self.at(x1, y1)], fill=color)

    def ball(self, x: float, y: float, r: float, color: str, tall: float = 1.0) -> None:
        cx, cy = self.at(x, y)
        r *= self.w
        self.d.ellipse([cx - r, cy - r * tall, cx + r, cy + r * tall], fill=color)

    def shape(self, points: list[tuple[float, float]], color: str) -> None:
        self.d.polygon([self.at(*p) for p in points], fill=color)

    def lines(self, y: float, many: int, color: str = "#8d8880") -> None:
        """Small print nobody reads."""
        rng = random.Random(f"{y} {many}")
        for k in range(many):
            half = rng.uniform(0.24, 0.4)
            self.box(0.5 - half, y + k * 0.035, 0.5 + half, y + k * 0.035 + 0.011, color)

    def strips(self, gone: tuple[int, ...]) -> None:
        """Cut at the foot into strips with a number on each, some of them taken."""
        many = 7
        for k in range(many):
            x0, x1 = k / many, (k + 1) / many
            if k in gone:
                self.d.rectangle([*self.at(x0, 0.8), *self.at(x1, 1.0)], fill=(0, 0, 0, 0))
            else:
                self.box(x0 + 0.055, 0.83, x1 - 0.055, 0.97, "#9a958c")
            self.box(x0 - 0.003, 0.8, x0 + 0.003, 1.0, "#a9a398")


def _font(size: float) -> ImageFont.FreeTypeFont:
    font = ImageFont.truetype(str(FONT), max(6, round(size)))
    font.set_variation_by_axes([min(96, max(12, size / SCALE)), 780, 100])
    return font


def _dog(b: Bill, x: float, y: float, s: float, coat: str, ear: str) -> None:
    b.ball(x, y, s, coat, 1.05)
    for side in (-1, 1):
        b.ball(x + side * s * 0.95, y - s * 0.05, s * 0.36, ear, 1.9)
        b.ball(x + side * s * 0.38, y - s * 0.12, s * 0.11, INK)
    b.ball(x, y + s * 0.34, s * 0.45, "#e9dcc3", 0.75)
    b.ball(x, y + s * 0.2, s * 0.17, INK, 0.75)


def _cat(b: Bill, x: float, y: float, s: float, coat: str) -> None:
    t = s * b.w / b.h
    for side in (-1, 1):
        b.shape([(x + side * s * 0.95, y - t * 0.3), (x + side * s * 0.85, y - t * 1.5), (x + side * s * 0.2, y - t * 0.8)], coat)
    b.ball(x, y, s, coat, 0.88)
    for side in (-1, 1):
        b.ball(x + side * s * 0.42, y - t * 0.1, s * 0.17, "#d7d36a")
        b.ball(x + side * s * 0.42, y - t * 0.1, s * 0.07, INK, 2.0)
    b.ball(x, y + t * 0.25, s * 0.09, "#d98a86", 0.7)


def lost_dog() -> Bill:
    b = Bill(PAPER)
    b.box(0, 0, 1, 0.2, "#c8402f")
    b.text("ES BUSCA", 0.1, 0.14, PAPER)
    b.box(0.14, 0.25, 0.86, 0.66, "#a9c3c9")
    _dog(b, 0.5, 0.46, 0.2, "#b98250", "#6f4a2c")
    b.text("«CROQUETA»", 0.74, 0.085)
    b.text("és molt bona noia", 0.82, 0.055)
    b.lines(0.89, 2)
    return b


def lost_cat() -> Bill:
    b = Bill("#f2ecd9")
    b.text("SE HA PERDIDO", 0.09, 0.1)
    b.box(0.14, 0.17, 0.86, 0.6, "#d9c9a8")
    _cat(b, 0.5, 0.42, 0.23, "#3a3a40")
    b.text("DON GATO", 0.68, 0.1, "#c8402f")
    b.text("no responde a nada", 0.77, 0.055)
    b.lines(0.84, 3)
    return b


def room() -> Bill:
    b = Bill("#f4f1e8")
    b.text("LLOGO", 0.11, 0.14)
    b.text("HABITACIÓ", 0.26, 0.14)
    b.text("amb finestra (petita)", 0.4, 0.06)
    b.lines(0.5, 6)
    b.strips((1, 4, 5))
    return b


def guitar() -> Bill:
    b = Bill("#f3d774")
    b.text("CLASSES DE", 0.09, 0.1)
    b.text("GUITARRA", 0.2, 0.13)
    b.shape([(0.47, 0.3), (0.53, 0.3), (0.53, 0.5), (0.47, 0.5)], "#5a3620")
    b.ball(0.5, 0.52, 0.1, "#a8632f")
    b.ball(0.5, 0.625, 0.135, "#a8632f", 0.9)
    b.ball(0.5, 0.56, 0.042, INK)
    b.text("els veïns encara em parlen", 0.765, 0.045)
    b.strips((0, 2))
    return b


def concert() -> Bill:
    b = Bill("#1f3c5b")
    b.ball(0.5, 0.36, 0.33, "#ef7d3b")
    for k in range(5):
        b.box(0, 0.38 + k * 0.045, 1, 0.38 + k * 0.045 + 0.008 + k * 0.004, "#1f3c5b")
    b.text("RUMBA", 0.68, 0.17, "#f4e6c8")
    b.text("A LA FRESCA", 0.8, 0.09, "#ef7d3b")
    b.lines(0.89, 2, "#7f93a6")
    return b


def vermouth() -> Bill:
    b = Bill("#b8322c")
    b.text("DIUMENGE", 0.1, 0.08, "#f4e6c8")
    b.text("VERMUT", 0.22, 0.17, "#f4e6c8")
    b.shape([(0.28, 0.36), (0.72, 0.36), (0.64, 0.76), (0.36, 0.76)], "#f4e6c8")
    b.shape([(0.31, 0.45), (0.69, 0.45), (0.63, 0.74), (0.37, 0.74)], "#7c2a1c")
    b.ball(0.5, 0.47, 0.085, "#8a9a3c")
    b.ball(0.53, 0.465, 0.026, "#c8402f")
    b.text("I CANÇONS", 0.87, 0.09, "#f4e6c8")
    return b


def castellers() -> Bill:
    b = Bill("#e7d8b6")
    shirt = "#7b2d4b"
    for level, many in enumerate((4, 3, 2, 1)):
        for k in range(many):
            x, y = 0.5 + (k - (many - 1) / 2) * 0.17, 0.72 - level * 0.125
            b.ball(x, y + 0.03, 0.08, shirt, 1.1)
            b.ball(x, y - 0.045, 0.042, "#c98f66")
    b.text("DIADA", 0.13, 0.13, shirt)
    b.text("CASTELLERA", 0.87, 0.12, shirt)
    b.lines(0.94, 1)
    return b


def noise() -> Bill:
    b = Bill("#f6f2e6")
    b.ball(0.5, 0.36, 0.34, "#c8402f")
    b.ball(0.5, 0.36, 0.26, "#f6f2e6")
    b.shape([(0.33, 0.32), (0.45, 0.32), (0.6, 0.22), (0.6, 0.5), (0.45, 0.4), (0.33, 0.4)], INK)
    b.shape([(0.3, 0.2), (0.35, 0.17), (0.72, 0.52), (0.67, 0.55)], "#c8402f")
    b.text("VOLEM", 0.69, 0.12)
    b.text("DORMIR", 0.81, 0.14)
    b.text("els veïns i les veïnes", 0.92, 0.05)
    return b


def movers() -> Bill:
    b = Bill("#f0c419")
    b.text("PORTES", 0.13, 0.17)
    b.shape([(0.12, 0.3), (0.64, 0.3), (0.64, 0.58), (0.12, 0.58)], INK)
    b.shape([(0.66, 0.38), (0.8, 0.38), (0.9, 0.49), (0.9, 0.58), (0.66, 0.58)], INK)
    for x in (0.28, 0.76):
        b.ball(x, 0.59, 0.07, "#f0c419")
        b.ball(x, 0.59, 0.05, INK)
    b.text("Y MUDANZAS", 0.74, 0.11)
    b.text("también sofás", 0.86, 0.07)
    return b


def jumble() -> Bill:
    b = Bill("#4f8a78")
    b.text("MERCAT", 0.13, 0.15, "#f4e6c8")
    b.text("DE SEGONA MÀ", 0.25, 0.09, "#f3d774")
    for x, y, s, color in ((0.3, 0.5, 0.13, "#ef7d3b"), (0.62, 0.46, 0.17, "#f3d774"), (0.52, 0.66, 0.14, "#c8402f")):
        b.box(x - s, y - s * 0.55, x + s, y + s * 0.55, color)
        b.box(x - s * 0.7, y - s * 0.3, x + s * 0.7, y + s * 0.3, "#e9dcc3")
    b.text("dissabte, a la plaça", 0.86, 0.07, "#f4e6c8")
    return b


def foam() -> Bill:
    b = Bill("#e9b7a4")
    for k in range(9):
        a = math.tau * k / 9
        tip = [(0.5 + math.cos(a + off) * r, 0.42 + math.sin(a + off) * r * 0.7) for off, r in ((-0.13, 0.14), (0, 0.44), (0.13, 0.14))]
        b.shape(tip, "#c8402f")
    b.ball(0.5, 0.42, 0.17, "#1f3c5b")
    b.text("BALL", 0.42, 0.09, "#f4e6c8", wide=0.28)
    b.text("D'ESCUMA", 0.78, 0.13, "#1f3c5b")
    b.text("porta tovallola", 0.9, 0.065, "#1f3c5b")
    return b


def sitter() -> Bill:
    b = Bill("#dfe8e4")
    b.text("PASSEJO", 0.1, 0.13, "#33609a")
    b.text("GOSSOS", 0.22, 0.13, "#33609a")
    _dog(b, 0.34, 0.46, 0.13, "#e6ddcc", "#b98250")
    _dog(b, 0.68, 0.5, 0.15, "#55504e", "#2f2c2c")
    b.text("i ells em passegen a mi", 0.71, 0.055)
    b.strips((3, 6))
    return b


BILLS = (lost_dog, lost_cat, room, guitar, concert, vermouth, castellers, noise, movers, jumble, foam, sitter)


def main() -> None:
    sheet = Image.new("RGBA", (CELL[0] * CELLS[0], CELL[1] * CELLS[1]), (0, 0, 0, 0))
    for n, make in enumerate(BILLS):
        small = make().im.resize((CELL[0] - PAD * 2, CELL[1] - PAD * 2), Image.LANCZOS)
        sheet.paste(small, (n % CELLS[0] * CELL[0] + PAD, n // CELLS[0] * CELL[1] + PAD))
    sheet.save(OUT, quality=90)
    print(f"wrote {OUT.relative_to(ROOT)}, {OUT.stat().st_size // 1024} KB")


if __name__ == "__main__":
    main()
