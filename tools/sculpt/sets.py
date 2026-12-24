"""Builds the films' sets that are not the flat: a plaza with a metro mouth,
a station hall and a lookout over the city (docs/specs/cutscenes.md, Sets).

    python tools/sculpt/sets.py [plaza|station|lookout] [samples]

No real place: a Barcelona nobody can find on a map, and no sight of it is
modeled (docs/DECISIONS.md, 34). Needs what tools/sculpt/piso.py needs.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from room import RNG, Room, bpy, np, rgb, turn, v  # noqa: E402

HERE = Path(__file__).resolve().parent.parent.parent / "view" / "models"
SLABS = 4.0  # drawn by view/shaders/film_room.gdshader
IRON, WHITE, LEAF, LEAF_DARK = "#2a2d33", "#f7f0e2", "#5f9a48", "#3f7a3c"
RED, GOLD, BRASS = "#d8362f", "#e9a93a", "#d19e4c"
UNLIT = 1.35  # what a lit thing needs to show its own color


def sky(r, z, wide, low, tall, bands, x=0.0):
    """A painted sky: colors by height, a little bowed."""
    n, m = 24, 24
    pts, faces = [], []
    for j in range(m + 1):
        for i in range(n + 1):
            u = i / n * 2 - 1
            pts.append((x + u * wide / 2, low + (tall * j) / m, z + 10.0 * u * u))
    for j in range(m):
        for i in range(n):
            a = j * (n + 1) + i
            faces.append([a, a + 1, a + n + 2, a + n + 1])
    at = [b[0] for b in bands]
    cols = np.array([rgb(b[1]) for b in bands])

    def paint(p):
        t = (p[:, 1] - low) / tall
        return np.stack([np.interp(t, at, cols[:, k]) for k in range(3)], axis=1)

    r.add(pts, faces, paint, 0)


def cloud(r, at, size, color):
    for k in range(5):
        q = np.asarray(at) + v((k - 2) * size * 0.42, abs(k - 2) * -size * 0.07, 0)
        s = size * (0.42 - 0.07 * abs(k - 2))
        r.cushion(q, (s * 1.1, s * 0.62, s * 0.3), color, None, 0.9, 0, 0, k)


def window(r, x, y, z, w, h, shutter, glass="#5b7f95", balcony=False, lit=None):
    r.box((x, y, z + 0.02), (w + 0.18, h + 0.18, 0.08), WHITE, 0.012)
    if lit:
        r.lit, r.tint = UNLIT, (1.0, 1.0, 1.0)
    r.box((x, y, z + 0.05), (w, h, 0.05), lit or glass, 0.004, gloss=0.8)
    r.lit = 0.0
    r.box((x, y, z + 0.085), (0.045, h, 0.03), WHITE, 0.006)
    r.box((x, y + h * 0.18, z + 0.085), (w, 0.04, 0.03), WHITE, 0.006)
    for s in (-1, 1):
        r.box((x + s * (w / 2 + 0.24), y, z + 0.06), (0.36, h + 0.05, 0.06), shutter, 0.01)
        for k in range(int(h / 0.2)):
            r.box((x + s * (w / 2 + 0.24), y - h / 2 + 0.1 + k * 0.2, z + 0.095), (0.29, 0.05, 0.03), shutter, 0.008)
    if not balcony:
        r.box((x, y - h / 2 - 0.12, z + 0.09), (w + 0.3, 0.07, 0.2), WHITE, 0.012)
        return
    b = y - h / 2 - 0.14
    r.box((x, b, z + 0.3), (w + 1.1, 0.12, 0.62), "#e7d8b9", 0.02)
    for s in (-1, 1):
        r.box((x + s * (w / 2 + 0.2), b - 0.16, z + 0.16), (0.1, 0.24, 0.26), "#e7d8b9", 0.03)
    n = int((w + 1.0) / 0.12)
    for k in range(n + 1):
        q = x - (w + 1.0) / 2 + (w + 1.0) * k / n
        r.box((q, b + 0.44, z + 0.57), (0.018, 0.78, 0.018), IRON, 0)
    for s in (-1, 1):
        for k in range(1, 4):
            r.box((x + s * (w + 1.0) / 2, b + 0.44, z + 0.57 - k * 0.13), (0.018, 0.78, 0.018), IRON, 0)
        r.box((x + s * (w + 1.0) / 2, b + 0.84, z + 0.32), (0.03, 0.03, 0.52), IRON, 0.005)
    r.box((x, b + 0.84, z + 0.57), (w + 1.04, 0.035, 0.035), IRON, 0.006)


def flowers(r, at, wide, deep, colors, n=40, tall=0.16):
    for i in range(n):
        q = np.asarray(at) + v(RNG.uniform(-wide, wide) / 2, abs(RNG.normal(0, tall * 0.5)), RNG.uniform(-deep, deep) / 2)
        c = colors[i % len(colors)] if i % 5 < 2 else [LEAF, LEAF_DARK, LEAF][i % 3]
        r.lathe(q, [(0.001, -0.03), (0.045, 0.0), (0.038, 0.03), (0.001, 0.045)], c, 7)


def plane_tree(r, at, tall, seed):
    """A plane tree: patched bark, and a crown in lumps like a drawing's."""
    at = np.asarray(at, dtype=float)
    rng = np.random.default_rng(seed)

    def bark(p):
        n = np.sin(p[:, 0] * 19 + p[:, 1] * 5.0 + seed) + np.sin(p[:, 1] * 8.5 + p[:, 2] * 23.0)
        c = np.tile(rgb("#a99a7c"), (len(p), 1))
        c[n > 0.5] = rgb("#cfc7a4")
        c[n < -0.8] = rgb("#7f7560")
        return c

    trunk = [at + v(0.06 * np.sin(k * 0.9 + seed), tall * 0.62 * k / 16, 0.05 * np.cos(k * 0.7)) for k in range(17)]
    r.tube(trunk, [0.19 - 0.006 * k for k in range(17)], bark, 14)
    top = trunk[-1]
    for k in range(6):
        a = k * 1.047 + seed
        r.tube([top - v(0, 0.3, 0), top + v(np.cos(a) * 0.5, 0.4, np.sin(a) * 0.4), top + v(np.cos(a) * 1.1, 0.95, np.sin(a) * 0.9)], [0.09, 0.06, 0.03], bark, 8)
    for k in range(15):
        a, up = k * 2.399, (k % 5) * 0.34
        q = top + v(np.cos(a) * (1.35 - up * 0.42), 0.55 + up, np.sin(a) * (1.15 - up * 0.36))
        s = 0.62 + 0.16 * rng.random()
        low, high = rgb(["#4f8a3f", "#5f9a48", "#6faa50"][k % 3]), rgb("#a9cf6a")
        r.cushion(q, (s, s * 0.78, s), lambda p, q=q, s=s, low=low, high=high: low + (high - low) * np.clip((p[:, 1] - q[1]) / s * 0.9 + 0.15, 0, 1)[:, None], None, 0.9, 0, 0.05, k)
    # the square of earth it stands in
    r.box(at + v(0, 0.004, 0), (0.9, 0.02, 0.9), "#8d7350", 0.004)
    for s in (-1, 1):
        r.box(at + v(s * 0.48, 0.012, 0), (0.07, 0.04, 1.03), "#b8ae9c", 0.008)
        r.box(at + v(0, 0.012, s * 0.48), (1.03, 0.04, 0.07), "#b8ae9c", 0.008)


