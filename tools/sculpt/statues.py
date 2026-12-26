"""Sculpts the city's statues into world/models/statues.glb, and El Gat, who
is one of them got up, into view/models/gat.glb.

    python tools/sculpt/statues.py [--gat]

One material each, its color in the vertices: bronze that hands and children
have rubbed bright goes over into bronze they cannot reach. Each stands on the
ground at the origin and looks along +x.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *  # noqa: E402,F403
from slim import slimmed  # noqa: E402

CLOSE = 0.003  # m a surface may move to save triangles: they are seen from a street
OUT = Path(__file__).resolve().parent.parent.parent / "world" / "models"


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255.0 for i in (1, 3, 5)])


BRONZE, DEEP, RUBBED = rgb("#5a4431"), rgb("#33271d"), rgb("#c08a45")


def mirrored(p):
    return p * v(1, 1, 0) + np.abs(p[:, 2:3]) * v(0, 0, 1)


def blots(p, size):
    q = p / size
    a = np.sin(q[:, 0] * 2.1 + 1.7 * np.sin(q[:, 1] * 1.3))
    b = np.sin(q[:, 1] * 2.3 + 1.5 * np.sin(q[:, 2] * 1.7))
    c = np.sin(q[:, 2] * 1.9 + 1.6 * np.sin(q[:, 0] * 1.5))
    return (a + b + c) / 3.0


def bronze(rubbed):
    """The metal: dark, a little uneven, bright where `rubbed` (0 to 1)."""

    def paint(p, n):
        t = np.clip(0.5 + 0.5 * blots(p, 0.4), 0.0, 1.0)[:, None]
        col = DEEP + (BRONZE - DEEP) * (0.45 + 0.55 * t)
        r = np.clip(rubbed(p, n) * (0.86 + 0.2 * blots(p, 0.09)), 0.0, 1.0)[:, None]
        return col + (RUBBED - col) * r

    return paint


# --- the big cat of the Rambla del Raval -----------------------------------

BASE = 0.22  # m, its plinth, which the game builds
HEAD = v(2.14, 2.06, 0.0)
EYE = v(0.4, 0.13, 0.235)  # from the head


def cat_trunk(p):
    """Long, and as fat as it is high: a loaf with haunches and shoulders."""
    q = mirrored(p)
    d = bone(p * v(1, 1, 0.94), (-1.42, 1.5, 0), (0.86, 1.5, 0), 0.87, 0.83)
    d = melt(d, egg(p, (-0.3, 1.27, 0), (1.5, 0.74, 0.92)), 0.3)  # the belly
    d = melt(d, egg(q, (-1.42, 1.22, 0.42), (0.74, 0.82, 0.54)), 0.3)
    d = melt(d, egg(q, (0.98, 1.3, 0.4), (0.62, 0.8, 0.52)), 0.3)
    for x, lean in ((-1.5, 0.0), (1.06, 0.03)):
        d = melt(d, bone(q, (x, 1.0, 0.53), (x + lean, 0.52, 0.55), 0.44, 0.34), 0.34)
        d = melt(d, egg(q, (x + 0.24, BASE + 0.14, 0.55), (0.52, 0.25, 0.37)), 0.2)
    return d


def cat_tail(p):
    a = np.linspace(-0.55, 3.75, 15)
    r = np.linspace(0.44, 0.3, 15)
    pts = [v(-1.95, 1.55, 0)]
    pts += [v(-2.32 - np.cos(x) * b * 0.95 + 0.28, 1.98 + np.sin(x) * b, 0.1 * i / 14) for i, (x, b) in enumerate(zip(a, r))]
    return tube(p, pts, [0.3] + list(np.linspace(0.225, 0.165, 15)), 0.05)


def cat_skull(p):
    q = mirrored(p) - HEAD
    d = egg(q, (0, 0.02, 0), (0.5, 0.49, 0.62))
    d = melt(d, egg(q, (0.23, -0.16, 0.25), (0.31, 0.27, 0.36)), 0.12)  # cheeks
    d = melt(d, egg(q, (0.44, -0.12, 0.1), (0.15, 0.12, 0.14)), 0.05)  # muzzle
    d = melt(d, egg(q, (0.3, -0.35, 0), (0.22, 0.14, 0.22)), 0.1)  # chin
    d = melt(d, bone(q, (0.36, 0.2, 0), (0.52, -0.02, 0), 0.09, 0.075), 0.12)
    return d


def cat_ears(p):
    q = mirrored(p) - HEAD
    out = bone(q, (-0.06, 0.34, 0.36), (-0.08, 0.6, 0.44), 0.2, 0.035)
    cup = bone(q, (0.16, 0.36, 0.38), (0.0, 0.58, 0.44), 0.13, 0.015)
    return carve(out, cup, 0.04)


def cat_face(p):
    q = mirrored(p) - HEAD
    d = melt(cat_skull(p), cat_ears(p), 0.12)
    d = melt(d, ring(q, EYE + v(0.01, 0, 0), 0.128, 0.028, turn(rz=-np.pi / 2 + 0.12, ry=-0.32)), 0.03)
    d = np.minimum(d, egg(q, EYE - v(0.045, 0, 0), (0.12, 0.125, 0.13), turn(ry=-0.32)))
    line = [v(0.585, -0.085, 0), v(0.6, -0.2, 0.0), v(0.575, -0.262, 0.08), v(0.52, -0.262, 0.18), v(0.44, -0.215, 0.28)]
    return carve(d, tube(q, line, [0.02, 0.028, 0.03, 0.026, 0.012]), 0.01)


def cat_whole(p):
    d = melt(cat_trunk(p), cat_tail(p), 0.22)
    d = melt(d, bone(p, (1.1, 1.66, 0), (1.98, 1.98, 0), 0.74, 0.46), 0.3)
    d = melt(d, cat_face(p), 0.16)
    q = mirrored(p)
    for x in (-1.5, 1.09):  # between the toes
        for z in (0.44, 0.55, 0.66):
            cut = bone(q, (x + 0.62, BASE + 0.32, z), (x + 0.8, BASE, z), 0.022, 0.026)
            d = carve(d, cut, 0.03)
    return np.maximum(d, BASE - 0.02 - p[:, 1])


def cat_rubbed(p, n):
    """Where children sit, and what they hold on to."""
    q = mirrored(p) - HEAD
    up = np.clip(n[:, 1], 0.0, 1.0)
    saddle = smooth(1.5, 0.3, np.hypot((p[:, 0] + 0.1) * 0.75, p[:, 2] * 1.35)) * smooth(0.55, 0.95, up)
    paws = smooth(BASE + 0.5, BASE + 0.3, p[:, 1]) * smooth(-0.1, 0.5, n[:, 1] + 0.4 * n[:, 0])
    nose = smooth(0.17, 0.05, np.linalg.norm(q - v(0.58, -0.04, 0), axis=1))
    tail = smooth(-2.0, -2.5, p[:, 0]) * smooth(1.9, 2.3, p[:, 1]) * 0.7
    eyes = smooth(0.15, 0.1, np.linalg.norm(q - EYE - v(0.03, 0, 0), axis=1)) * 0.75
    ears = smooth(0.42, 0.62, q[:, 1]) * 0.5
    return np.maximum.reduce([saddle, paws * 0.9, nose, tail, eyes, ears])


def cat_whiskers(p):
    q = mirrored(p) - HEAD
    d = None
    for k in (-1.0, 0.0, 1.0):
        root = v(0.5, -0.13 + k * 0.05, 0.17)
        e = bone(q, root, root + v(0.03, k * 0.075 + 0.02, 0.44), 0.02, 0.009)
        d = e if d is None else np.minimum(d, e)
    return d


def cat_pupils(p):
    q = mirrored(p) - HEAD - EYE
    return egg(q, (0.052, -0.005, 0.012), (0.042, 0.07, 0.05), turn(ry=-0.32))


def join(*many):
    base, idx = 0, []
    for m in many:
        idx.append(m["idx"] + base)
        base += len(m["pos"])
    return {k: np.concatenate([m[k] for m in many]) for k in ("pos", "nor", "col")} | {"idx": np.concatenate(idx)}


def big_cat():
    lo, hi = v(-3.2, BASE - 0.06, -1.15), v(2.95, 2.8, 1.15)
    body = sculpt(cat_whole, lo, hi, 0.03, 9000, paint=bronze(cat_rubbed))
    dark = lambda p, n: np.tile(DEEP * 0.5, (len(p), 1))  # noqa: E731
    near = HEAD + v(0.2, -0.3, -0.75), HEAD + v(0.75, 0.35, 0.75)
    pupils = sculpt(cat_pupils, *near, 0.02, 160, paint=dark)
    whiskers = sculpt(cat_whiskers, *near, 0.0125, 420, paint=bronze(lambda p, n: np.full(len(p), 0.35)))
    return {"bronze": join(body, pupils, whiskers)}


# --- El Gat: the same cat in pieces, so that he can get up ------------------
# Each piece is baked where the statue has it, his feet on the ground, and then
# moved so that its joint is the origin (view/gat_body.gd puts it back).

HIP = v(1.06, 1.12, 0.53)  # the right foreleg's; the others are its copies
DOWN = v(0, BASE, 0)


def gat_trunk(p):
    q = mirrored(p)
    d = bone(p * v(1, 1, 0.94), (-1.42, 1.5, 0), (0.86, 1.5, 0), 0.87, 0.83)
    d = melt(d, egg(p, (-0.3, 1.27, 0), (1.5, 0.74, 0.92)), 0.3)
    d = melt(d, egg(q, (-1.42, 1.22, 0.42), (0.74, 0.78, 0.54)), 0.3)
    d = melt(d, egg(q, (0.98, 1.3, 0.4), (0.62, 0.74, 0.52)), 0.3)
    d = melt(d, bone(p, (-1.9, 1.5, 0), (-2.2, 1.6, 0), 0.4, 0.25), 0.25)  # where the tail begins
    return melt(d, bone(p, (1.1, 1.66, 0), (1.62, 1.85, 0), 0.74, 0.54), 0.3)


def gat_head(p):
    d = melt(cat_face(p), bone(p, (1.72, 1.88, 0), (2.0, 1.99, 0), 0.5, 0.46), 0.16)
    # no eyes of bronze: his own go in
    q = mirrored(p) - HEAD
    return carve(d, egg(q, EYE - v(0.02, 0, 0), (0.1, 0.112, 0.112), turn(ry=-0.32)), 0.01)


def gat_leg(p):
    """The right foreleg, down to its toes."""
    x, z = HIP[0], HIP[2]
    d = bone(p, (x, 1.12, z), (x + 0.03, 0.5, z + 0.02), 0.45, 0.33)
    d = melt(d, egg(p, (x + 0.24, BASE + 0.14, z + 0.02), (0.52, 0.25, 0.37)), 0.2)
    for k in (-0.11, 0.0, 0.11):
        cut = bone(p, (x + 0.65, BASE + 0.32, z + k + 0.02), (x + 0.83, BASE, z + k + 0.02), 0.022, 0.026)
        d = carve(d, cut, 0.03)
    return np.maximum(d, BASE - p[:, 1])


def gat_lid(p):
    """A lid over an eye, shut: half a shell, its hinge through the eye."""
    q = p - HEAD - EYE
    shell = carve(egg(q, (-0.03, 0, 0), (0.145, 0.146, 0.146)), egg(q, (-0.03, 0, 0), (0.122, 0.123, 0.123)), 0.004)
    return np.maximum(shell, -0.012 - q[:, 0])


def gat_pupil(p):
    """Laid on the ball, so it stays on it narrow and wide."""
    q = p - HEAD - EYE
    skin = np.abs(egg(q, (-0.045, 0, 0), (0.12, 0.12, 0.12))) - 0.007
    return np.maximum(np.maximum(skin, egg(q, (0, 0, 0), (0.4, 0.094, 0.05))), -q[:, 0])


def moved(m, by):
    return m | {"pos": m["pos"] - by}


def el_gat():
    pale = lambda p, n: np.tile(rgb("#e8b23a"), (len(p), 1))  # noqa: E731
    dark = lambda p, n: np.tile(DEEP * 0.35, (len(p), 1))  # noqa: E731
    plain = bronze(lambda p, n: np.full(len(p), 0.25))
    metal = bronze(cat_rubbed)
    face = HEAD + v(-0.75, -0.75, -0.8), HEAD + v(0.8, 0.8, 0.8)
    near = HEAD + v(0.2, -0.3, -0.75), HEAD + v(0.75, 0.35, 0.75)
    eye = HEAD + EYE - v(0.25, 0.25, 0.25), HEAD + EYE + v(0.25, 0.25, 0.25)
    head = join(sculpt(gat_head, *face, 0.022, 3600, paint=metal), sculpt(cat_whiskers, *near, 0.0125, 420, paint=plain))
    ball = sculpt(lambda p: egg(p - HEAD - EYE, (-0.045, 0, 0), (0.12, 0.12, 0.12)), *eye, 0.014, 260, paint=pale)
    slit = sculpt(gat_pupil, *eye, 0.007, 160, paint=dark)
    return {
        "gat_trunk": {"bronze": moved(sculpt(gat_trunk, v(-2.7, 0.3, -1.15), v(2.4, 2.8, 1.15), 0.035, 3600, paint=metal), DOWN)},
        "gat_head": {"bronze": moved(head, HEAD)},
        "gat_eye": {"bronze": moved(ball, HEAD + EYE)},
        "gat_slit": {"bronze": moved(slit, HEAD + EYE)},
        "gat_lid": {"bronze": moved(sculpt(gat_lid, *eye, 0.01, 200, paint=plain), HEAD + EYE)},
        "gat_leg": {"bronze": moved(sculpt(gat_leg, v(0.4, BASE - 0.06, -0.1), v(2.1, 1.7, 1.15), 0.025, 1100, paint=metal), HIP)},
    }


def bake():
    OUT.mkdir(exist_ok=True)
    write_glb(OUT / "statues.glb", slimmed({"big_cat": big_cat()}, CLOSE))
    bake_gat()


def bake_gat():
    write_glb(OUT.parent.parent / "view" / "models" / "gat.glb", slimmed(el_gat(), CLOSE))


if __name__ == "__main__":
    bake_gat() if "--gat" in sys.argv else bake()
    print("baked the statues")
