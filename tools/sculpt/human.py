"""Sculpts the player's human (docs/specs/human-body.md) into view/models/.

    python tools/sculpt/human.py [body|head0|head1|hair|bits ...]

Every garment and the bare arms and legs are skins on the same ten bones, resting with
the arms held a little out;
the head, hair, hands, shoes, phone and reel are rigid and hang on the game's
own joints. Numbers shared with view/human_body.gd carry its names.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *  # noqa: E402,F403
from slim import slim  # noqa: E402

OUT = Path(__file__).resolve().parent.parent.parent / "view" / "models"

HIP_Y, CHEST_UP = 0.68, 0.2
HIP_X, HIP_DROP = 0.078, 0.02
THIGH, SHANK, ANKLE_Y = 0.3, 0.29, 0.085
SHOULDER = v(0.15, 0.235, 0.005)  # from the chest
UPPER, FOREARM = 0.22, 0.21
OUTWARD = np.radians(38.0)  # the arms, at rest

CHEST = v(0.0, HIP_Y + CHEST_UP, 0.0)


def joints(side):
    s = CHEST + SHOULDER * v(side, 1, 1)
    along = v(side * np.sin(OUTWARD), -np.cos(OUTWARD), 0.0)
    e = s + along * UPPER
    w = e + along * FOREARM
    h = v(side * HIP_X, HIP_Y - HIP_DROP, 0.0)
    k = h + v(side * 0.012, -THIGH, -0.004)
    a = k + v(side * 0.004, -SHANK, 0.004)
    return {"s": s, "e": e, "w": w, "h": h, "k": k, "a": a, "along": along}


L, R = joints(-1.0), joints(1.0)


def rest():
    out = {"hips": at(v(0, HIP_Y, 0)), "chest": at(CHEST)}
    for tag, j in (("l", L), ("r", R)):
        out["upper_" + tag] = hang(j["s"], j["e"])
        out["fore_" + tag] = hang(j["e"], j["w"])
        out["thigh_" + tag] = hang(j["h"], j["k"])
        out["shank_" + tag] = hang(j["k"], j["a"])
    return out


BONES = list(rest())


def folds(p, c, axis, reach, deep, waves, turn_=0.0):
    """Creases across a sleeve or a leg, deepest at c."""
    q = p - c
    s = q @ axis
    round_ = np.arctan2(q[:, 0] * axis[1] - q[:, 1] * axis[0], q[:, 2]) + turn_
    fade = np.exp(-((s / reach) ** 2))
    return deep * fade * np.sin(s * waves + 0.9 * np.sin(round_ * 2.0 + s * 9.0))


def trunk(p):
    d = egg(p, (0, 1.0, 0.005), (0.172, 0.19, 0.128))
    d = melt(d, egg(p, (0, 0.8, -0.012), (0.196, 0.165, 0.158)), 0.11)
    d = melt(d, egg(p, (0, 0.7, -0.006), (0.176, 0.055, 0.148)), 0.05)
    for side in (-1, 1):
        d = melt(d, bone(p, (side * 0.03, 1.15, 0.012), (side * 0.135, 1.115, 0.008), 0.06, 0.066), 0.06)
    # it hangs in soft swags over the band
    a = np.arctan2(p[:, 0], p[:, 2])
    swag = np.exp(-(((p[:, 1] - 0.735) / 0.055) ** 2))
    return d - 0.0055 * swag * np.sin(a * 5.0 + 1.1 * np.sin(p[:, 1] * 60.0))


def sleeve(p, j):
    d = tube(p, [j["s"], j["e"], j["w"] - j["along"] * 0.045], [0.07, 0.066, 0.064], 0.02)
    d = melt(d, egg(p, j["w"] - j["along"] * 0.055, (0.069, 0.069, 0.069)), 0.03)
    d = d - folds(p, j["e"], j["along"], 0.07, 0.0045, 95.0)
    return d - folds(p, j["w"] - j["along"] * 0.055, j["along"], 0.035, 0.0045, 150.0, 1.0)


def band(p, c, axis, big, wide, half, ribs):
    """A ribbed knit band round `axis`."""
    q = p - c
    s = q @ axis
    flat = q - s[:, None] * axis
    x = flat @ v(1, 0, 0) / wide
    z = flat[:, 2]
    y = flat @ np.cross(axis, v(1, 0, 0)) if abs(axis[1]) < 0.9 else z
    if abs(axis[1]) < 0.9:
        side = np.cross(axis, v(0, 0, 1))
        x, y = flat @ (side / np.linalg.norm(side)), z
    r = np.hypot(x, y)
    rib = 0.0022 * np.cos(np.arctan2(y, x) * ribs)
    q2 = np.stack([np.abs(r - big - rib) - 0.004, np.abs(s) - (half - 0.008)], axis=1)
    out = np.linalg.norm(np.maximum(q2, 0), axis=1) + np.minimum(q2.max(axis=1), 0)
    return out - 0.008


def hood(p):
    lean = turn(rx=0.5)
    d = ring(p, (0, 1.178, 0.022), 0.095, 0.036, lean, 1.12)
    d = melt(d, egg(p, (0, 1.125, 0.125), (0.128, 0.105, 0.062), turn(rx=-0.25)), 0.05)
    d = carve(d, egg(p, (0, 1.24, 0.07), (0.092, 0.085, 0.075)), 0.03)
    return d - 0.003 * np.sin(p[:, 0] * 55 + 5 * p[:, 1]) * smooth(0.04, 0.12, p[:, 2])


def hoodie(p):
    d = trunk(p)
    for j in (L, R):
        d = melt(d, sleeve(p, j), 0.035)
    # one pouch pocket across the belly
    lid = np.maximum(np.abs(p[:, 0]) - 0.125 + 0.55 * np.maximum(p[:, 1] - 0.78, 0), np.abs(p[:, 1] - 0.79) - 0.068)
    pouch = np.maximum(trunk(p) - 0.013, np.maximum(lid, p[:, 2] + 0.04))
    d = melt(d, pouch, 0.006)
    d = melt(d, hood(p), 0.012)
    return carve(d, bone(p, (0, 1.12, 0.0), (0, 1.3, -0.01), 0.062, 0.085), 0.02)


def bands(p):
    d = band(p, v(0, 0.655, -0.004), v(0, 1, 0), 0.142, 1.16, 0.034, 26)
    for j in (L, R):
        d = np.minimum(d, band(p, j["w"] - j["along"] * 0.004, j["along"], 0.044, 1.0, 0.026, 13))
    return d


def cords(p):
    d = None
    for side in (-1, 1):
        a, b, c = v(side * 0.042, 1.13, -0.11), v(side * 0.05, 1.06, -0.134), v(side * 0.044, 0.985 - side * 0.012, -0.141)
        e = tube(p, [a, b, c], [0.0062, 0.0062, 0.0062])
        e = np.minimum(e, bone(p, c, c + v(0, -0.022, 0), 0.0092, 0.008))
        d = e if d is None else np.minimum(d, e)
    return d


def pants(p):
    d = egg(p, (0, 0.635, 0.0), (0.152, 0.095, 0.128))
    for j in (L, R):
        leg = tube(p, [j["h"], j["k"], j["a"] + v(0, 0.045, 0)], [0.086, 0.069, 0.066], 0.02)
        leg = leg - folds(p, j["k"], v(0, 1, 0), 0.05, 0.004, 100.0)
        leg = leg - folds(p, j["a"] + v(0, 0.075, 0), v(0, 1, 0), 0.05, 0.005, 120.0, 0.7)
        leg = melt(leg, ring(p, j["a"] + v(0, 0.036, 0), 0.056, 0.0145), 0.006)
        leg = carve(leg, bone(p, j["a"] + v(0, -0.1, 0), j["a"] + v(0, 0.04, 0), 0.046, 0.046), 0.008)
        d = melt(d, leg, 0.022)
    return d


def clothes(p):
    return np.minimum(np.minimum(hoodie(p), pants(p)), bands(p))


# --- the other tops ----------------------------------------------------------


def neckhole(p, d, wide=0.0):
    return carve(d, bone(p, (0, 1.13, 0.0), (0, 1.3, -0.01), 0.062 + wide, 0.09 + wide), 0.008)


def shirt_trunk(p, hem):
    """Hanging loose over the pants, cut off at `hem` (one height or one a point)."""
    d = melt(trunk(p) + 0.006, egg(p, (0, 0.675, -0.006), (0.172, 0.12, 0.146)), 0.05)
    d = np.maximum(d, hem - p[:, 1])
    inside = egg(p, (0, 0.6, -0.004), (0.16, 0.09, 0.134))
    return carve(d, inside, 0.004)


def short_sleeve(p, j):
    end = j["s"] + j["along"] * 0.135
    d = tube(p, [j["s"] - j["along"] * 0.01, end], [0.069, 0.077], 0.02)
    d = np.maximum(d, (p - end) @ j["along"])
    d = d - folds(p, j["s"] + j["along"] * 0.06, j["along"], 0.05, 0.003, 90.0)
    return carve(d, bone(p, end - j["along"] * 0.022, end + j["along"] * 0.05, 0.062, 0.066), 0.004)


def tee(p):
    d = shirt_trunk(p, 0.618 + 0.006 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 3.0))
    for j in (L, R):
        d = melt(d, short_sleeve(p, j), 0.03)
    return neckhole(p, d)


def collar(p):
    return ring(p, (0, 1.163, -0.002), 0.069, 0.0105, turn(rx=-0.12), 1.06)


def sweater(p):
    d = trunk(p) - 0.004
    for j in (L, R):
        d = melt(d, sleeve(p, j) - 0.003, 0.04)
    return neckhole(p, d)


def roll(p):
    """A collar folded over, and the knit round the hem and the wrists."""
    d = ring(p, (0, 1.168, -0.002), 0.082, 0.021, turn(rx=-0.06), 1.05)
    d = melt(d, ring(p, (0, 1.196, -0.004), 0.076, 0.017, turn(rx=-0.06), 1.05), 0.012)
    return np.minimum(d, bands(p))


def slim_sleeve(p, j, fat=0.0):
    end = j["w"] - j["along"] * 0.004
    d = tube(p, [j["s"], j["e"], end], [0.065 + fat, 0.058 + fat, 0.05 + fat], 0.02)
    d = d - folds(p, j["e"], j["along"], 0.07, 0.004, 95.0)
    d = np.maximum(d, (p - end) @ j["along"])
    return carve(d, bone(p, end - j["along"] * 0.015, end + j["along"] * 0.05, 0.039 + fat, 0.042 + fat), 0.003)


def cuff(p, j, fat=0.0):
    c = j["w"] - j["along"] * 0.02
    return band(p, c, j["along"], 0.0425 + fat, 1.0, 0.02, 0)


def wings(p, out=0.0):
    """A turned-down collar: a stand, and two points lying on the chest."""
    d = ring(p, (0, 1.17, -0.002), 0.07 + out, 0.0115, turn(rx=-0.1), 1.05)
    d = melt(d, ring(p, (0, 1.157, -0.002), 0.081 + out, 0.0105, turn(rx=-0.16), 1.06), 0.014)
    x, y = np.abs(p[:, 0]), p[:, 1]
    a, b, c = (0.009 + out, 1.15), (0.086 + out, 1.166), (0.064 + out, 1.07)
    flap = None
    for (ax, ay), (bx, by) in ((b, a), (a, c), (c, b)):
        away = ((by - ay) * (x - ax) - (bx - ax) * (y - ay)) / np.hypot(bx - ax, by - ay)
        flap = away if flap is None else np.maximum(flap, away)
    lie = np.abs(trunk(p) - 0.008 - out) - 0.0055
    return melt(d, np.maximum(np.maximum(flap, lie), p[:, 2] + 0.02), 0.006)


def placket(p, f, wide=0.0145):
    return np.maximum(f(p) - 0.0045, np.maximum(np.abs(p[:, 0]) - wide, np.maximum(p[:, 2], p[:, 1] - 1.14)))


def shirt_hem(p):
    return 0.6 + 0.032 * smooth(0.06, 0.17, np.abs(p[:, 0]))


def shirt(p):
    f = lambda q: shirt_trunk(q, shirt_hem(q))  # noqa: E731
    d = f(p)
    for j in (L, R):
        d = melt(d, slim_sleeve(p, j), 0.03)
    d = melt(d, placket(p, f), 0.003)
    d = np.minimum(d, np.minimum(cuff(p, L), cuff(p, R)))
    return np.minimum(neckhole(p, d, -0.004), wings(p))


def front_of(f, x, y):
    """Where the front of f is at (x, y)."""
    z = np.linspace(-0.3, 0.0, 601)
    d = f(np.stack([np.full(601, x), np.full(601, y), z], axis=1))
    return v(x, y, z[np.argmax(d < 0)])


def studs(p, f, xs, ys, size=0.0072):
    d = None
    for x in xs:
        for y in ys:
            e = egg(p, front_of(f, x, y), (size, size, size * 0.6))
            d = e if d is None else np.minimum(d, e)
    return d


def shirt_buttons(p):
    return studs(p, shirt, (0.0,), np.linspace(0.69, 1.1, 6))


def open_front(p):
    """What an open jacket leaves bare down the middle."""
    return np.maximum(np.abs(p[:, 0]) - (0.034 + 0.05 * smooth(0.95, 1.16, p[:, 1])), p[:, 2] + 0.02)


def jacket(p):
    d = melt(trunk(p) - 0.01, egg(p, (0, 0.72, -0.006), (0.186, 0.07, 0.156)), 0.04)
    d = np.maximum(d, 0.668 - p[:, 1])
    for j in (L, R):
        d = melt(d, slim_sleeve(p, j, 0.01), 0.03)
    hem = np.maximum(trunk(p) - 0.0155, np.abs(p[:, 1] - 0.694) - 0.024)
    d = melt(d, hem, 0.004)
    d = np.minimum(d, np.minimum(cuff(p, L, 0.01), cuff(p, R, 0.01)))
    d = neckhole(p, d, 0.006)
    d = carve(d, open_front(p), 0.008)
    d = carve(d, trunk(p) - 0.001, 0.004)
    return np.minimum(d, carve(wings(p, 0.011), np.abs(p[:, 0]) - 0.03 + 100 * (p[:, 2] > -0.03), 0.006))


def under(p):
    """The T-shirt under it."""
    return neckhole(p, shirt_trunk(p, 0.628) - 0.003)


def jacket_studs(p):
    return studs(p, jacket, (0.062,), np.linspace(0.76, 1.02, 4), 0.008)


# --- the other bottoms, and who is in them -----------------------------------


def shorts(p):
    d = egg(p, (0, 0.635, 0.0), (0.154, 0.095, 0.13))
    for j in (L, R):
        end = v(j["k"][0], 0.432, 0.0)
        leg = tube(p, [j["h"], end], [0.088, 0.093], 0.02)
        leg = np.maximum(leg, end[1] - p[:, 1])
        leg = leg - folds(p, v(j["k"][0], 0.49, 0), v(0, 1, 0), 0.06, 0.0035, 80.0)
        leg = carve(leg, bone(p, end + v(0, 0.02, 0), end - v(0, 0.08, 0), 0.079, 0.08), 0.005)
        d = melt(d, leg, 0.02)
    return d


def skirt(p):
    y = p[:, 1]
    down = smooth(0.74, 0.4, y)
    a = np.arctan2(p[:, 0], p[:, 2])
    wave = 0.007 * down * np.cos(a * 11.0) + 0.004 * down * np.sin(a * 5.0 + 1.0)
    wide = 0.136 + 0.07 * (np.clip((0.735 - y) / 0.33, 0, 1.2)) ** 0.75
    r = np.hypot(p[:, 0] / 1.13, p[:, 2])
    d = (r - wide - wave) * 0.85
    shell_ = np.maximum(np.maximum(d, y - 0.735), 0.408 - y)
    shell_ = np.maximum(shell_, -np.maximum(d + 0.014, y - 0.66))
    return shell_ - 0.002


def bare_arm(p, j):
    d = tube(p, [j["s"] + j["along"] * 0.01, j["e"], j["w"] + j["along"] * 0.006], [0.052, 0.041, 0.031], 0.02)
    return melt(d, egg(p, j["e"] + j["along"] * 0.055, (0.04, 0.062, 0.041), np.stack([np.cross(j["along"], v(0, 0, 1)), j["along"], v(0, 0, 1)], axis=1)), 0.03)


def bare_arms(p):
    return np.minimum(bare_arm(p, L), bare_arm(p, R))


def bare_legs(p):
    d = None
    for j in (L, R):
        e = tube(p, [j["h"] + v(0, -0.03, 0), j["k"], j["a"] + v(0, 0.0, 0)], [0.076, 0.05, 0.0325], 0.02)
        e = melt(e, egg(p, j["k"] + v(0, -0.085, 0.014), (0.043, 0.075, 0.043)), 0.03)
        e = melt(e, egg(p, j["k"] + v(0, 0.0, -0.016), (0.034, 0.036, 0.036)), 0.02)
        d = e if d is None else np.minimum(d, e)
    return d


def outfit(*parts):
    def whole(p):
        return np.min([f(p) for f in parts], axis=0)

    return whole


def arm_share(p, j):
    """How much of a point follows the upper arm, and of that the forearm."""
    s = (p - j["s"]) @ j["along"]
    near = smooth(-0.022, 0.022, trunk(p) - sleeve(p, j)) * (np.sign(p[:, 0]) == np.sign(j["s"][0]))
    return smooth(-0.045, 0.06, s) * near, smooth(-0.045, 0.045, s - UPPER)


CLOSE = 0.0009  # m a garment may move to save triangles: the editor sees it from 1.5 m


def skin(m, on):
    """Ties a sculpt to the bones: `on` is what it is worn on."""
    m = slim(m, CLOSE)
    p = m["pos"]
    w = np.zeros((len(p), len(BONES)))
    if on == "skirt":
        # the cloth between two legs goes halfway with either
        side = smooth(-0.17, 0.17, p[:, 0])
        down = 0.86 * smooth(0.0, 0.2, HIP_Y - p[:, 1])
        w[:, BONES.index("thigh_r")] = down * side
        w[:, BONES.index("thigh_l")] = down * (1 - side)
        w[:, 0] = 1 - down
    elif on == "bare arms":
        for tag, j in (("l", L), ("r", R)):
            mine = np.sign(p[:, 0]) == np.sign(j["s"][0])
            fore = smooth(-0.045, 0.045, (p - j["s"]) @ j["along"] - UPPER)
            w[:, BONES.index("upper_" + tag)] = mine * (1 - fore)
            w[:, BONES.index("fore_" + tag)] = mine * fore
    elif on == "legs":
        for tag, j in (("l", L), ("r", R)):
            on = smooth(-0.016, 0.016, p[:, 0] * np.sign(j["h"][0]))
            down = smooth(-0.035, 0.06, j["h"][1] - p[:, 1]) * on
            low = smooth(-0.045, 0.045, j["k"][1] - p[:, 1])
            w[:, BONES.index("thigh_" + tag)] = down * (1 - low)
            w[:, BONES.index("shank_" + tag)] = down * low
        w[:, 0] = np.maximum(1.0 - w.sum(axis=1), 0.0)
    else:
        up = smooth(0.72, 0.98, p[:, 1])
        left = np.ones(len(p))
        for tag, j in (("l", L), ("r", R)):
            arm, fore = arm_share(p, j)
            w[:, BONES.index("upper_" + tag)] = arm * (1 - fore)
            w[:, BONES.index("fore_" + tag)] = arm * fore
            left = left - arm
        w[:, 0] = np.maximum(left, 0) * (1 - up)
        w[:, 1] = np.maximum(left, 0) * up
    order = np.argsort(-w, axis=1)[:, :4]
    top = np.take_along_axis(w, order, axis=1)
    m["joints"], m["weights"] = order, top / top.sum(axis=1, keepdims=True)
    return m


LO, HI = (-0.5, 0.56, -0.24), (0.5, 1.32, 0.24)
LEGS = ((-0.26, 0.06, -0.24), (0.26, 0.78, 0.24))
NECK = ((-0.16, 1.05, -0.17), (0.16, 1.28, 0.15))


def knit_shade(p, _n):
    return np.full((len(p), 3), 0.86)


# each on its own, so that they can be baked side by side: (garment, cloth) -> sculpt
GARMENTS = {
    ("Hoodie", "jacket"): lambda: skin(sculpt(hoodie, LO, HI, 0.0065, 7000, clothes), "trunk"),
    ("Hoodie", "knit"): lambda: skin(sculpt(bands, LO, HI, 0.0045, 4200, clothes, knit_shade), "trunk"),
    ("Hoodie", "cord"): lambda: skin(sculpt(cords, (-0.1, 0.9, -0.2), (0.1, 1.2, -0.05), 0.003, 900, outfit(clothes, cords)), "trunk"),
    ("Tee", "jacket"): lambda: skin(sculpt(tee, LO, HI, 0.006, 6000, outfit(tee, collar, bare_arms, pants)), "trunk"),
    ("Tee", "knit"): lambda: skin(sculpt(collar, *NECK, 0.004, 900, None, knit_shade), "trunk"),
    ("Sweater", "jacket"): lambda: skin(sculpt(sweater, LO, HI, 0.0065, 6500, outfit(sweater, roll, pants)), "trunk"),
    ("Sweater", "knit"): lambda: skin(sculpt(roll, LO, HI, 0.0045, 5200, outfit(sweater, roll, pants), knit_shade), "trunk"),
    ("Shirt", "jacket"): lambda: skin(sculpt(shirt, LO, HI, 0.0052, 9000, outfit(shirt, pants)), "trunk"),
    ("Shirt", "button"): lambda: skin(sculpt(shirt_buttons, (-0.02, 0.66, -0.2), (0.02, 1.13, -0.05), 0.0022, 700), "trunk"),
    ("Jacket", "jacket"): lambda: skin(sculpt(jacket, LO, HI, 0.0052, 10000, outfit(jacket, under, pants)), "trunk"),
    ("Jacket", "button"): lambda: skin(sculpt(jacket_studs, (0.04, 0.7, -0.2), (0.09, 1.08, -0.04), 0.0024, 500), "trunk"),
    ("Jacket", "under"): lambda: skin(sculpt(under, LO, HI, 0.0065, 3500, outfit(jacket, under, pants)), "trunk"),
    ("Jacket", "underknit"): lambda: skin(sculpt(collar, *NECK, 0.004, 900, None, knit_shade), "trunk"),
    ("Arms", "skin"): lambda: skin(sculpt(bare_arms, LO, HI, 0.0052, 2600, outfit(bare_arms, tee)), "bare arms"),
    ("Pants", "pants"): lambda: skin(sculpt(pants, *LEGS, 0.006, 4400, clothes), "legs"),
    ("Shorts", "pants"): lambda: skin(sculpt(shorts, *LEGS, 0.0055, 4000, outfit(shorts, bare_legs, tee)), "legs"),
    ("Skirt", "pants"): lambda: skin(sculpt(skirt, *LEGS, 0.0055, 5200, outfit(skirt, bare_legs, tee)), "skirt"),
    ("Legs", "leg"): lambda: skin(sculpt(bare_legs, *LEGS, 0.0052, 3000, outfit(bare_legs, shorts)), "legs"),
}


def sew(key):
    return GARMENTS[key]()


def body():
    from multiprocessing import Pool

    with Pool(3) as pool:
        made = pool.map(sew, GARMENTS, chunksize=1)
    meshes = {}
    for (name, cloth), m in zip(GARMENTS, made):
        meshes.setdefault(name, {})[cloth] = m
    write_glb(OUT / "human_body.glb", meshes, rest())


# --- heads -----------------------------------------------------------------
# In the head's own frame: 0 is the neck's top, where it nods.

EYE = v(0.06, 0.206, -0.122)
EYE_R = 0.05


def face(p, k):
    d = egg(p, (0, 0.243, 0.012), (0.17, 0.168, 0.168))
    d = melt(d, egg(p, (0, 0.128, -0.018), (k["jaw"], 0.098, 0.128)), 0.07)
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    d = melt(d, egg(q, (0.082, 0.132, -0.088), (0.056, 0.047, 0.05)), 0.045)
    d = melt(d, egg(p, (0, 0.062, -0.088), (0.062, 0.036, 0.044)), 0.06)
    d = melt(d, bone(p, (0, -0.12, 0.022), (0, 0.06, 0.012), 0.05, 0.056), 0.03)
    # sockets, so the eyes sit in the face and not on it
    d = carve(d, egg(q, EYE + v(0.004, -0.002, -0.03), (0.056, 0.053, 0.05)), 0.03)
    d = melt(d, egg(q, EYE + v(0.0, -0.05, -0.012), (0.042, 0.016, 0.026), turn(rz=0.15)), 0.022)
    # nose: one good bulb
    n = k["nose"]
    d = melt(d, bone(p, (0, 0.205, -0.148), (0, 0.165, -0.182), 0.016, 0.02), 0.022)
    d = melt(d, egg(p, (0, 0.152, -0.192), (n, n * 0.88, n)), 0.014)
    d = melt(d, egg(q, (n * 0.86, 0.146, -0.176), (n * 0.5, n * 0.46, n * 0.62)), 0.009)
    # ears, under the headphones
    d = melt(d, egg(q, (0.172, 0.168, 0.02), (0.018, 0.045, 0.03), turn(rx=-0.15)), 0.012)
    return d


def cups(p):
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    return egg(q, (0.196, 0.178, 0.016), (0.03, 0.066, 0.058))


def cushions(p):
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    spin = turn(rz=np.pi / 2)
    return ring(q, (0.178, 0.178, 0.016), 0.043, 0.0175, spin)


def arc(p, fat=0.0145):
    a = np.linspace(0.0, np.pi, 17)
    pts = [v(np.cos(x) * 0.203, 0.19 + np.sin(x) * 0.262, 0.018) for x in a]
    q = p.copy()
    flat = tube(q * v(1, 1, 0.55) + v(0, 0, 0.018 * 0.45), pts, [fat * 0.8] * 17)
    return flat


def caps(p):
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    return egg(q, (0.222, 0.178, 0.016), (0.012, 0.036, 0.032))


def mop(p):
    """Bed hair, swept to one side by nothing but sleep."""
    d = egg(p, (0, 0.262, 0.028), (0.18, 0.165, 0.176))
    d = melt(d, egg(p, (0, 0.15, 0.085), (0.142, 0.115, 0.112)), 0.05)
    d = carve(d, egg(p, (0, 0.13, -0.17), (0.182, 0.172, 0.15)), 0.02)
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    d = carve(d, egg(q, (0.2, 0.16, 0.0), (0.06, 0.09, 0.075)), 0.02)
    locks = [
        # the fringe, from a parting on her human's left
        ((0.075, 0.405, -0.02), (0.02, 0.45, -0.17), (-0.105, 0.33, -0.185), 0.05),
        ((0.06, 0.41, -0.03), (-0.06, 0.45, -0.12), (-0.175, 0.32, -0.12), 0.05),
        ((0.085, 0.395, -0.03), (0.06, 0.42, -0.16), (-0.03, 0.325, -0.205), 0.042),
        ((0.09, 0.39, -0.03), (0.13, 0.39, -0.13), (0.075, 0.305, -0.185), 0.038),
        ((0.1, 0.375, -0.01), (0.17, 0.37, -0.09), (0.155, 0.27, -0.125), 0.038),
        ((-0.04, 0.42, 0.01), (-0.15, 0.42, -0.04), (-0.2, 0.3, -0.06), 0.046),
        # the crown
        ((0.03, 0.42, 0.04), (-0.02, 0.485, 0.05), (-0.075, 0.475, 0.09), 0.036),
        ((0.05, 0.42, 0.06), (0.07, 0.48, 0.09), (0.03, 0.49, 0.135), 0.03),
        ((0.0, 0.42, 0.06), (0.03, 0.46, 0.15), (0.015, 0.4, 0.215), 0.05),
        ((0.06, 0.4, 0.04), (0.17, 0.42, 0.08), (0.19, 0.32, 0.12), 0.046),
        ((-0.05, 0.41, 0.05), (-0.16, 0.42, 0.1), (-0.185, 0.31, 0.135), 0.046),
        # the back and the nape
        ((0.05, 0.34, 0.17), (0.09, 0.27, 0.235), (0.07, 0.165, 0.215), 0.05),
        ((-0.05, 0.34, 0.17), (-0.08, 0.27, 0.24), (-0.075, 0.16, 0.21), 0.05),
        ((0.0, 0.33, 0.18), (0.0, 0.25, 0.25), (0.012, 0.12, 0.215), 0.05),
        ((0.12, 0.3, 0.12), (0.19, 0.22, 0.15), (0.14, 0.12, 0.15), 0.04),
        ((-0.12, 0.3, 0.12), (-0.19, 0.22, 0.15), (-0.145, 0.11, 0.145), 0.04),
        ((0.04, 0.16, 0.18), (0.05, 0.09, 0.2), (0.075, 0.035, 0.16), 0.036),
        ((-0.04, 0.16, 0.18), (-0.05, 0.09, 0.2), (-0.07, 0.03, 0.155), 0.036),
        # in front of the ears
        ((0.155, 0.28, -0.05), (0.18, 0.22, -0.07), (0.16, 0.13, -0.065), 0.024),
        ((-0.155, 0.28, -0.05), (-0.18, 0.22, -0.07), (-0.16, 0.13, -0.065), 0.024),
    ]
    for a, b, c, fat in locks:
        d = melt(d, lock(p, a, b, c, fat), 0.012)
    return carve(d, arc(p, 0.022), 0.012)


def updo(p):
    """Pulled back, a bun as big as a tangerine and two strands that got out."""
    d = egg(p, (0, 0.252, 0.03), (0.182, 0.168, 0.176))
    d = melt(d, egg(p, (0, 0.16, 0.08), (0.14, 0.11, 0.105)), 0.05)
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    d = carve(d, egg(q, (0.2, 0.16, 0.0), (0.06, 0.09, 0.075)), 0.02)
    # combed toward the bun
    around = np.arctan2(p[:, 0], 0.42 - p[:, 1])
    d = d - 0.0028 * np.sin(around * 22.0) * smooth(0.28, 0.4, p[:, 1]) * smooth(-0.1, 0.0, p[:, 2])
    d = carve(d, egg(p, (0, 0.13, -0.17), (0.165, 0.222, 0.15)), 0.012)
    knot = egg(p, (0, 0.478, 0.075), (0.092, 0.08, 0.09))
    c = p - v(0, 0.478, 0.075)
    knot = knot - 0.007 * np.sin(np.arctan2(c[:, 0], c[:, 2]) * 3.0 + c[:, 1] * 70.0)
    d = melt(d, knot, 0.012)
    for a, b, e, fat in [
        ((0.13, 0.33, -0.09), (0.19, 0.27, -0.13), (0.15, 0.13, -0.115), 0.017),
        ((-0.13, 0.33, -0.09), (-0.2, 0.25, -0.12), (-0.165, 0.1, -0.1), 0.019),
        ((0.02, 0.41, -0.05), (0.06, 0.44, -0.16), (0.12, 0.345, -0.16), 0.024),
        ((-0.01, 0.41, -0.05), (-0.07, 0.44, -0.15), (-0.13, 0.33, -0.145), 0.026),
        ((0.04, 0.1, 0.17), (0.06, 0.05, 0.19), (0.04, 0.0, 0.14), 0.02),
    ]:
        d = melt(d, lock(p, a, b, e, fat), 0.01)
    return carve(d, arc(p, 0.022), 0.012)


def scalp(p, chin=0.13, wide=0.182):
    """Hair close to the skull, off the face and the ears: what every style
    below grows from."""
    d = egg(p, (0, 0.255, 0.029), (0.181, 0.167, 0.176))
    d = melt(d, egg(p, (0, 0.155, 0.083), (0.142, 0.113, 0.108)), 0.05)
    d = carve(d, egg(p, (0, chin, -0.17), (wide, 0.18, 0.15)), 0.018)
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    return carve(d, egg(q, (0.2, 0.16, 0.0), (0.06, 0.09, 0.075)), 0.02)


def grown(p, d, locks, soft=0.012):
    for a, b, c, fat in locks:
        d = melt(d, lock(p, a, b, c, fat), soft)
    return carve(d, arc(p, 0.022), 0.012)


def both(*locks):
    """The same locks on either side."""
    flip = v(-1, 1, 1)
    return [k for a, b, c, f in locks for k in ((a, b, c, f), (v(*a) * flip, v(*b) * flip, v(*c) * flip, f))]


def crop(p):
    """Clippers, and a quiff somebody still has faith in."""
    return grown(p, scalp(p, 0.15, 0.17), [
        ((-0.05, 0.4, 0.0), (-0.055, 0.455, -0.09), (-0.06, 0.45, -0.165), 0.044),
        ((0.0, 0.405, 0.0), (0.0, 0.475, -0.09), (0.005, 0.475, -0.18), 0.048),
        ((0.05, 0.4, 0.0), (0.06, 0.46, -0.09), (0.075, 0.45, -0.165), 0.044),
        ((0.0, 0.41, 0.06), (0.0, 0.455, 0.02), (0.0, 0.45, -0.08), 0.05),
    ], 0.02)


def curls(p):
    """A cloud of them: balls on the skull, by the golden angle."""
    d = scalp(p)
    for i in range(74):
        y = 1.0 - 1.5 * (i + 0.5) / 74
        a = i * 2.39996
        r = np.sqrt(max(0.0, 1.0 - y * y))
        n = v(np.cos(a) * r, y, np.sin(a) * r)
        at_ = v(0, 0.262, 0.035) + n * v(0.197, 0.188, 0.196)
        # none over the eyes, the ears or the cheeks
        if at_[2] < -0.05 and at_[1] < 0.345 or abs(at_[0]) > 0.14 and at_[1] < 0.27 and at_[2] < 0.07:
            continue
        fat = 0.041 + 0.009 * np.sin(i * 1.7)
        d = melt(d, egg(p, at_, (fat, fat, fat)), 0.008)
    return carve(d, arc(p, 0.024), 0.012)


def ponytail(p):
    """Pulled back in a hurry, and it swings."""
    d = scalp(p, 0.13, 0.165)
    d = melt(d, egg(p, (0, 0.35, 0.2), (0.036, 0.036, 0.036)), 0.02)
    return grown(p, d, [
        ((0.0, 0.35, 0.2), (0.0, 0.36, 0.34), (0.0, 0.06, 0.27), 0.06),
        ((0.02, 0.35, 0.2), (0.055, 0.3, 0.34), (0.04, -0.01, 0.235), 0.046),
        ((-0.02, 0.35, 0.2), (-0.055, 0.3, 0.34), (-0.035, -0.04, 0.23), 0.046),
        ((0.05, 0.405, -0.03), (0.02, 0.445, -0.15), (-0.09, 0.345, -0.175), 0.036),
        ((0.07, 0.4, -0.03), (0.09, 0.43, -0.14), (0.12, 0.33, -0.155), 0.034),
        ((0.13, 0.32, -0.09), (0.185, 0.26, -0.125), (0.155, 0.15, -0.11), 0.016),
    ])


def bob(p):
    """Cut straight at the jaw, with a fringe."""
    d = scalp(p, 0.115, 0.17)
    d = melt(d, egg(p, (0, 0.2, 0.09), (0.19, 0.17, 0.135)), 0.03)
    d = grown(p, d, both(
        ((0.13, 0.33, -0.03), (0.215, 0.25, -0.075), (0.175, 0.075, -0.085), 0.034),
        ((0.13, 0.34, 0.08), (0.235, 0.24, 0.1), (0.19, 0.06, 0.09), 0.05),
        ((0.03, 0.41, -0.03), (0.04, 0.45, -0.16), (0.035, 0.325, -0.195), 0.044),
        ((0.07, 0.4, -0.03), (0.105, 0.43, -0.13), (0.105, 0.325, -0.165), 0.042),
    ))
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    d = carve(d, egg(q, (0.215, 0.178, 0.016), (0.045, 0.072, 0.066)), 0.01)
    return np.maximum(d, 0.062 - p[:, 1])


def long(p):
    """Down the back, and in the way."""
    d = scalp(p, 0.12, 0.166)
    d = melt(d, egg(p, (0, 0.13, 0.125), (0.165, 0.24, 0.085)), 0.04)
    d = grown(p, d, both(
        ((0.015, 0.42, -0.04), (0.09, 0.44, -0.15), (0.165, 0.27, -0.125), 0.04),
        ((0.13, 0.33, -0.05), (0.21, 0.23, -0.1), (0.165, 0.0, -0.075), 0.032),
        ((0.13, 0.33, 0.1), (0.21, 0.2, 0.13), (0.15, -0.07, 0.105), 0.052),
        ((0.05, 0.34, 0.17), (0.08, 0.2, 0.25), (0.065, -0.1, 0.165), 0.055),
    ))
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    return carve(d, egg(q, (0.215, 0.178, 0.016), (0.045, 0.072, 0.066)), 0.01)


STYLES = {"Crop": crop, "Curls": curls, "Ponytail": ponytail, "Bob": bob, "Long": long}


def hair():
    """The styles a player may choose besides the two heads' own
    (docs/specs/your-human.md)."""
    k = HEADS[0]
    parts = {}
    for name, f in STYLES.items():
        whole = lambda p, f=f: np.minimum(np.minimum(face(p, k), f(p)), cups(p))  # noqa: E731
        parts[name] = {"hair": sculpt(f, (-0.29, -0.17, -0.27), (0.29, 0.62, 0.38), 0.005, 3600, whole, tips)}
    write_glb(OUT / "human_hair.glb", parts)


def tips(p, _n):
    low = 0.8 + 0.2 * smooth(0.1, 0.42, p[:, 1])
    return np.stack([low] * 3, axis=1)


HEADS = [
    {"jaw": 0.132, "nose": 0.033, "hair": mop},
    {"jaw": 0.126, "nose": 0.028, "hair": updo},
]


def head(i):
    k = HEADS[i]

    def whole(p):
        return np.minimum(np.minimum(face(p, k), k["hair"](p)), np.minimum(cups(p), cushions(p)))

    def blush(p, _n):
        q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
        warm = np.exp(-(np.linalg.norm((q - v(0.098, 0.125, -0.13)) / 0.036, axis=1) ** 2))
        warm = np.maximum(warm, 0.9 * np.exp(-(np.linalg.norm((p - v(0, 0.15, -0.215)) / 0.033, axis=1) ** 2)))
        warm = np.maximum(warm, 0.6 * smooth(0.165, 0.185, q[:, 0]))
        return np.stack([np.ones(len(p)), 1 - 0.27 * warm, 1 - 0.25 * warm], axis=1)

    lo, hi = (-0.25, -0.13, -0.27), (0.25, 0.62, 0.3)
    f = lambda p: face(p, k)  # noqa: E731
    write_glb(
        OUT / f"human_head_{i}.glb",
        {
            "Face": {"skin": sculpt(f, lo, hi, 0.0045, 5600, whole, blush)},
            "Hair": {"hair": sculpt(k["hair"], lo, hi, 0.0045, 7500, whole, tips)},
            "Cans": {
                "cans": sculpt(lambda p: np.minimum(cups(p), arc(p)), lo, hi, 0.004, 2200, whole),
                "cushion": sculpt(cushions, lo, hi, 0.004, 900, whole),
                "accent": sculpt(caps, lo, hi, 0.004, 500),
            },
            "Brow": {"hair": sculpt(brow, (-0.06, -0.03, -0.03), (0.06, 0.03, 0.03), 0.003, 500)},
        },
    )


def brow(p):
    return tube(p, [v(-0.034, -0.004, 0.004), v(-0.008, 0.005, -0.003), v(0.036, -0.002, 0.008)], [0.0125, 0.0115, 0.005], 0.01)


# --- hands and what they hold ----------------------------------------------

PHONE = v(0.049, 0.098, 0.008)


def phone_hand(p):
    d = egg(p, (-0.006, -0.066, -0.034), (0.043, 0.048, 0.024))
    d = melt(d, bone(p, (0.0, -0.1, -0.044), (0, -0.135, -0.05), 0.029, 0.03), 0.025)
    for i, y in enumerate((-0.012, -0.041, -0.069, -0.094)):
        far = (0.0, 0.002, 0.0, -0.006)[i]
        pts = [v(0.012, y - 0.006, -0.036), v(0.053 + far, y, -0.026), v(0.064 + far, y + 0.002, 0.002), v(0.047 + far, y + 0.004, 0.0165)]
        d = melt(d, tube(p, pts, [0.0145, 0.0135, 0.0125, 0.0115], 0.006), 0.009)
    return carve(d, box(p, (0, 0, 0), PHONE + 0.0006, 0.007), 0.002)


def thumb(p):
    """From its root, at 0."""
    return tube(p, [v(0, 0, 0), v(-0.026, 0.034, 0.03), v(0.0, 0.068, 0.047)], [0.0175, 0.0155, 0.0125], 0.012)


def fist(p):
    d = egg(p, (0.022, 0.012, 0.0), (0.026, 0.038, 0.047))
    d = melt(d, bone(p, (0.012, 0.03, 0.006), (0.004, 0.062, 0.012), 0.03, 0.03), 0.025)
    for i, z in enumerate((-0.037, -0.0125, 0.0125, 0.036)):
        pts = [v(0.034, 0.006, z), v(0.03, -0.027, z), v(-0.006, -0.034, z), v(-0.027, -0.01, z * 0.95)]
        d = melt(d, tube(p, pts, [0.0145, 0.0138, 0.013, 0.012], 0.006), 0.007)
    return melt(d, tube(p, [v(0.012, 0.028, -0.034), v(-0.018, 0.024, -0.05), v(-0.035, 0.004, -0.038)], [0.017, 0.0145, 0.012], 0.01), 0.008)


def reel(p):
    """A retractable leash as the shops sell them: a flat round case in front of the
    fist, a loop behind it to hold, and the nose the cord comes out of."""
    q = p - v(0, -0.05, -0.105)
    flat = np.stack([np.hypot(q[:, 1], q[:, 2]) - 0.056, np.abs(q[:, 0]) - 0.016], axis=1)
    d = np.linalg.norm(np.maximum(flat, 0), axis=1) + np.minimum(flat.max(axis=1), 0) - 0.008
    loop = [v(0, 0.0, -0.06), v(0, 0.002, 0.0), v(0, -0.006, 0.045), v(0, -0.045, 0.056), v(0, -0.08, 0.03), v(0, -0.085, -0.06)]
    d = melt(d, tube(p, loop, [0.012] * 6, 0.02), 0.012)
    return melt(d, bone(p, (0, -0.085, -0.15), (0, -0.1, -0.178), 0.014, 0.01), 0.012)


def disc(p):
    q = np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)
    d = egg(q, (0.022, -0.05, -0.105), (0.009, 0.036, 0.036))
    return np.minimum(d, box(p, (0, 0.016, -0.085), (0.009, 0.01, 0.016), 0.006))  # the brake


def shoe(p):
    d = egg(p, (0, -0.04, -0.105), (0.06, 0.044, 0.082))
    d = melt(d, egg(p, (0, -0.03, 0.022), (0.05, 0.056, 0.064)), 0.06)
    d = melt(d, bone(p, (0, 0.012, 0.012), (0, 0.03, 0.016), 0.047, 0.05), 0.03)
    d = np.maximum(d, -(p[:, 1] + 0.062))
    d = carve(d, bone(p, (0, 0.03, 0.014), (0, 0.12, 0.014), 0.039, 0.042), 0.006)
    return melt(d, box(p, (0, 0.022, -0.052), (0.026, 0.034, 0.01), 0.009, turn(rx=0.75)), 0.008)


def sole(p):
    z = p[:, 2] + 0.05
    half = 0.058 + 0.008 * np.cos((z + 0.05) * 14.0)
    flat = np.hypot(p[:, 0], np.maximum(np.abs(z) - 0.086, 0.0)) - half
    q = np.stack([flat, np.abs(p[:, 1] + 0.068) - 0.011], axis=1)
    d = np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0) - 0.006
    return melt(d, egg(p, (0, -0.056, -0.17), (0.046, 0.021, 0.025)), 0.01)


def laces(p):
    d = None
    for i in range(3):
        y, z = 0.012 - i * 0.0115, -0.066 - i * 0.024
        for way in (-1, 1):
            e = bone(p, (-0.03 * way, y, z + 0.008), (0.03 * way, y + 0.001, z - 0.008), 0.0052, 0.0052)
            d = e if d is None else np.minimum(d, e)
    for way in (-1, 1):
        d = np.minimum(d, tube(p, [v(0, 0.02, -0.06), v(way * 0.03, 0.036, -0.07), v(way * 0.042, 0.012, -0.075), v(0, 0.018, -0.06)], [0.0048] * 4))
    return d


def sock(p):
    return bone(p, (0, 0.0, 0.012), (0, 0.05, 0.004), 0.037, 0.034)


def bits():
    small = ((-0.12, -0.16, -0.11), (0.12, 0.14, 0.11))
    held = lambda p: np.minimum(phone_hand(p), box(p, (0, 0, 0), PHONE, 0.007))  # noqa: E731
    grip = lambda p: np.minimum(fist(p), reel(p))  # noqa: E731
    foot = lambda p: np.minimum(np.minimum(shoe(p), sole(p)), sock(p))  # noqa: E731

    def nails(p, n):
        return np.ones((len(p), 3))

    lo, hi = (-0.09, -0.1, -0.22), (0.09, 0.09, 0.12)
    write_glb(
        OUT / "human_bits.glb",
        {
            "PhoneHand": {"skin": sculpt(phone_hand, *small, 0.0028, 2200, held, nails)},
            "Thumb": {"skin": sculpt(thumb, *small, 0.0028, 700)},
            "Fist": {"skin": sculpt(fist, *small, 0.0028, 2200, grip)},
            "Reel": {
                "reel": sculpt(reel, (-0.06, -0.16, -0.21), (0.06, 0.04, 0.1), 0.003, 1500, grip),
                "accent": sculpt(disc, (-0.06, -0.16, -0.21), (0.06, 0.05, 0.1), 0.003, 700),
            },
            "Phone": {"phone": sculpt(lambda p: np.minimum(box(p, (0, 0, 0), PHONE, 0.007), box(p, (0.022, 0.066, -0.009), (0.017, 0.022, 0.005), 0.004)), *small, 0.0028, 500)},
            "Shoe": {
                "shoe": sculpt(shoe, lo, hi, 0.0035, 1900, foot),
                "sole": sculpt(sole, lo, hi, 0.0035, 800, foot),
                "lace": sculpt(laces, lo, hi, 0.0028, 700, foot),
                "sock": sculpt(sock, (-0.06, -0.05, -0.06), (0.06, 0.13, 0.07), 0.004, 500, foot),
            },
        },
    )


JOBS = {"body": body, "head0": lambda: head(0), "head1": lambda: head(1), "hair": hair, "bits": bits}

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for job in sys.argv[1:] or JOBS:
        JOBS[job]()
        print("baked", job)
