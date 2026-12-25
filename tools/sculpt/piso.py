"""The flat the first walk starts from (docs/specs/cutscenes.md, The piso),
into view/models/piso.glb. An invented Gràcia flat: nobody's home. What
PoLR 1's intro had in it, it has too.

    python tools/sculpt/piso.py [samples]
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import bone, box as sbox, carve, egg, melt, ring, smooth, tube as stube  # noqa: E402
from room import RNG, Room, bpy, np, rgb, turn, v  # noqa: E402

OUT = Path(__file__).resolve().parent.parent.parent / "view" / "models" / "piso.glb"

LEFT, RIGHT, BACK, FRONT, TALL = -3.0, 3.0, -2.6, 2.1, 3.0
RAIL = 2.35
TILES, KILIM = 2.0, 3.0  # what view/shaders/film_room.gdshader draws itself
DOOR_X, DOOR_W, DOOR_H = 2.2, 0.9, 2.12
BALCONY_Z, BALCONY_W, BALCONY_H = -0.55, 1.5, 2.35

WALL, FRIEZE, TRIM = "#ecd2a6", "#f6e7c9", "#fbf3e2"
WOOD, DARK_WOOD, WALNUT = "#9a6038", "#5f3a24", "#6e4329"
TEAL, TEAL_DEEP = "#2f7f86", "#27696f"
MUSTARD, BRICK, CREAM, NAVY = "#e0a030", "#b9462f", "#f3e6cd", "#2c3e63"
LEAF, LEAF_DARK = "#4f8a45", "#33683a"
BRASS = "#d19e4c"
TERRACOTTA = "#c4643c"
SHUTTER = "#3f7f63"


def striped(p):
    """PoLR 1's wallpaper: a two-tone stripe with a small diamond between."""
    out = np.tile(rgb(WALL), (len(p), 1))
    return out


def walls(r):
    # floor: a slab the game tiles, so it only needs points for the light
    r.box((0, -0.05, (BACK + FRONT) / 2), (6.0, 0.1, FRONT - BACK), "#c9ab8b", cut=0.09, gloss=TILES)
    # the kilim: the game weaves it
    r.box((-0.5, 0.008, -0.72), (2.5, 0.016, 1.56), "#a8674a", cut=0.09, gloss=KILIM)
    for s in (-1, 1):
        for i in range(52):
            z = -0.72 - 0.76 + 1.52 * i / 51
            r.tube([v(-0.5 + s * 1.25, 0.01, z), v(-0.5 + s * 1.33, 0.004, z + 0.008 * np.sin(i * 2.7))], 0.0045, CREAM, 4)
    cut = 0.12
    # the back wall round the door
    lo, hi = DOOR_X - DOOR_W / 2, DOOR_X + DOOR_W / 2
    for x0, x1, y0, y1 in ((LEFT, lo, 0, TALL + 0.25), (hi, RIGHT, 0, TALL + 0.25), (lo, hi, DOOR_H, TALL + 0.25)):
        r.box(((x0 + x1) / 2, (y0 + y1) / 2, BACK - 0.06), (x1 - x0, y1 - y0, 0.12), WALL, cut=cut)
    # the left wall round the balcony doors
    z0, z1 = BALCONY_Z - BALCONY_W / 2, BALCONY_Z + BALCONY_W / 2
    for a, b, y0, y1 in ((BACK, z0, 0, TALL + 0.25), (z1, FRONT, 0, TALL + 0.25), (z0, z1, BALCONY_H, TALL + 0.25)):
        r.box((LEFT - 0.12, (y0 + y1) / 2, (a + b) / 2), (0.24, y1 - y0, b - a), WALL, cut=cut)
    r.box((RIGHT + 0.06, (TALL + 0.25) / 2, (BACK + FRONT) / 2), (0.12, TALL + 0.25, FRONT - BACK), WALL, cut=cut)
    # skirting and picture rail
    for y, h, d, c in ((0.07, 0.14, 0.024, TRIM), (0.147, 0.016, 0.034, TRIM), (RAIL, 0.045, 0.035, TRIM), (RAIL - 0.03, 0.02, 0.022, "#e3cfa9")):
        for x0, x1 in ((LEFT, lo - 0.09), (hi + 0.09, RIGHT)):
            if y > 1:  # over the door it runs on
                if x0 != LEFT:
                    continue
                x1 = RIGHT
            r.box(((x0 + x1) / 2, y, BACK + d / 2), (x1 - x0, h, d), c, cut=0.16)
        r.box((RIGHT - d / 2, y, (BACK + FRONT) / 2), (d, h, FRONT - BACK), c, cut=0.16)
        for a, b in ((BACK, z0 - 0.08), (z1 + 0.08, FRONT)):
            r.box((LEFT + d / 2, y, (a + b) / 2), (d, h, b - a), c, cut=0.16)
    # the wallpaper, in paper-thin strips, and the plain frieze over the rail
    x = LEFT + 0.09
    i = 0
    while x < RIGHT - 0.05:
        top = RAIL - 0.04
        low = DOOR_H + 0.1 if lo - 0.1 < x < hi + 0.1 else 0.155
        r.box((x, (top + low) / 2, BACK + 0.0012), (0.036, top - low, 0.0024), "#e2bd87", cut=0.16)
        y = low + 0.1 + (0.11 if i % 2 else 0.0)
        while y < top - 0.05:
            q = v(x + 0.075, y, BACK + 0.0015)
            r.add([q + v(0, 0.022, 0), q + v(-0.015, 0, 0), q - v(0, 0.022, 0), q + v(0.015, 0, 0)], [[0, 1, 2, 3]], "#d9a96b")
            y += 0.22
        x += 0.15
        i += 1
    # beams, and the shallow brick vaults between them: volta catalana
    beams = [-3.0, -1.8, -0.6, 0.6, 1.8, 3.0]
    for b in beams:
        r.box((b, TALL - 0.05, (BACK + FRONT) / 2), (0.15, 0.2, FRONT - BACK), DARK_WOOD, 0.015)
    for a, b in zip(beams, beams[1:]):
        n, m = 14, 24
        pts, faces = [], []
        for i in range(n + 1):
            u = i / n
            for j in range(m + 1):
                pts.append((a + 0.07 + (b - a - 0.14) * u, TALL + 0.17 * np.sin(np.pi * u), BACK + (FRONT - BACK) * j / m))
        for i in range(n):
            for j in range(m):
                k = i * (m + 1) + j
                faces.append([k, k + 1, k + m + 2, k + m + 1])
        r.add(pts, faces, lambda p: rgb(CREAM) * (0.95 + 0.05 * (np.floor((p[:, 2] - BACK) / 0.19) % 2))[:, None])