def bench(r, at, turned=0.0):
    rot = turn(ry=turned)
    at = np.asarray(at, dtype=float)
    for k in range(4):
        r.box(at + rot @ v(0, 0.44, -0.17 + k * 0.11), (1.6, 0.035, 0.09), "#b0703c", 0.012, rot)
    for k in range(3):
        r.box(at + rot @ v(0, 0.58 + k * 0.12, -0.27 - k * 0.025), (1.6, 0.09, 0.035), "#b0703c", 0.012, rot @ turn(rx=-0.2))
    for s in (-1, 1):
        r.tube([at + rot @ v(s * 0.62, 0.0, 0.18), at + rot @ v(s * 0.62, 0.42, 0.14), at + rot @ v(s * 0.62, 0.42, -0.2), at + rot @ v(s * 0.62, 0.9, -0.36)], 0.022, IRON)
        r.tube([at + rot @ v(s * 0.62, 0.0, -0.3), at + rot @ v(s * 0.62, 0.42, -0.2)], 0.022, IRON)


def lamp(r, at, tall=3.6, lit=False):
    at = np.asarray(at, dtype=float)
    r.lathe(at, [(0.001, 0), (0.16, 0), (0.16, 0.08), (0.1, 0.16), (0.075, 0.5), (0.05, 0.62), (0.042, tall), (0.001, tall)], IRON, 16)
    q = at + v(0, tall, 0)
    if lit:
        r.lit, r.tint = 2.4, (1.0, 0.85, 0.55)
    r.lathe(q, [(0.001, 0), (0.09, 0.02), (0.17, 0.36), (0.001, 0.38)], "#fff1cf", 6)
    r.lit = 0.0
    r.lathe(q, [(0.19, 0.35), (0.2, 0.38), (0.06, 0.52), (0.03, 0.6), (0.001, 0.62)], IRON, 6)