def balcony(r):
    """French doors, shutters folded back, and a bit of the house opposite."""
    z0, z1 = BALCONY_Z - BALCONY_W / 2, BALCONY_Z + BALCONY_W / 2
    x = LEFT
    for z in (z0, z1):
        r.box((x + 0.012, BALCONY_H / 2, z), (0.05, BALCONY_H + 0.1, 0.11), TRIM, 0.01)
    r.box((x + 0.012, BALCONY_H + 0.03, BALCONY_Z), (0.06, 0.13, BALCONY_W + 0.2), TRIM, 0.012)
    r.box((x - 0.1, 0.012, BALCONY_Z), (0.3, 0.03, BALCONY_W), "#e6dccb", 0.008)
    # two leaves, one ajar
    for hinge, way, open_ in ((z0 + 0.06, 1, 0.0), (z1 - 0.06, -1, 0.0)):
        w = BALCONY_W / 2 - 0.07
        c = v(x - 0.09, 0, hinge + way * w / 2)
        for dz in (-w / 2 + 0.035, w / 2 - 0.035):
            r.box(c + v(0, BALCONY_H / 2, dz), (0.045, BALCONY_H - 0.04, 0.07), TRIM, 0.01)
        for y, h in ((0.34, 0.6), (BALCONY_H - 0.06, 0.09), (1.2, 0.035), (1.78, 0.035)):
            r.box(c + v(0, y, 0), (0.04, h, w - 0.06), TRIM, 0.008)
        r.box(c + v(0.024, 0.34, 0), (0.012, 0.42, w - 0.22), "#efe3cb", 0.01)
        r.box(c + v(0.035, 1.05, way * (w / 2 - 0.035)), (0.02, 0.13, 0.022), BRASS, 0.006, gloss=0.6)
    # the rail outside, its geraniums, the house across the street
    for i in range(17):
        z = z0 - 0.25 + (BALCONY_W + 0.5) * i / 16
        r.tube([v(x - 0.72, 0.05, z), v(x - 0.72, 0.95, z)], 0.008, "#2a2c30", 6)
    r.box((x - 0.72, 0.97, BALCONY_Z), (0.05, 0.03, BALCONY_W + 0.6), "#2a2c30", 0.008)
    r.box((x - 0.48, -0.04, BALCONY_Z), (0.6, 0.08, BALCONY_W + 0.7), "#cdbfa8", 0.01)
    r.box((x - 0.62, 0.82, BALCONY_Z - 0.35), (0.16, 0.15, 0.6), TERRACOTTA, 0.02)
    for i in range(46):
        q = v(x - 0.62 + RNG.normal(0, 0.05), 0.95 + abs(RNG.normal(0, 0.07)), BALCONY_Z - 0.35 + RNG.uniform(-0.28, 0.28))
        r.lathe(q, [(0.001, -0.02), (0.024, 0.0), (0.02, 0.018), (0.001, 0.026)], ["#d8323a", "#e2474b", LEAF, LEAF_DARK][i % 4], 7)
    r.lit = 0.16
    r.box((x - 6.0, -2.0, 0), (0.3, 11.6, 16), "#e9b978", 0, cut=0.8)
    for y in (-0.6, 2.3):
        for z in (-5.4, -3.2, -1.0, 1.2, 3.4):
            r.box((x - 5.83, y + 0.5, z), (0.08, 1.9, 1.0), "#8a5a3c", 0.02)
            for s in (-1, 1):
                r.box((x - 5.8, y + 0.5, z + s * 0.62), (0.06, 1.9, 0.42), SHUTTER, 0.02)
            r.box((x - 5.6, y - 0.55, z), (0.5, 0.1, 1.5), "#d9c4a0", 0.02)
            for k in range(9):
                r.box((x - 5.38, y - 0.1, z - 0.7 + k * 0.175), (0.02, 0.8, 0.02), "#2a2c30", 0)
    r.lit = 0.0
    # curtains, tied back
    r.tube([v(x + 0.13, BALCONY_H + 0.2, z0 - 0.3), v(x + 0.13, BALCONY_H + 0.2, z1 + 0.3)], 0.014, BRASS, gloss=0.6)
    for z, way in ((z0 - 0.12, 1), (z1 + 0.12, -1)):

        def drape(p, z=z, way=way):
            t = np.clip((BALCONY_H + 0.18 - p[:, 1]) / (BALCONY_H + 0.1), 0, 1)
            pinch = np.exp(-(((t - 0.62) / 0.13) ** 2))
            half = 0.2 - 0.12 * pinch + 0.02 * t
            mid = z - way * 0.03 * pinch
            wave = 0.02 * np.sin((p[:, 2] - mid) / half * 13.0)
            d = np.maximum(np.abs(p[:, 0] - (x + 0.13) - wave) - 0.022 - 0.02 * pinch, np.abs(p[:, 2] - mid) - half)
            return np.maximum(d, np.abs(p[:, 1] - (BALCONY_H + 0.2) / 2 - 0.01) - (BALCONY_H + 0.16) / 2) * 0.7

        r.field(drape, (x + 0.02, 0.0, z - 0.3), (x + 0.24, BALCONY_H + 0.25, z + 0.3), 0.017, 6000, "#dfe9e2")
        r.tube([v(x + 0.13 + 0.065 * np.cos(a), 0.95, z - way * 0.03 + 0.1 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 13)], 0.011, MUSTARD)


def door(r):
    lo, hi = DOOR_X - DOOR_W / 2, DOOR_X + DOOR_W / 2
    for x in (lo - 0.045, hi + 0.045):
        r.box((x, DOOR_H / 2, BACK + 0.02), (0.1, DOOR_H + 0.04, 0.06), TRIM, 0.012)
        r.box((x, 0.1, BACK + 0.026), (0.116, 0.2, 0.07), TRIM, 0.01)
    r.box((DOOR_X, DOOR_H + 0.06, BACK + 0.024), (DOOR_W + 0.24, 0.13, 0.07), TRIM, 0.012)
    r.box((DOOR_X, DOOR_H + 0.135, BACK + 0.035), (DOOR_W + 0.3, 0.03, 0.1), TRIM, 0.01)
    # the leaf: hinged on the right, it swings into the flat
    r.begin("Door")
    z = BACK - 0.03
    face = "#3d7a6a"
    r.box((DOOR_X, DOOR_H / 2, z), (DOOR_W - 0.02, DOOR_H - 0.01, 0.05), face, 0.008)
    for y, h in ((0.5, 0.62), (1.42, 0.98)):
        for dx in (-0.2, 0.2):
            for side in (-1, 1):
                r.box((DOOR_X + dx, y, z + side * 0.027), (0.29, h, 0.014), "#336a5b", 0.006)
                r.box((DOOR_X + dx, y, z + side * 0.034), (0.21, h - 0.09, 0.018), "#478a78", 0.014)
    r.box((lo + 0.075, 1.02, z + 0.03), (0.05, 0.19, 0.014), BRASS, 0.006, gloss=0.6)
    r.tube([v(lo + 0.075, 1.04, z + 0.03), v(lo + 0.075, 1.04, z + 0.075), v(lo + 0.19, 1.035, z + 0.078)], 0.011, BRASS, gloss=0.6)
    r.lathe((DOOR_X, 1.55, z + 0.026), [(0.001, 0.0), (0.02, 0.0), (0.02, 0.012), (0.001, 0.014)], BRASS, rot=turn(rx=np.pi / 2), gloss=0.6)
    r.end()
    # the landing: tiles, a sunny wall, a neighbor's mat
    r.box((DOOR_X, -0.05, BACK - 1.2), (2.6, 0.1, 2.3), "#d8b48c", 0, cut=0.2)
    r.box((DOOR_X, 1.5, BACK - 2.35), (2.6, 3.2, 0.1), "#f7dfae", 0, cut=0.2)
    r.box((DOOR_X, 0.45, BACK - 2.29), (2.6, 0.9, 0.03), "#4d9a8f", 0.0, cut=0.2)
    r.box((DOOR_X, 0.92, BACK - 2.28), (2.6, 0.05, 0.05), TRIM, 0.01)
    for x in (DOOR_X - 1.3, DOOR_X + 1.3):
        r.box((x, 1.5, BACK - 1.25), (0.1, 3.2, 2.2), "#f7dfae", 0, cut=0.25)