def paw(r, at, s, color, rot=None):
    """Four beans and a pad, in place of anybody's logo."""
    at = np.asarray(at, dtype=float)
    r.cushion(at + v(0, -0.22 * s, 0), (0.34 * s, 0.27 * s, 0.03), color, rot, 0.85)
    for k in range(4):
        a = 0.52 + k * 0.71
        r.cushion(at + v(np.cos(a) * 0.52 * s, -0.16 * s + np.sin(a) * 0.52 * s, 0), (0.12 * s, 0.16 * s, 0.03), color, turn(rz=a - 1.57), 0.9)


# --- the plaza ----------------------------------------------------------------
def plaza(r):
    paving = "#d6c8ac"
    # the ground, with a hole for the stairs
    for x0, x1, z0, z1 in ((-12, -0.9, -7.2, 9), (0.9, 12, -7.2, 9), (-0.9, 0.9, 0, 9), (-0.9, 0.9, -7.2, -3.6)):
        r.box(((x0 + x1) / 2, -0.06, (z0 + z1) / 2), (x1 - x0, 0.12, z1 - z0), paving, 0, cut=0.35, gloss=SLABS)
    # the stairs down, tiled walls, a light at the bottom
    for i in range(12):
        z = -0.2 - i * 0.3
        top = -0.17 * (i + 1) + 0.17
        r.box((0, top - 0.15, z - 0.1), (1.8, 0.3, 0.42), "#b9ae9b", 0.012, cut=0.25)
        r.box((0, top + 0.002, z + 0.08), (1.8, 0.012, 0.04), "#e9c23c", 0.002)
    r.box((0, -2.3, -5.4), (1.8, 0.2, 3.4), "#b9ae9b", 0, cut=0.25)
    for s in (-1, 1):
        r.box((s * 0.96, -1.2, -3.0), (0.12, 2.4, 6.6), "#e9e4d6", 0, cut=0.2, gloss=0.6)
        r.box((s * 0.895, -0.75, -3.0), (0.02, 0.12, 6.4), RED, 0, cut=0.3, gloss=0.6)
        # the balustrade: a stone curb and an iron rail
        r.box((s * 1.02, 0.12, -1.8), (0.24, 0.26, 3.9), "#c9bda6", 0.02, cut=0.3)
        for k in range(24):
            r.box((s * 1.02, 0.55, -3.68 + k * 0.163), (0.022, 0.66, 0.022), "#2f5b4a", 0)
        r.box((s * 1.02, 0.9, -1.8), (0.06, 0.05, 3.9), "#2f5b4a", 0.012)
        r.lathe((s * 1.02, 0.25, 0.14), [(0.001, 0), (0.07, 0), (0.06, 0.1), (0.045, 0.2), (0.045, 0.78), (0.001, 0.78)], "#2f5b4a", 12)
        r.lathe((s * 1.02, 1.03, 0.14), [(0.001 + 0.07 * np.sin(a), 0.07 - 0.07 * np.cos(a)) for a in np.linspace(0, np.pi, 9)], BRASS, 14, gloss=0.6)
    r.box((0, 0.12, -3.76), (2.28, 0.26, 0.2), "#c9bda6", 0.02)
    for k in range(13):
        r.box((-0.96 + k * 0.16, 0.55, -3.76), (0.022, 0.66, 0.022), "#2f5b4a", 0)
    r.box((0, 0.9, -3.76), (2.1, 0.05, 0.06), "#2f5b4a", 0.012)
    # the metro's sign: a red diamond, and somebody's paw
    post = v(-1.55, 0, 0.1)
    r.lathe(post, [(0.001, 0), (0.1, 0), (0.1, 0.05), (0.04, 0.09), (0.035, 1.95), (0.001, 1.95)], IRON, 12)
    q = post + v(0, 2.32, 0)
    r.box(q, (0.62, 0.62, 0.09), RED, 0.03, turn(rz=np.pi / 4), gloss=0.5)
    for s in (-1, 1):
        r.box(q + v(0, 0, s * 0.03), (0.52, 0.52, 0.06), WHITE, 0.02, turn(rz=np.pi / 4), gloss=0.5)
        r.box(q + v(0, 0, s * 0.04), (0.46, 0.46, 0.06), RED, 0.02, turn(rz=np.pi / 4), gloss=0.5)
        paw(r, q + v(0, 0.02, s * 0.06), 0.26, WHITE)
    # the houses
    z = -7.4
    walls = [(-14.9, 4.2, "#d9b58a", "#3f6f8a"), (-10.6, 4.4, "#e2a86f", "#4d7f5f"), (-6.4, 4.0, "#efd9a8", "#7a4b33"), (-2.2, 4.4, "#d98d74", "#3f7f7a"), (2.1, 4.2, "#f0dfb6", "#4d7f5f"), (6.4, 4.4, "#c9b37f", "#8a4a38"), (10.8, 4.4, "#e8b884", "#3f6f8a")]
    for i, (x, w, c, shut) in enumerate(walls):
        tall = 8.6 + 0.7 * ((i * 5) % 3)
        r.box((x, tall / 2, z - 0.6), (w - 0.02, tall, 1.2), c, 0, cut=0.5)
        r.box((x, tall + 0.05, z + 0.08), (w + 0.05, 0.28, 0.3), WHITE, 0.05)
        r.box((x, 3.15, z + 0.03), (w, 0.16, 0.14), WHITE, 0.03)
        r.box((x, 0.3, z + 0.02), (w, 0.6, 0.08), "#b5a88f", 0.012)
        for f in range(3):
            for s in (-1, 1):
                window(r, x + s * w * 0.235, 4.45 + f * 2.35, z, 0.72, 1.6 if f < 2 else 1.1, shut, balcony=f == 0 or (f == 1 and i % 2 == 0))
        for s in (-1, 1):
            if (i + s) % 3 == 0:
                flowers(r, (x + s * w * 0.235, 3.65, z + 0.6), 1.3, 0.12, ["#e2474b", "#f07a8a"], 34)
        # the ground floor: a shop under an awning, or a door
        shop = i % 2 == 0
        if shop:
            r.box((x, 1.35, z + 0.04), (w - 0.9, 2.5, 0.08), "#4a3a30", 0.02)
            r.box((x - 0.45, 1.35, z + 0.085), (w - 2.2, 1.9, 0.03), "#86a9b4", 0.01, gloss=0.8)
            r.box((x + w / 2 - 1.0, 1.15, z + 0.09), (0.8, 2.1, 0.04), shut, 0.02)
            r.box((x + w / 2 - 1.0, 1.4, z + 0.115), (0.5, 1.2, 0.02), "#86a9b4", 0.01, gloss=0.8)
            n = 12
            for k in range(n):
                sx = x - (w - 0.5) / 2 + (w - 0.5) * (k + 0.5) / n
                col = WHITE if k % 2 else [RED, "#2f7f86", GOLD][i // 2 % 3]
                r.box((sx, 2.78, z + 0.56), ((w - 0.5) / n, 0.025, 1.15), col, 0, turn(rx=0.42))
                r.lathe((sx, 2.5, z + 1.07), [(0.001, -0.06), ((w - 0.5) / n / 2, -0.03), ((w - 0.5) / n / 2, 0.07), (0.001, 0.07)], col, 10)
        else:
            r.box((x, 1.3, z + 0.06), (1.5, 2.6, 0.1), "#cdbd9b", 0.03)
            r.box((x, 1.2, z + 0.1), (1.15, 2.4, 0.06), shut, 0.02)
            for s in (-1, 1):
                for y, h in ((0.55, 0.8), (1.65, 1.1)):
                    r.box((x + s * 0.28, y, z + 0.135), (0.4, h, 0.03), shut, 0.02)
            r.lathe((x + 0.06, 1.15, z + 0.15), [(0.001, 0), (0.03, 0.0), (0.03, 0.03), (0.001, 0.04)], BRASS, 10, turn(rx=np.pi / 2), gloss=0.6)
            for s in (-1, 1):
                r.lathe((x + s * 1.2, 0, z + 0.4), [(0.001, 0), (0.16, 0), (0.22, 0.4), (0.24, 0.4), (0.24, 0.45), (0.001, 0.43)], "#c4643c", 18)
                flowers(r, (x + s * 1.2, 0.52, z + 0.4), 0.36, 0.36, ["#f3d35a", "#f07a8a"], 40, 0.3)
    plane_tree(r, (-4.0, 0, -3.6), 5.2, 1)
    plane_tree(r, (4.1, 0, -4.2), 5.6, 4)
    bench(r, (3.6, 0, -1.6), -0.5)
    bench(r, (-3.9, 0, -1.7), 0.4)
    lamp(r, (2.35, 0, -4.9))
    # cafe tables, morning not quite begun
    for x, zz in ((-2.6, -5.3), (6.3, -5.2)):
        r.lathe((x, 0, zz), [(0.001, 0), (0.22, 0), (0.22, 0.02), (0.03, 0.05), (0.03, 0.7), (0.32, 0.71), (0.32, 0.74), (0.001, 0.74)], "#c9cdd0", 22, gloss=0.7)
        for s in (-1, 1):
            r.box((x + s * 0.55, 0.45, zz), (0.4, 0.04, 0.4), GOLD, 0.02)
            r.box((x + s * 0.74, 0.7, zz), (0.04, 0.34, 0.4), GOLD, 0.02)
            for a in (-1, 1):
                for b in (-1, 1):
                    r.box((x + s * 0.55 + a * 0.17, 0.22, zz + b * 0.17), (0.025, 0.44, 0.025), "#c9cdd0", 0)
    r.lit, r.tint = UNLIT, (1, 1, 1)
    r.begin("Sky")
    sky(r, -24, 90, -2, 34, [(0, "#c3e2ee"), (0.3, "#8cc7ea"), (1, "#3f8fd0")])
    cloud(r, (-9, 14.5, -20), 5, "#fbfdff")
    cloud(r, (9, 12.6, -20), 4, "#fbfdff")
    r.end()
    r.lit = 0.0


# --- the station --------------------------------------------------------------
def station(r):
    r.box((0, -0.05, 0), (10.4, 0.1, 8), lambda p: rgb("#c9c2b4") * (0.94 + 0.1 * RNG.random((len(p), 1))), 0, cut=0.12, gloss=0.45)
    r.box((0, 0.004, 1.35), (10.2, 0.012, 0.28), "#e9c23c", 0.002, gloss=0.2)
    # white tiles laid like bricks, a red line, dark tiles at the foot
    def tiles(x0, z0, dx, dz, wide, face):
        r.box((x0 + dx * wide / 2 - face[0] * 0.05, 1.5, z0 + dz * wide / 2 - face[2] * 0.05), (abs(dx) * wide + abs(face[0]) * 0.1, 3.2, abs(dz) * wide + abs(face[2]) * 0.1), "#a9a294", 0, cut=0.4)
        n = int(wide / 0.4)
        for j in range(16):
            y = 0.1 + j * 0.19
            c = "#3b4550" if j < 3 else RED if j == 3 else "#f1ece0"
            for k in range(-1, n + 1):
                a = (k + 0.5 * (j % 2)) * wide / n
                b0, b1 = max(a, 0), min(a + wide / n, wide)
                if b1 - b0 < 0.05:
                    continue
                m = (b0 + b1) / 2
                at = v(x0 + dx * m, y, z0 + dz * m) + np.asarray(face) * 0.012
                size = (abs(dx) * (b1 - b0 - 0.012) + abs(face[0]) * 0.03, 0.178, abs(dz) * (b1 - b0 - 0.012) + abs(face[2]) * 0.03)
                r.box(at, size, c, 0.006, gloss=0.75, seg=1)

    tiles(-5.2, -3.5, 1, 0, 10.4, (0, 0, 1))
    tiles(5.2, -3.5, 0, 1, 7.2, (-1, 0, 0))
    r.box((0, 3.16, 0), (10.6, 0.12, 8), "#e8e2d4", 0, cut=0.4)
    for z in (-2.2, 0.6, 2.8):
        r.lit, r.tint = 2.2, (1.0, 0.97, 0.9)
        r.box((0, 3.06, z), (9.6, 0.05, 0.16), "#fffaf0", 0.01)
        r.lit = 0.0
        r.box((0, 3.09, z), (9.8, 0.05, 0.3), "#8d949c", 0.01)
    # posters for nothing anybody sells
    def poster(at, along, face, w, h, ground, draw):
        at, along, face = (np.asarray(q, dtype=float) for q in (at, along, face))
        size = lambda a, b, d: tuple(np.abs(along) * a + np.abs(face) * d + v(0, b, 0))  # noqa: E731
        r.box(at, size(w + 0.12, h + 0.12, 0.05), "#8d949c", 0.012, gloss=0.6)
        r.box(at + face * 0.02, size(w, h, 0.03), ground, 0.004)
        for (u, y), s, c in draw:
            q = at + along * u * w + v(0, y * h, 0) + face * 0.036
            if s[2] < 0.6:  # a bar
                r.box(q, size(s[0] * w * 2, s[1] * h * 2, 0.02), c, 0.006)
                continue
            r.lumps = (16, 48)
            r.cushion(q, size(s[0] * w, s[1] * h, 0.012), c, None, 1.0, 0, 0.0)
            r.lumps = (12, 18)

    bone_ad = [((0, 0.05), (0.26, 0.05, 0.5), WHITE)] + [((sx * 0.25, 0.05 + sy * 0.045), (0.09, 0.055, 0.9), WHITE) for sx in (-1, 1) for sy in (-1, 1)] + [((0, -0.3), (0.3, 0.025, 0.4), "#3b2a24")]
    sea_ad = [((0, -0.27), (0.46, 0.2, 0.3), "#2f7fae"), ((0.16, 0.2), (0.14, 0.1, 0.95), "#f6c64a"), ((-0.18, -0.08), (0.13, 0.09, 0.6), WHITE)]
    cat_ad = [((0, -0.08), (0.26, 0.17, 0.85), "#2b2230"), ((-0.17, 0.13), (0.07, 0.07, 0.4), "#2b2230"), ((0.17, 0.13), (0.07, 0.07, 0.4), "#2b2230"), ((-0.1, -0.05), (0.045, 0.035, 0.95), GOLD), ((0.1, -0.05), (0.045, 0.035, 0.95), GOLD)]
    for zz, g, d in ((-2.35, "#e8663c", bone_ad), (-0.55, "#bfe3ea", sea_ad), (1.25, "#7fc0a0", cat_ad)):
        poster((5.16, 1.72, zz), (0, 0, 1), (-1, 0, 0), 1.2, 1.55, g, d)
    for x, g, d in ((-3.2, "#7fc0a0", cat_ad), (0.4, "#e8663c", bone_ad), (2.3, "#bfe3ea", sea_ad)):
        poster((x, 1.72, -3.46), (1, 0, 0), (0, 0, 1), 1.2, 1.55, g, d)
    # the gates: a console each, a green arrow, two panes of glass
    for i, x in enumerate((0.0, 1.15, 2.3, 3.45)):
        r.box((x, 0.5, -0.5), (0.24, 1.0, 1.15), "#c6ccd1", 0.07, gloss=0.7, seg=3)
        r.box((x, 0.12, -0.5), (0.26, 0.2, 1.17), "#30363e", 0.05)
        r.box((x, 1.02, -0.5), (0.26, 0.07, 1.17), "#30363e", 0.03, gloss=0.6)
        if i:
            r.box((x, 1.08, -0.02), (0.2, 0.05, 0.22), "#23272e", 0.015, gloss=0.6)
            r.lit, r.tint = UNLIT, (1, 1, 1)
            r.box((x, 1.11, -0.02), (0.13, 0.008, 0.15), "#ffb02e", 0.002)
            r.lit = 0.0
        for s in (-1, 1):
            r.box((x + s * 0.3, 0.72, -0.7), (0.36, 0.72, 0.02), "#a9d6dc", 0.008, gloss=0.9)
            r.box((x + s * 0.3, 1.08, -0.7), (0.36, 0.03, 0.03), RED, 0.008)
    # the reader the film is about, on the first
    r.box((0, 1.1, -0.04), (0.3, 0.1, 0.32), "#23272e", 0.025, gloss=0.6)
    r.box((0, 1.153, -0.04), (0.2, 0.008, 0.22), "#dfe4e8", 0.002, gloss=0.7)
    # a ticket machine, a bin, a bench for people who are early
    r.box((4.72, 0.95, 2.35), (0.6, 1.9, 0.9), RED, 0.05, gloss=0.5)
    r.lit, r.tint = UNLIT, (1, 1, 1)
    r.box((4.41, 1.35, 2.35), (0.02, 0.4, 0.55), "#bfe9f2", 0.006)
    r.lit = 0.0
    r.box((4.41, 0.85, 2.2), (0.02, 0.1, 0.2), IRON, 0.006)
    bench(r, (3.9, 0, -2.9), 0.0)
    r.lathe((2.6, 0, -3.1), [(0.001, 0), (0.18, 0), (0.2, 0.7), (0.21, 0.7), (0.21, 0.75), (0.001, 0.72)], "#4d8a5f", 18)


# --- the lookout --------------------------------------------------------------
def lookout(r):
    r.box((0, -0.06, 2.2), (14, 0.12, 8.4), "#c8a47c", 0, cut=0.35, gloss=SLABS)
    r.box((0, 0.32, -1.92), (14, 0.64, 0.34), "#d9c09a", 0.03, cut=0.35)
    r.box((0, 0.67, -1.92), (14.1, 0.09, 0.48), "#ead6b2", 0.03, cut=0.35)
    # agaves, a prickly pear, a pine leaning in
    def agave(at, s):
        at = np.asarray(at, dtype=float)
        for i in range(17):
            a = i * 2.399
            up = 0.25 + 0.055 * i
            r.leaf(at, v(np.cos(a), up, np.sin(a)), v(0, 1, 0), s * (0.95 - 0.01 * i), ["#6f9a86", "#5d8a78", "#84ad92"][i % 3], 0.15, wide=0.1)

    for x, z, s in ((-2.5, -1.45, 0.75), (2.35, -1.5, 0.6), (3.7, -1.3, 0.85), (-4.3, -1.2, 0.9)):
        agave((x, 0.0, z), s)
    for k, (dx, dy, s) in enumerate(((0, 0.3, 0.3), (0.26, 0.72, 0.24), (-0.24, 0.75, 0.25), (0.02, 1.05, 0.22), (0.45, 1.06, 0.17), (-0.42, 1.1, 0.18))):
        r.cushion((-3.45 + dx, dy, -1.45), (s * 0.72, s, 0.055), "#6d9a56", turn(rz=-dx * 0.9), 0.95, 0, 0, k)
        if k > 2:
            r.cushion((-3.45 + dx * 1.1, dy + s, -1.44), (0.04, 0.06, 0.04), "#d8432f", None, 0.9)
    trunk = [v(3.9 - 0.012 * k * k, 0.3 * k, -0.9 - 0.02 * k) for k in range(14)]
    r.tube(trunk, [0.17 - 0.007 * k for k in range(14)], "#7a5138", 12)
    for k in range(13):
        a = k * 2.399
        out = 0.28 * np.sqrt(k)
        q = trunk[-1] + v(np.cos(a) * out * 1.5, 0.25 - 0.09 * out, np.sin(a) * out)
        low, high = rgb("#35593a"), rgb("#8f9a4a")
        r.cushion(q, (0.62, 0.3, 0.55), lambda p, q=q, low=low, high=high: low + (high - low) * np.clip((p[:, 1] - q[1]) / 0.3 * 0.8 + 0.1, 0, 1)[:, None], None, 0.9, 0, 0.04, k)
    lamp(r, (-1.9, 0, -1.45), 2.7, lit=True)
    bench(r, (-3.1, 0, 0.9), 1.3)
    # the hill below, then the city, all the way down to the water
    for k in range(60):
        q = v(RNG.uniform(-14, 14), -1.4 - RNG.uniform(0, 0.8), RNG.uniform(-6.5, -3.2))
        s = RNG.uniform(0.6, 1.2)
        r.cushion(q, (s, s * 0.7, s), ["#4a5a3a", "#5a6a40", "#3f5238"][k % 3], None, 0.9, 0, 0.05, k)
    ground = lambda z: -3.0 - 0.085 * (-z - 7)  # noqa: E731
    r.box((0, -9.6, -33), (150, 0.2, 62), "#6a4a48", 0, cut=4.0)
    colors = ["#e8b88a", "#d99a78", "#c98a72", "#efcfa0", "#b87a6a", "#dba67c", "#a86f6a"]
    glows = ["#ffd98a", "#ffc266", "#ffe9b0"]
    for row in range(15):
        z = -8.5 - row * 2.75
        step = 2.7
        n = int((22 + row * 3.6) / step)
        for i in range(-n, n + 1):
            if (i + row * 2) % 9 == 4 or RNG.random() < 0.04:  # a street
                continue
            x = i * step + 0.3 * np.sin(row * 1.7)
            top = ground(z) + RNG.choice([0.0, 0.35, 0.7, 1.05, 0.5])
            w, d, h = 2.4, 2.2, 8.0
            c = rgb(colors[int(RNG.integers(len(colors)))]) * (1.0 - 0.012 * row)
            far = min(row / 15 * 0.55, 0.55)
            c = c * (1 - far) + rgb("#e29a80") * far
            hexed = "#%02x%02x%02x" % tuple(int(q * 255) for q in np.clip(c, 0, 1))
            r.box((x, top - h / 2, z), (w, h, d), hexed, 0, cut=4.0)
            r.box((x, top + 0.05, z), (w + 0.1, 0.12, d + 0.1), "#b5654a" if i % 3 else hexed, 0)
            if row < 11:
                if i % 4 == 1:
                    r.lathe((x + 0.5, top + 0.1, z), [(0.001, 0), (0.28, 0), (0.28, 0.42), (0.001, 0.56)], hexed, 9)
                elif i % 4 == 2:
                    r.box((x - 0.4, top + 0.45, z), (0.03, 0.8, 0.03), IRON, 0)
                    r.box((x - 0.4, top + 0.75, z), (0.5, 0.03, 0.03), IRON, 0)
                else:
                    r.box((x + 0.3, top + 0.3, z - 0.3), (0.9, 0.5, 0.9), hexed, 0)
            for f in range(2):
                for s in (-1, 0, 1):
                    lit = RNG.random() < 0.42
                    if lit:
                        r.lit, r.tint = 1.8, (1, 0.95, 0.8)
                    r.box((x + s * 0.72, top - 0.55 - f * 0.85, z + d / 2 + 0.01), (0.32, 0.46, 0.04), glows[(i + f + s) % 3] if lit else "#5a4350", 0)
                    r.lit = 0.0
    # behind the wall: the rest of the hill, for whoever looks back
    r.lit = 0.0
    for k in range(46):
        q = v(RNG.uniform(-17, 17), RNG.uniform(-0.2, 0.5), RNG.uniform(6.8, 11))
        s = RNG.uniform(0.9, 1.9)
        r.cushion(q, (s, s * 0.8, s), ["#5a6a40", "#6b7a45", "#4a5a3a"][k % 3], None, 0.9, 0, 0.05, k)
    for k, x in enumerate((-9.5, -5.2, -1.4, 5.6, 9.8)):
        z, tall = 8.6 + (k % 3), 3.6 + 0.6 * (k % 2)
        r.tube([v(x + 0.05 * j * (k % 3 - 1), tall * j / 6, z) for j in range(7)], 0.15, "#7a5138", 9)
        for j in range(7):
            a = j * 2.399
            q = v(x + np.cos(a) * 0.38 * np.sqrt(j) + 0.3 * (k % 3 - 1), tall + 0.2, z + np.sin(a) * 0.4 * np.sqrt(j))
            r.cushion(q, (0.95, 0.45, 0.9), ["#4a6a3e", "#5a7a45"][j % 2], None, 0.9, 0, 0.04, j)
    # the sea with the sun on it, two far hills, the sky
    r.begin("Sky")
    r.lit, r.tint = UNLIT, (1, 1, 1)

    def water(p):
        path = np.exp(-(((p[:, 0] + 6) / 7.0) ** 2))[:, None]
        far = np.clip((-p[:, 2] - 50) / 26, 0, 1)[:, None]
        deep = rgb("#7a5f86") * (1 - far) + rgb("#e59a86") * far
        return deep * (1 - path * 0.85) + rgb("#ffd79a") * path * 0.85

    r.box((0, -7.4, -63), (170, 0.1, 27), water, 0, cut=2.0)
    for k in range(70):
        q = v(-6 + RNG.normal(0, 4.0), -7.33, RNG.uniform(-74, -51))
        r.box(q, (RNG.uniform(0.5, 1.8), 0.02, 0.1), "#fff0c4", 0)
    for x, w, h in ((-58, 40, 5.0), (52, 46, 7.0), (74, 30, 9.0)):
        r.cushion((x, -8, -74), (w / 2, h, 3), "#a8708c", None, 0.9, 0, 0.0)
    sky(r, -88, 260, -12, 78, [(0, "#ffd9a0"), (0.09, "#ffc48a"), (0.2, "#f79a78"), (0.38, "#d87a8c"), (0.62, "#8d6aa2"), (1, "#4a4a86")])
    sky(r, 40, -200, -12, 60, [(0, "#f0a88c"), (0.25, "#d88a94"), (0.6, "#8d6aa2"), (1, "#4a4a86")])
    r.lit = 3.2
    r.lathe((-6, -2.6, -80), [(0.001, 0), (3.4, 0), (3.4, 0.2), (0.001, 0.2)], "#fff6d8", 40, turn(rx=np.pi / 2))
    r.lit = UNLIT
    cloud(r, (-22, 6.5, -72), 11, "#ffb08c")
    cloud(r, (13, 9.5, -72), 14, "#f59a8c")
    cloud(r, (30, 4.0, -72), 8, "#ffc096")
    r.end()
    r.lit = 0.0


# --- light --------------------------------------------------------------------
def lighter(sky_color, sky_energy, lamps, sun=None):
    def lights(scene, direct):
        for o in list(scene.objects):
            if o.type == "LIGHT":
                bpy.data.objects.remove(o)
        from mathutils import Vector

        world = bpy.data.worlds.new("sky")
        scene.world = world
        world.use_nodes = True
        back = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
        back.inputs["Color"].default_value = (*sky_color, 1)
        back.inputs["Strength"].default_value = sky_energy
        rows = list(lamps)
        if sun is not None and not direct:
            rows.append(("SUN", (0, 0, 0), sun[0], sun[1], sun[2], {"angle": 0.01}))
        for kind, at, energy, color, aim, more in rows:
            d = bpy.data.lights.new(kind, kind)
            d.energy, d.color = energy, color
            for k, x in more.items():
                setattr(d, k, x)
            ob = bpy.data.objects.new(kind, d)
            ob.location = at
            ob.rotation_euler = Vector(aim).to_track_quat("-Z", "Y").to_euler()
            scene.collection.objects.link(ob)

    return lights


STRIP = {"shape": "RECTANGLE", "size": 9.5, "size_y": 0.3}
SETS = {
    "plaza": (plaza, lighter((0.62, 0.78, 1.0), 0.75, [], (2.6, (1.0, 0.9, 0.72), (-0.45, -0.7, -0.58)))),
    "station": (station, lighter((0, 0, 0), 0, [("AREA", (0, 3.0, z), 105, (1.0, 0.95, 0.86), (0, -1, 0), STRIP) for z in (-2.2, 0.6, 2.8)])),
    "lookout": (lookout, lighter((0.72, 0.5, 0.62), 0.6, [("POINT", (-1.9, 2.95, -1.45), 60, (1.0, 0.7, 0.35), (0, -1, 0), {"shadow_soft_size": 0.15})], (2.4, (1.0, 0.55, 0.3), (0.25, -0.25, 0.93)))),
}


if __name__ == "__main__":
    name = sys.argv[1]
    build, lamps = SETS[name]
    room = Room()
    room.lumps = (12, 18)
    build(room)
    room.bake(HERE / f"{name}.glb", lamps, int(sys.argv[2]) if len(sys.argv) > 2 else 192)