def sofa(r):
    """Second-hand, teal, and shaped by the same person every day."""
    x, z = -1.6, -1.98
    r.box((x, 0.2, z), (1.96, 0.2, 0.84), TEAL_DEEP, 0.05, seg=3)
    for dx in (-0.88, 0.88):
        for dz in (-0.32, 0.32):
            r.lathe((x + dx, 0, z + dz), [(0.001, 0), (0.018, 0), (0.028, 0.11), (0.001, 0.11)], WALNUT, 12)
    r.cushion((x, 0.6, z - 0.34), (0.96, 0.33, 0.15), TEAL, turn(rx=-0.1), 0.3, seed=2)
    for side in (-1, 1):
        r.cushion((x + side * 0.99, 0.42, z + 0.02), (0.13, 0.27, 0.44), TEAL, None, 0.3, seed=side)
        r.cushion((x + side * 0.99, 0.655, z + 0.03), (0.155, 0.085, 0.45), TEAL, None, 0.42, seed=side + 3)
        r.cushion((x + side * 0.435, 0.385, z + 0.06), (0.43, 0.1, 0.4), "#378b92", None, 0.3, 0.22 if side < 0 else 0.1, seed=side + 5)
        r.cushion((x + side * 0.43, 0.67, z - 0.17), (0.41, 0.22, 0.1), "#378b92", turn(rx=-0.24, rz=side * 0.02), 0.45, seed=side + 8)
    stripes = lambda p: np.where((np.floor(p[:, 1] * 22) % 3 == 0)[:, None], rgb(BRICK), np.where((np.floor(p[:, 1] * 22) % 3 == 1)[:, None], rgb(CREAM), rgb(MUSTARD)))  # noqa: E731
    r.cushion((x - 0.68, 0.64, z + 0.06), (0.2, 0.2, 0.08), MUSTARD, turn(rx=-0.35, ry=0.35, rz=0.2), 0.55, seed=11)
    r.cushion((x + 0.62, 0.63, z + 0.04), (0.19, 0.19, 0.08), stripes, turn(rx=-0.38, ry=-0.3, rz=-0.12), 0.55, seed=12)

    # a crocheted blanket sliding off the left arm
    def throw(p):
        q = p - v(x - 0.99, 0, z + 0.1)
        over = sbox(q, (0, 0.4, 0), (0.185, 0.352, 0.25), 0.1)
        inner = sbox(q, (0, 0.36, 0), (0.17, 0.375, 0.6), 0.1)
        d = np.maximum(over, -inner)
        low = 0.2 + 0.05 * np.sin(q[:, 2] * 9.0) + 0.08 * (q[:, 0] > 0)
        return np.maximum(d, low - q[:, 1]) - 0.004 * np.sin(q[:, 2] * 34.0) * np.sin(q[:, 1] * 30.0)

    def squares(p):
        k = (np.floor(p[:, 2] / 0.085) + np.floor(p[:, 1] / 0.085) + np.floor(p[:, 0] / 0.085)).astype(int) % 5
        return np.array([rgb(c) for c in (CREAM, "#d9694f", MUSTARD, "#7fae9b", "#8a5f9e")])[k]

    r.field(throw, (x - 1.25, 0.1, z - 0.25), (x - 0.74, 0.82, z + 0.45), 0.012, 9000, squares)


def lamp(r):
    at = v(0.12, 0, -2.2)
    for k in range(3):
        a = k * 2.094 + 0.5
        r.tube([at + v(np.cos(a) * 0.24, 0, np.sin(a) * 0.2), at + v(0, 1.16, 0)], [0.014, 0.012], WALNUT, 8)
    r.lathe(at, [(0.001, 1.12), (0.03, 1.13), (0.03, 1.19), (0.012, 1.2), (0.012, 1.32), (0.001, 1.32)], BRASS, gloss=0.6)
    r.lathe(at, [(0.235, 1.24), (0.16, 1.56), (0.156, 1.56), (0.231, 1.24)], "#ffe3ab", 28)


def side_table(r):
    """The morning's coffee, and Tuesday's."""
    at = v(-0.12, 0, -1.78)
    r.lathe(at, [(0.001, 0.44), (0.225, 0.44), (0.235, 0.455), (0.225, 0.47), (0.001, 0.47)], "#a8683d", 32)
    for k in range(3):
        a = k * 2.094 + 0.2
        r.tube([at + v(np.cos(a) * 0.2, 0, np.sin(a) * 0.2), at + v(np.cos(a) * 0.09, 0.44, np.sin(a) * 0.09)], 0.014, WALNUT)
    # a moka pot
    m = at + v(-0.09, 0.47, -0.06)
    steel = "#b9bcc0"
    r.lathe(m, [(0.001, 0), (0.05, 0), (0.054, 0.012), (0.04, 0.075), (0.043, 0.082), (0.054, 0.15), (0.054, 0.155), (0.001, 0.178)], steel, 8, gloss=0.8)
    r.lathe(m, [(0.001, 0.175), (0.01, 0.178), (0.011, 0.192), (0.001, 0.198)], "#23252a", 10)
    r.tube([m + v(-0.05, 0.14, 0), m + v(-0.095, 0.145, 0), m + v(-0.09, 0.06, 0)], 0.008, "#23252a")
    for q, c in ((v(0.08, 0.47, 0.05), BRICK), (v(0.02, 0.47, 0.13), "#e8e2d4")):
        q = at + q
        r.lathe(q, [(0.001, 0.004), (0.03, 0), (0.036, 0.01), (0.036, 0.075), (0.032, 0.075), (0.031, 0.06), (0.001, 0.058)], c, 20, gloss=0.4)
        r.tube([q + v(0.034, 0.06, 0), q + v(0.058, 0.055, 0), q + v(0.056, 0.022, 0), q + v(0.034, 0.018, 0)], 0.006, c)
        r.lathe(q, [(0.001, 0.0595), (0.031, 0.0592)], "#3a2014", 20)
    # magazines on the floor under it
    for i, c in enumerate((NAVY, "#e4d6b8", BRICK, "#6f9f8c")):
        r.box(at + v(0.0, 0.008 + i * 0.013, 0.02), (0.21, 0.012, 0.28), c, 0.003, turn(ry=0.3 * np.sin(i * 2.0)))


def shelf(r):
    """Between the lamp and the coats: read, half read, meant to read."""
    x, w, d = 0.86, 0.78, 0.26
    z = BACK + d / 2 + 0.01
    for dx in (-w / 2, w / 2):
        r.box((x + dx, 0.66, z), (0.028, 1.32, d), WOOD, 0.006)
    levels = [0.05, 0.37, 0.69, 1.0, 1.31]
    for y in levels:
        r.box((x, y, z), (w, 0.028, d), WOOD, 0.006)
    r.box((x, 0.66, z - d / 2 + 0.008), (w, 1.3, 0.012), "#7a4a2b", 0)
    inks = [BRICK, NAVY, MUSTARD, "#3f7f63", CREAM, "#d9694f", "#7a4b7d", "#c9b48c", "#32506e", "#94302b", "#e6c9a0", "#517a87"]
    for row, y in enumerate(levels[:4]):
        px = x - w / 2 + 0.03
        stop = x + w / 2 - (0.24 if row in (1, 3) else 0.05)
        while px < stop:
            t, h = RNG.uniform(0.018, 0.045), RNG.uniform(0.17, 0.27)
            lean = -0.2 if RNG.random() < 0.09 else 0.0
            c = inks[RNG.integers(len(inks))]
            deep = RNG.uniform(0.15, 0.2)
            at = v(px + t / 2 + (0.02 if lean else 0), y + 0.014 + h / 2, z + d / 2 - deep / 2 - 0.02)
            r.box(at, (t, h, deep), c, 0.004, turn(rz=lean))
            if t > 0.026:
                for dy in (-0.3, 0.32):
                    r.box(at + v(0, dy * h, deep / 2), (t * 0.8, 0.007, 0.002), "#e9c46a", 0, turn(rz=lean))
            px += t + 0.002 + (0.05 if lean else 0)
    # a stack lying down, a radio, a porró nobody uses, a small photo's frame
    for i in range(4):
        r.box((x + 0.25, levels[1] + 0.03 + i * 0.032, z + 0.02), (0.18 - i * 0.012, 0.03, 0.2), inks[(i * 5 + 1) % 12], 0.004, turn(ry=0.1 * (i % 2)))
    q = v(x + 0.24, levels[3] + 0.014, z + 0.03)
    r.lathe(q, [(0.001, 0), (0.06, 0), (0.066, 0.02), (0.05, 0.08), (0.016, 0.13), (0.014, 0.2), (0.02, 0.205), (0.001, 0.204)], "#8fb8a2", 20, gloss=0.8)
    r.tube([q + v(0.045, 0.06, 0), q + v(0.12, 0.16, 0)], [0.014, 0.003], "#8fb8a2", gloss=0.8)
    top = levels[4] + 0.014
    r.box((x - 0.2, top + 0.085, z + 0.02), (0.28, 0.17, 0.11), "#c85a3e", 0.025, turn(ry=0.12), seg=3)
    r.box((x - 0.245, top + 0.085, z + 0.082), (0.14, 0.12, 0.008), "#e9d9b6", 0.004, turn(ry=0.12))
    r.lathe((x - 0.115, top + 0.11, z + 0.065), [(0.001, 0), (0.026, 0), (0.024, 0.014), (0.001, 0.014)], CREAM, rot=turn(rx=np.pi / 2, ry=0.12))
    r.tube([v(x - 0.08, top + 0.16, z), v(x + 0.0, top + 0.44, z - 0.04)], 0.0035, "#c9ccd0", gloss=0.8)
    r.box((x + 0.06, top + 0.075, z + 0.03), (0.12, 0.15, 0.014), DARK_WOOD, 0.004, turn(rx=-0.15, ry=-0.2))
    pot(r, v(x + 0.28, top, z), 0.065, 0.11, "#e8e2d4")
    for i in range(14):
        a = i * 2.4
        reach = 0.1 + 0.02 * (i % 4)
        r.leaf(v(x + 0.28, top + 0.11, z), v(np.cos(a), 0.75 - 0.1 * (i % 3), np.sin(a) * 0.7 + 0.25), v(0, 1, 0), reach + 0.08, [LEAF, "#6ba353"][i % 2], 0.6, wide=0.3)
    # and a pothos going its own way down the side
    for k, side in enumerate((0.385, 0.33)):
        p = [v(x + side + 0.02 * np.sin(i * 1.3 + k), top + 0.1 - i * 0.085, z + 0.13 + 0.015 * np.sin(i + k)) for i in range(9 - k * 3)]
        r.tube(p, 0.003, LEAF_DARK, 5)
        for i, q in enumerate(p[1:]):
            r.leaf(q, v(0.7 * (-1) ** i, -0.5, 0.6), v(0, 0.4, 1), 0.085, [LEAF, "#7fb35e"][(i + k) % 2], 0.2, wide=0.45)


def pot(r, at, rad, h, color):
    r.lathe(at, [(0.001, 0), (rad * 0.72, 0), (rad, h * 0.86), (rad * 1.12, h * 0.86), (rad * 1.12, h), (rad * 0.95, h), (rad * 0.92, h * 0.88), (0.001, h * 0.88)], color, 26)
    r.lathe(at, [(0.001, h * 0.9), (rad * 0.93, h * 0.89)], "#4a3226", 20)


def plants(r):
    # the monstera, winning
    at = v(2.62, 0, -0.95)
    pot(r, at, 0.2, 0.34, TERRACOTTA)
    for i in range(13):
        a = i * 2.399 + 0.4
        h = 0.55 + 0.075 * i
        out = 0.34 - 0.012 * i
        tip = at + v(np.cos(a) * out * (0.8 if np.cos(a) > 0 else 1.1), h, np.sin(a) * out)
        r.tube([at + v(0, 0.3, 0), at + v(np.cos(a) * out * 0.35, h * 0.75, np.sin(a) * out * 0.35), tip], [0.011, 0.008, 0.005], LEAF_DARK, 6)
        r.leaf(tip, v(np.cos(a), 0.15, np.sin(a)), v(0, 1, 0), 0.36, [LEAF, LEAF_DARK, "#5d9a4d"][i % 3], 0.5, split=1, wide=0.46)
    # a snake plant by the light
    at = v(-2.7, 0, 0.62)
    pot(r, at, 0.13, 0.24, "#e8e2d4")
    for i in range(11):
        a = i * 2.399
        q = at + v(np.cos(a) * 0.055, 0.2, np.sin(a) * 0.055)
        r.leaf(q, v(np.cos(a) * 0.16, 1, np.sin(a) * 0.16), v(np.cos(a), 0, np.sin(a)), 0.5 + 0.05 * (i % 5), [LEAF_DARK, "#5f8f55", "#a9b96a"][i % 3], 0.04, wide=0.075)


def pictures(r):
    """Hung from the rail. The portrait's canvas is the game's own picture."""
    cord = "#5a3d2c"

    def frame(x, y, w, h, wood, mount, thick=0.045):
        z = BACK + 0.022
        r.box((x, y, z - 0.008), (w, h, 0.012), mount, 0)
        for s in (-1, 1):
            r.box((x + s * (w / 2), y, z), (thick, h + thick, 0.034), wood, 0.01)
            r.box((x, y + s * (h / 2), z), (w + thick, thick, 0.034), wood, 0.01)
        nail = v(x, RAIL + 0.01, BACK + 0.04)
        for s in (-1, 1):
            r.tube([nail, v(x + s * w * 0.36, y + h / 2, BACK + 0.016)], 0.0028, cord, 5)
        r.lathe(nail, [(0.001, -0.01), (0.009, 0), (0.001, 0.01)], BRASS, 8, gloss=0.6)

    frame(-0.72, 1.72, 0.74, 0.86, WALNUT, "#f1e4c8", 0.07)
    r.box((-0.72, 1.72, BACK + 0.017), (0.6, 0.72, 0.006), "#d9a441", 0)
    # the sea, a small abstract, and a photo of someone who is not in it
    frame(-2.24, 1.86, 0.32, 0.4, "#24222a", "#f7f1e2", 0.03)
    z = BACK + 0.0225
    for y, h, c in ((0.07, 0.12, "#9fd0e6"), (-0.02, 0.06, "#377fb0"), (-0.08, 0.06, "#ecd39a")):
        r.box((-2.24, 1.86 + y, z), (0.2, h, 0.004), c, 0)
    r.lathe((-2.19, 1.95, z), [(0.001, 0.003), (0.022, 0.003)], "#f6b63c", 18, rot=turn(rx=np.pi / 2))
    frame(-1.72, 1.96, 0.24, 0.24, BRASS, "#f7f1e2", 0.025)
    for dx, dy, s, c in ((-0.03, 0.02, 0.09, BRICK), (0.03, -0.02, 0.08, "#2f7f86"), (0.01, 0.045, 0.05, MUSTARD)):
        r.lathe((-1.72 + dx, 1.96 + dy, z), [(0.001, 0.003 + s * 0.01), (s / 2, 0.003 + s * 0.01)], c, 20, rot=turn(rx=np.pi / 2))
    frame(-2.66, 1.62, 0.26, 0.34, "#e9dcc0", "#8fb8c4", 0.03)
    r.lathe((-2.66, 1.6, z), [(0.001, 0.004), (0.07, 0.004)], "#f3efe6", 20, rot=turn(rx=np.pi / 2))
    # a clock on the right wall, slow
    c = v(RIGHT - 0.02, 1.95, -0.4)
    spin = turn(rz=np.pi / 2)
    r.lathe(c, [(0.001, 0.0), (0.15, 0.0), (0.16, 0.02), (0.14, 0.035), (0.135, 0.02), (0.001, 0.02)], "#2f7f86", 36, rot=spin)
    r.lathe(c, [(0.001, 0.022), (0.134, 0.022)], CREAM, 36, rot=spin)
    r.box(c + v(-0.026, 0.035, 0), (0.004, 0.08, 0.01), "#23252a", 0)
    r.box(c + v(-0.026, -0.01, 0.045), (0.004, 0.01, 0.1), "#23252a", 0, turn(rx=0.25))


def coats(r):
    """The leash's hook, the raincoat's, the tote bag's."""
    y = 1.58
    r.box((1.42, y, BACK + 0.014), (0.52, 0.075, 0.026), WOOD, 0.008)
    for x in (1.24, 1.45, 1.6):
        r.tube([v(x, y, BACK + 0.025), v(x, y - 0.01, BACK + 0.075), v(x, y + 0.03, BACK + 0.09)], 0.008, BRASS, gloss=0.6)

    def coat(p):
        q = p - v(1.24, y - 0.02, BACK + 0.085)
        t = np.clip(-q[:, 1] / 0.78, 0, 1)
        d = egg(q, (0, -0.05, 0.0), (0.075, 0.075, 0.05))
        body = np.maximum(np.maximum(np.abs(q[:, 0]) - (0.075 + 0.115 * t**0.6), np.abs(q[:, 2]) - 0.05 - 0.02 * t), np.abs(q[:, 1] + 0.42) - 0.36)
        body = body * 0.75 - 0.012 * np.sin(q[:, 0] * 48.0) * t
        d = melt(d, body, 0.05)
        for s in (-1, 1):
            d = melt(d, bone(q, (s * 0.1, -0.12, 0.01), (s * 0.17, -0.52, 0.03), 0.042, 0.05), 0.012)
        d = melt(d, egg(q, (0, -0.08, 0.055), (0.085, 0.07, 0.03)), 0.02)
        return np.maximum(d, -(p[:, 2] - BACK - 0.012))

    navy = lambda p: np.where((p[:, 1] < y - 0.79)[:, None], rgb("#22375a"), rgb("#34527f"))  # noqa: E731
    r.field(coat, (0.98, 0.7, BACK), (1.5, 1.66, BACK + 0.2), 0.011, 7000, navy, 0.45)
    r.tube([v(1.6, y + 0.01, BACK + 0.09), v(1.56, y - 0.3, BACK + 0.06)], 0.007, "#d6c7a2")
    r.tube([v(1.6, y + 0.01, BACK + 0.09), v(1.665, y - 0.3, BACK + 0.06)], 0.007, "#d6c7a2")
    r.cushion((1.61, y - 0.46, BACK + 0.07), (0.115, 0.17, 0.05), "#e9dcbb", None, 0.5, seed=4)
    r.lathe((1.61, y - 0.45, BACK + 0.117), [(0.001, 0.004), (0.045, 0.002)], BRICK, 18, rot=turn(rx=np.pi / 2))


def hers(r):
    """By the door: her basket, her bowl, her ball, and somebody's slipper."""
    at = v(2.45, 0, -1.75)
    # placed clear of the way out
    at = v(0.62, 0, -1.98)
    rim = lambda p: carve(  # noqa: E731
        melt(egg(p, (0, 0.07, 0), (0.33, 0.12, 0.25)), ring(p, (0, 0.13, 0), 0.26, 0.055, None, 1.25), 0.05),
        egg(p, (0, 0.2, 0.05), (0.27, 0.15, 0.2)),
        0.03,
    )
    blue = lambda p: np.where((np.floor(p[:, 1] / 0.016) % 2 == 0)[:, None], rgb("#3a6ea5"), rgb("#457db8"))  # noqa: E731
    r.field(rim, (-0.42, 0.0, -0.34), (0.42, 0.24, 0.34), 0.011, 6000, blue, at=at)
    r.cushion(at + v(0, 0.09, 0.02), (0.25, 0.05, 0.18), CREAM, None, 0.6, 0.3, seed=6)
    r.lathe((1.72, 0, -1.02), [(0.001, 0.012), (0.075, 0.012), (0.085, 0.055), (0.095, 0.055), (0.125, 0), (0.001, 0)], "#d9483b", 28, gloss=0.5)
    r.lathe((1.72, 0, -1.02), [(0.001, 0.045), (0.082, 0.045)], "#9cc7d6", 24, gloss=0.9)
    r.lathe((0.98, 0.04, -1.2), [(0.001 + 0.04 * np.sin(a), -0.04 * np.cos(a)) for a in np.linspace(0, np.pi, 11)], "#c8dc3c", 18)
    slipper = lambda p: carve(melt(egg(p, (0, 0.03, -0.07), (0.05, 0.042, 0.075)), egg(p, (0, 0.012, 0.04), (0.045, 0.018, 0.085)), 0.02), egg(p, (0, 0.055, 0.02), (0.036, 0.045, 0.06)), 0.01)  # noqa: E731
    for q, a in ((v(0.35, 0.0, -1.28), 2.2), (v(2.62, 0.0, -0.98), 0.5)):
        r.field(slipper, (-0.07, -0.02, -0.16), (0.07, 0.09, 0.15), 0.008, 900, "#8a4a62", at=q, rot=turn(ry=a))


def clutter(r):
    # a butane bottle waiting for the man who shouts in the street
    at = v(2.8, 0, -1.3)  # clear of the door
    r.lathe(at, [(0.001, 0), (0.13, 0), (0.14, 0.03), (0.14, 0.4), (0.12, 0.47), (0.05, 0.51), (0.05, 0.53), (0.001, 0.53)], "#ef7a1a", 30, gloss=0.4)
    r.lathe(at, [(0.09, 0.47), (0.095, 0.6), (0.085, 0.6), (0.08, 0.47)], "#d96a12", 24, gloss=0.4)
    r.lathe(at, [(0.001, 0.52), (0.03, 0.52), (0.03, 0.57), (0.001, 0.58)], BRASS, 14, gloss=0.6)

    # a guitar, tuned once
    def guitar(p):
        d = np.maximum(np.minimum(egg(p, (0, 0.22, 0), (0.19, 0.19, 9)), egg(p, (0, 0.48, 0), (0.14, 0.14, 9))), np.abs(p[:, 2]) - 0.045)
        q = np.maximum(melt(egg(p * v(1, 1, 0), (0, 0.22, 0), (0.19, 0.19, 1)), egg(p * v(1, 1, 0), (0, 0.47, 0), (0.142, 0.142, 1)), 0.08), np.abs(p[:, 2]) - 0.045)
        del d
        return q - 0.004

    spin = turn(rx=-0.2, ry=-0.95, rz=0.0)
    foot = v(2.68, 0.0, 0.62)
    r.field(guitar, (-0.22, 0, -0.07), (0.22, 0.65, 0.07), 0.011, 2600, lambda p: np.where((np.abs(p[:, 2]) > 0.036)[:, None], rgb("#dc9a4e"), rgb("#7d3f22")), 0.5, foot, spin)
    put = lambda q: spin @ v(*q) + foot  # noqa: E731
    r.box(put((0, 0.82, 0.036)), (0.052, 0.5, 0.022), "#3b241a", 0.006, spin)
    r.box(put((0, 1.13, 0.028)), (0.075, 0.15, 0.02), "#7d3f22", 0.008, spin)
    r.lathe(put((0, 0.42, 0.0505)), [(0.001, 0), (0.05, 0)], "#241511", 20, rot=spin @ turn(rx=np.pi / 2))
    r.box(put((0, 0.2, 0.054)), (0.12, 0.022, 0.012), "#3b241a", 0.004, spin)
    for i in range(6):
        a, b = put((-0.02 + i * 0.008, 0.2, 0.062)), put((-0.017 + i * 0.0068, 1.08, 0.05))
        r.tube([a, b], 0.0012, "#e8e2d4", 4)

    # a parcel, opened in a hurry
    r.box((2.6, 0.11, 0.1), (0.34, 0.22, 0.28), "#c99a62", 0.006, turn(ry=0.35))
    r.box((2.6, 0.222, 0.1), (0.05, 0.004, 0.282), "#e6cfa0", 0, turn(ry=0.35))
    r.box((2.47, 0.245, 0.0), (0.16, 0.005, 0.27), "#d8ab72", 0.001, turn(ry=0.35, rz=0.5))

    # the drying rack, because it is always the drying rack
    z, x = 1.05, -2.35
    white = "#eceae4"
    for s in (-1, 1):
        r.tube([v(x - 0.3, 0, z + s * 0.42), v(x + 0.3, 0.92, z + s * 0.42)], 0.009, white)
        r.tube([v(x + 0.3, 0, z + s * 0.42), v(x - 0.3, 0.92, z + s * 0.42)], 0.009, white)
    for i in range(6):
        px = x - 0.3 + i * 0.12
        r.tube([v(px, 0.92, z - 0.42), v(px, 0.92, z + 0.42)], 0.005, white, 6)
    wash = [(0, -0.3, 0.13, 0.2, "#d9694f"), (0, -0.05, 0.1, 0.17, CREAM), (1, 0.2, 0.32, 0.42, "#3d73c7"), (3, -0.2, 0.36, 0.5, "#e9dcbb"), (4, 0.22, 0.1, 0.18, MUSTARD), (4, 0.34, 0.1, 0.18, MUSTARD), (5, -0.1, 0.3, 0.36, "#7fae9b")]
    for i, dz, w, h, c in wash:
        px = x - 0.3 + i * 0.12

        def cloth(p, px=px, dz=dz, w=w, h=h):
            q = p - v(px, 0.92, z + dz)
            fold = 0.012 * np.sin(q[:, 2] * 40.0) * np.clip(-q[:, 1] / h, 0, 1)
            shell = np.abs(np.hypot(np.maximum(q[:, 1], 0), np.abs(q[:, 0] + fold)) - 0.011) - 0.005
            return np.maximum(np.maximum(shell, np.abs(q[:, 2]) - w / 2), -q[:, 1] - h) * 0.8

        r.field(cloth, (px - 0.05, 0.92 - h - 0.03, z + dz - w / 2 - 0.02), (px + 0.05, 0.96, z + dz + w / 2 + 0.02), 0.0075, 1500, c)

    # a paper lantern that has been temporary since they moved in
    at = v(-0.1, 2.42, -0.6)
    r.tube([at + v(0, 0.2, 0), v(-0.1, TALL + 0.1, -0.6)], 0.004, "#3a3532", 5)
    ribs = [(0.22 * np.sin(a) + 0.004 * (i % 2) + 0.001, -0.2 * np.cos(a)) for i, a in enumerate(np.linspace(0.12, np.pi - 0.12, 25))]
    r.lathe(at, ribs, "#fff4dc", 30)


def lights(scene, direct):
    for o in list(scene.objects):
        if o.type == "LIGHT":
            bpy.data.objects.remove(o)

    def put(kind, at, energy, color, **more):
        d = bpy.data.lights.new(kind, kind)
        d.energy, d.color = energy, color
        aim = more.pop("aim", None)
        for k, x in more.items():
            setattr(d, k, x)
        ob = bpy.data.objects.new(kind, d)
        ob.location = at
        if aim is not None:
            from mathutils import Vector

            ob.rotation_euler = Vector(aim).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(ob)

    # the sky and the lit street, through the balcony; the landing's skylight
    put("AREA", (LEFT - 0.35, 1.35, BALCONY_Z), 95, (0.86, 0.93, 1.0), aim=(1, -0.12, 0), size=1.5, size_y=2.3, shape="RECTANGLE")
    put("AREA", (DOOR_X, 3.0, BACK - 1.2), 70, (1.0, 0.92, 0.75), aim=(0, -1, 0), size=1.6)
    put("POINT", (0.12, 1.42, -2.2), 9, (1.0, 0.72, 0.4), shadow_soft_size=0.09)
    # where the audience sits: a big soft bounce, as a photographer would
    put("AREA", (0.3, 2.7, FRONT + 0.6), 42, (1.0, 0.9, 0.78), aim=(-0.05, -0.55, -1), size=4.5)
    # off the floor and back up, for the vaults
    put("AREA", (-0.2, 0.7, 0.6), 16, (1.0, 0.86, 0.68), aim=(0, 1, -0.25), size=3.0)
    if not direct:
        put("SUN", (0, 0, 0), 5.0, (1.0, 0.86, 0.62), aim=(0.72, -0.62, -0.32), angle=0.01)


if __name__ == "__main__":
    r = Room()
    for part in (walls, balcony, door, sofa, lamp, side_table, shelf, plants, pictures, coats, hers, clutter):
        before = r.count
        part(r)
        print(part.__name__, r.count - before, flush=True)
    dark = [((0, TALL + 0.6, -0.25), (6.6, 0.1, 5.2)), ((0, 1.6, FRONT + 1.2), (6.6, 4.0, 0.1))]
    r.limit, r.soft = 0.001, 4.0  # cameras come within a meter; FilmRoom draws its light at 4
    r.bake(OUT, lights, int(sys.argv[1]) if len(sys.argv) > 1 else 192, dark, {"Door": (DOOR_X + DOOR_W / 2, 0, BACK - 0.03)})
