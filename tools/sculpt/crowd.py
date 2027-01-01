"""Sculpts the passersby and their dogs (docs/specs/people.md, How they look)
into view/models/crowd.glb.

    python tools/sculpt/crowd.py

One person and one dog, each in every hairstyle and with everything they
might wear at once: a tag in the vertex color says what a part is, what it
swings with and which outfit shows it (red, green, blue: CrowdBodies' Region,
Limb and Feature), and alpha darkens the hollows. The shader does the rest.
Feet at 0, facing -z. A coarse twin of each casts the shadow.
"""

from __future__ import annotations

import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from human import EYE, EYE_R, face, lock  # noqa: E402
from kit import *  # noqa: E402,F403

OUT = Path(__file__).resolve().parent.parent.parent / "view" / "models"

TOP, BOTTOM, SKIN, HAIR, SHOES, ACCENT, SCREEN, EYES, DARK = range(9)
NONE, L_LEG, R_LEG, L_ARM, R_ARM, TAIL = range(6)
ALWAYS, SKIRT, LONG, BAG, CAP, PHONE, SHORT, BUN, CURLS, BEARD, GLASSES, HAT, PACK = range(13)
FLOPPY, PRICKED, WHIP, CURLED, BANDANA = range(1, 6)

# shared with view/crowd_bodies.gd
HIP_Y, KNEE_Y, SHOULDER_Y, ELBOW_Y = 0.66, 0.37, 1.115, 0.898
NECK = v(0.0, 1.205, -0.006)
OUTWARD = 0.17  # rad, the arms at rest
UPPER, FOREARM = 0.22, 0.2
HEAD = {"jaw": 0.13, "nose": 0.031}


def mirror(p):
    return np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)


def arm(side):
    s = v(side * 0.15, SHOULDER_Y, 0.005)
    along = v(side * np.sin(OUTWARD), -np.cos(OUTWARD), 0.0)
    return s, s + along * UPPER, s + along * (UPPER + FOREARM)


def trunk(p):
    d = egg(p, (0, 0.98, 0.004), (0.165, 0.2, 0.122))
    d = melt(d, egg(p, (0, 0.78, -0.004), (0.166, 0.15, 0.13)), 0.1)
    q = mirror(p)
    d = melt(d, bone(p * v(1, 1, 1), (0, 1.15, 0.008), (0, 1.2, 0.0), 0.075, 0.062), 0.05)
    d = melt(d, bone(q, (0.03, 1.13, 0.008), (0.13, 1.105, 0.006), 0.058, 0.062), 0.05)
    d = np.maximum(d, 0.675 - p[:, 1])
    return melt(d, ring(p, (0, 1.192, 0.0), 0.062, 0.013), 0.008)  # a collar


def sleeve(p, side):
    s, e, w = arm(side)
    return tube(p, [s, e, w], [0.066, 0.058, 0.052], 0.02)


def hand(p, side):
    _s, _e, w = arm(side)
    q = (p - w) * v(side, 1, 1)
    d = egg(q, (0.006, -0.045, -0.004), (0.026, 0.052, 0.04))
    d = melt(d, bone(q, (0.0, 0.01, 0.0), (0.004, -0.02, 0.0), 0.026, 0.028), 0.02)
    d = melt(d, bone(q, (0.0, -0.022, -0.026), (-0.004, -0.056, -0.05), 0.0165, 0.0135), 0.012)
    for z in (-0.02, 0.0, 0.02):
        d = carve(d, bone(q, (0.04, -0.07, z + 0.009), (0.04, -0.11, z + 0.009), 0.004, 0.004), 0.012)
    return d


def hips(p):
    return egg(p, (0, 0.675, 0.0), (0.158, 0.1, 0.126))


def leg(p, side):
    x = side * 0.078
    d = tube(p, [v(x, HIP_Y, 0), v(x, KNEE_Y, -0.003), v(x, 0.12, 0.004)], [0.08, 0.067, 0.064], 0.02)
    return melt(d, ring(p, (x, 0.1, 0.004), 0.052, 0.014), 0.008)


def shoe(p, side):
    q = p - v(side * 0.082, 0.0, 0.0)
    d = egg(q, (0, 0.045, -0.075), (0.054, 0.043, 0.082))
    d = melt(d, egg(q, (0, 0.058, 0.02), (0.046, 0.052, 0.06)), 0.05)
    d = np.maximum(d, 0.004 - q[:, 1])
    sole = np.maximum(np.hypot(q[:, 0] * 1.35, np.maximum(np.abs(q[:, 2] + 0.035) - 0.07, 0)) - 0.072, np.abs(q[:, 1] - 0.013) - 0.012)
    return melt(d, sole, 0.004)


def skirt(p):
    t = np.clip((0.86 - p[:, 1]) / 0.44, 0.0, 1.0)
    around = np.arctan2(p[:, 0], p[:, 2])
    r = 0.18 + 0.066 * t**1.2 + 0.009 * t * np.sin(around * 9.0)
    d = (np.hypot(p[:, 0], p[:, 2] * 1.16) - r) * 0.9
    d = np.maximum(d, np.maximum(p[:, 1] - 0.84, 0.42 - p[:, 1]))
    return carve(d, egg(p, (0, 0.4, 0), (0.21, 0.1, 0.18)), 0.01)


def bag(p):
    d = box(p, (-0.245, 0.68, 0.02), (0.042, 0.1, 0.115), 0.03)
    d = melt(d, box(p, (-0.262, 0.715, 0.02), (0.038, 0.062, 0.12), 0.025), 0.004)
    return d


def strap(around=44):
    """Over one shoulder and down to the bag: a ribbon on the shirt, all the
    way round, so it never sinks into a bend."""
    a, b = v(-0.215, 0.74, 0), v(0.12, 1.19, 0)
    along = (b - a) / np.linalg.norm(b - a)
    n = np.cross(along, v(0, 0, 1))
    t = np.linspace(0, 2 * np.pi, around + 1)
    out = along * np.cos(t)[:, None] + v(0, 0, 1) * np.sin(t)[:, None]
    rows = []
    for off in (-0.017, -0.012, 0.012, 0.017):
        lo, hi = np.zeros(len(t)), np.full(len(t), 0.5)
        c = (a + b) / 2 + n * off
        for _ in range(24):
            mid = (lo + hi) / 2
            inside = trunk(c + out * mid[:, None]) < (0.009 if abs(off) < 0.015 else -0.002)
            lo, hi = np.where(inside, mid, lo), np.where(inside, hi, mid)
        rows.append(c + out * lo[:, None])
    p = np.concatenate(rows)
    w = len(t)
    idx = [q for r in range(3) for i in range(w - 1) for q in ((r * w + i, r * w + i + 1, r * w + w + i), (r * w + i + 1, r * w + w + i + 1, r * w + w + i))]
    nor, idx = slope(trunk, p), np.array(idx)
    way = np.einsum("ij,ij->i", np.cross(p[idx[:, 1]] - p[idx[:, 0]], p[idx[:, 2]] - p[idx[:, 0]]), nor[idx[:, 0]])
    idx[way < 0] = idx[way < 0][:, [0, 2, 1]]
    return {"pos": p, "nor": nor, "col": np.ones((len(p), 3)), "idx": idx}


def phone(p):
    _s, _e, w = arm(1.0)
    return box(p, w + v(-0.012, -0.075, -0.052), (0.04, 0.075, 0.008), 0.007)


def screen(p):
    """On the side that looks up at them once the arm is bent."""
    _s, _e, w = arm(1.0)
    return box(p, w + v(-0.012, -0.075, -0.061), (0.034, 0.066, 0.003), 0.002)


# --- heads: in the head's own frame, as the player's human has them ---------


def skull(p, grow=0.0):
    d = egg(p, (0, 0.254, 0.022), (0.18 + grow, 0.17 + grow, 0.18 + grow))
    d = melt(d, egg(p, (0, 0.15, 0.08), (0.146 + grow, 0.11, 0.106 + grow)), 0.05)
    return carve(d, egg(mirror(p), (0.2, 0.16, -0.005), (0.055, 0.085, 0.065)), 0.02)


def hairline(d, p, wide=0.16, high=0.205):
    return carve(d, egg(p, (0, 0.13, -0.17), (wide, high, 0.15)), 0.015)


def locks(d, p, many, k=0.012):
    for a, b, c, fat in many:
        d = melt(d, lock(p, v(*a), v(*b), v(*c), fat), k)
    return d


def crop(p):
    d = hairline(skull(p), p)
    return locks(d, p, [
        ((0.09, 0.39, -0.04), (0.02, 0.45, -0.15), (-0.1, 0.35, -0.165), 0.045),
        ((0.09, 0.385, -0.04), (0.08, 0.42, -0.15), (-0.01, 0.35, -0.185), 0.04),
        ((0.1, 0.37, -0.03), (0.15, 0.38, -0.1), (0.12, 0.31, -0.145), 0.036),
        ((-0.03, 0.4, -0.02), (-0.13, 0.42, -0.08), (-0.17, 0.32, -0.1), 0.042),
    ])


def flowing(p):
    d = hairline(skull(p, 0.004), p, 0.15, 0.2)
    fall = egg(p, (0, 0.1, 0.1), (0.168, 0.17, 0.082))
    fall = melt(fall, egg(p, (0, -0.03, 0.115), (0.15, 0.1, 0.056)), 0.07)
    around = np.arctan2(p[:, 0], p[:, 2] + 0.05)
    fall = fall - 0.005 * np.sin(around * 15.0 + 1.5 * np.sin(p[:, 1] * 24.0))
    d = melt(d, fall, 0.05)
    side = []
    for s in (-1, 1):
        side += [
            ((s * 0.03, 0.42, -0.05), (s * 0.17, 0.43, -0.16), (s * 0.172, 0.23, -0.09), 0.042),
            ((s * 0.165, 0.29, -0.05), (s * 0.215, 0.12, -0.05), (s * 0.15, -0.03, -0.035), 0.04),
            ((s * 0.15, 0.24, 0.02), (s * 0.23, 0.08, 0.04), (s * 0.135, -0.07, 0.05), 0.046),
        ]
    return locks(d, p, side)


def bun(p):
    d = skull(p)
    comb = np.arctan2(p[:, 0], 0.42 - p[:, 1])
    d = d - 0.003 * np.sin(comb * 18.0) * smooth(0.28, 0.4, p[:, 1])
    d = hairline(d, p, 0.162, 0.215)
    c = p - v(0, 0.452, 0.09)
    knot = egg(c, (0, 0, 0), (0.086, 0.074, 0.084))
    knot = knot - 0.006 * np.sin(np.arctan2(c[:, 0], c[:, 2]) * 3.0 + c[:, 1] * 70.0)
    return melt(d, knot, 0.012)


def curly(p):
    d = hairline(skull(p), p, 0.15, 0.2)
    turnings = np.pi * (3.0 - np.sqrt(5.0))
    for i in range(46):  # evenly over the scalp
        y = 1.0 - i / 45.0 * 1.35
        r = np.sqrt(max(1.0 - y * y, 0.0))
        way = v(np.cos(i * turnings) * r, y, np.sin(i * turnings) * r)
        if way[2] < -0.45 and way[1] < 0.5:
            continue
        at_ = v(0, 0.255, 0.03) + way * v(0.182, 0.178, 0.178)
        d = melt(d, egg(p, at_, [0.05 + 0.011 * np.sin(i * 2.7)] * 3), 0.012)
    return carve(d, egg(mirror(p), (0.185, 0.155, -0.02), (0.05, 0.07, 0.05)), 0.015)


def cap(p):
    d = egg(p, (0, 0.285, 0.014), (0.203, 0.178, 0.205))
    d = np.maximum(d, 0.292 + 0.12 * p[:, 2] - p[:, 1])
    lid = p - v(0, 0.296, -0.185)
    peak = np.maximum(np.hypot(lid[:, 0] * 0.98, lid[:, 2] * 0.85) - 0.142, np.abs(lid[:, 1] + 1.6 * lid[:, 0] ** 2 - 0.1 * lid[:, 2]) - 0.009)
    d = melt(d, peak, 0.01)
    return melt(d, egg(p, (0, 0.462, 0.014), (0.018, 0.01, 0.018)), 0.004)


def beard(p):
    f = face(p, HEAD)
    # along the jaw and up to the ear, clear of the eyes
    low = p[:, 1] - (0.082 + 2.0 * np.maximum(np.abs(p[:, 0]) - 0.06, 0.0) ** 1.3 + 3.0 * np.maximum(np.abs(p[:, 0]) - 0.145, 0.0))
    d = np.maximum(f - 0.019 - 0.004 * np.sin(p[:, 0] * 90.0), low)
    d = np.maximum(d, np.maximum(p[:, 2] - 0.0, -0.012 - p[:, 1]))
    d = carve(d, egg(p, (0, 0.093, -0.16), (0.053, 0.021, 0.08)), 0.01)
    lip = tube(mirror(p), [v(0.004, 0.119, -0.166), v(0.035, 0.116, -0.158), v(0.066, 0.098, -0.136)], [0.0145, 0.0155, 0.006], 0.01)
    return melt(d, lip, 0.008)


def glasses(p):
    q = mirror(p)
    spin = turn(rx=np.pi / 2)
    c = EYE + v(0.002, -0.002, -0.044)
    d = ring(q, c, 0.053, 0.0062, spin, 1.06)
    d = np.minimum(d, bone(p, (-0.012, 0.21, -0.17), (0.012, 0.21, -0.17), 0.006, 0.006))
    return np.minimum(d, tube(q, [c + v(0.055, 0.008, 0), v(0.166, 0.214, -0.12), v(0.186, 0.212, 0.01)], [0.006] * 3))


def brow(p):
    """Lying on the forehead, half sunk in."""
    x = np.array([0.028, 0.058, 0.1])
    y = np.array([0.283, 0.292, 0.281])
    near, far = np.full(3, -0.3), np.zeros(3)
    for _ in range(24):
        z = (near + far) / 2
        out = face(np.stack([x, y, z], axis=1), HEAD) > 0.002
        near, far = np.where(out, z, near), np.where(out, far, z)
    return tube(mirror(p), [v(*q) for q in zip(x, y, near)], [0.011, 0.0115, 0.006], 0.01)


def sun_hat(p):
    """Straw, over the hair and down to the forehead; the brim up a little in front."""
    q = p - v(0, 0.322, 0.006)
    y = q[:, 1] + 0.1 * q[:, 2]
    r = np.hypot(q[:, 0], q[:, 2] * 0.97)
    brim = np.maximum(r - 0.325, np.abs(y + 0.9 * np.maximum(r - 0.22, 0.0) ** 2 * (1.0 + 3.0 * np.abs(q[:, 0]))) - 0.006)
    wall = r - (0.207 - 0.13 * np.maximum(y, 0.0))
    top = y - (0.19 - 0.035 * np.exp(-((q[:, 0] / 0.035) ** 2)) + 0.05 * q[:, 2])  # pinched
    crown = carve(wall, -top, 0.04)
    crown = np.maximum(crown, -y)
    return melt(brim, crown, 0.008)


def backpack(p):
    d = box(p, (0, 0.975, 0.185), (0.125, 0.165, 0.07), 0.05)
    d = melt(d, box(p, (0, 0.905, 0.262), (0.092, 0.07, 0.022), 0.02), 0.006)
    return melt(d, tube(p, [v(-0.03, 1.13, 0.16), v(-0.02, 1.17, 0.16), v(0.02, 1.17, 0.16), v(0.03, 1.13, 0.16)], [0.008] * 4), 0.006)


def pack_straps(p):
    """Over each shoulder, down the chest and back under the arm, on the shirt."""
    q = mirror(p)
    on = np.abs(trunk(p)) - 0.008
    down = np.maximum(np.abs(q[:, 0] - 0.088 - 0.5 * np.maximum(0.96 - q[:, 1], 0.0)) - 0.019, 0.875 - q[:, 1])
    under = np.maximum(np.abs(q[:, 1] - 0.875 + 0.1 * q[:, 2]) - 0.012, 0.118 - q[:, 0])
    return np.maximum(on, np.minimum(down, under))


# --- a dog ------------------------------------------------------------------

DOG_EYE, DOG_EYE_R = v(0.047, 0.645, -0.372), 0.031
DOG_LEG_Z = 0.17


def dog_trunk(p):
    d = egg(p, (0, 0.375, -0.12), (0.118, 0.135, 0.15))
    d = melt(d, egg(p, (0, 0.385, 0.13), (0.106, 0.108, 0.14)), 0.12)
    d = melt(d, bone(p, (0, 0.42, -0.17), (0, 0.56, -0.265), 0.092, 0.078), 0.06)
    return melt(d, egg(p, (0, 0.335, -0.235), (0.066, 0.08, 0.05)), 0.05)


def dog_head(p):
    q = mirror(p)
    d = egg(p, (0, 0.635, -0.3), (0.118, 0.108, 0.115))
    d = melt(d, egg(q, (0.056, 0.6, -0.34), (0.056, 0.05, 0.062)), 0.04)
    d = melt(d, bone(p, (0, 0.6, -0.37), (0, 0.585, -0.465), 0.056, 0.045), 0.045)
    d = carve(d, egg(q, DOG_EYE + v(0.004, 0.0, -0.022), (0.034, 0.032, 0.03)), 0.02)
    slit = np.maximum(np.abs(p[:, 1] - 0.566 - 0.9 * (p[:, 2] + 0.5) ** 2 * 6.0 + 0.3 * p[:, 0] ** 2) - 0.0022, p[:, 2] + 0.375)
    return carve(d, slit, 0.007)


def dog_nose(p):
    return egg(p, (0, 0.607, -0.505), (0.024, 0.018, 0.017))


def dog_leg(p, side, front):
    x, z = side * 0.066, -DOG_LEG_Z if front else DOG_LEG_Z
    if front:
        d = tube(p, [v(x, 0.34, z), v(x, 0.19, z + 0.006), v(x, 0.06, z)], [0.054, 0.034, 0.032], 0.03)
    else:
        d = tube(p, [v(x, 0.36, z - 0.005), v(x * 1.05, 0.25, z - 0.03)], [0.076, 0.05], 0.03)
        d = melt(d, tube(p, [v(x, 0.25, z - 0.03), v(x, 0.16, z + 0.035), v(x, 0.055, z + 0.012)], [0.042, 0.03, 0.031], 0.02), 0.03)
    paw = egg(p, (x, 0.032, z - 0.016), (0.041, 0.033, 0.052))
    return np.maximum(melt(d, paw, 0.02), 0.002 - p[:, 1])


def floppy(p):
    q = mirror(p)
    d = tube(q, [v(0.082, 0.715, -0.29), v(0.128, 0.69, -0.3), v(0.142, 0.6, -0.315)], [0.021, 0.03, 0.036], 0.03)
    return np.maximum(d, np.abs((q - v(0.128, 0.68, -0.3)) @ (v(0.93, 0.36, 0.05))) - 0.017)


def pricked(p):
    q = mirror(p) - v(0.07, 0.7, -0.28)
    q = q @ turn(rz=-0.28)
    t = np.clip(q[:, 1] / 0.13, 0.0, 1.0)
    d = (np.hypot(q[:, 0], q[:, 2] * 1.6) - 0.046 * (1.0 - t) ** 0.7) * 0.7
    d = np.maximum(d, np.maximum(q[:, 1] - 0.13, -0.03 - q[:, 1]))
    return carve(d, egg(q, (0, 0.045, -0.032), (0.024, 0.055, 0.018)), 0.006)


def whip(p):
    return tube(p, [v(0, 0.43, 0.24), v(0, 0.5, 0.32), v(0, 0.61, 0.375), v(0, 0.7, 0.375)], [0.036, 0.031, 0.026, 0.014], 0.02)


def curled(p):
    a = np.linspace(-0.6, 4.1, 9)
    pts = [v(0, 0.43, 0.22)] + [v(0.012 * i, 0.555 - 0.072 * np.cos(x), 0.235 + 0.072 * np.sin(x)) for i, x in enumerate(a)]
    return tube(p, pts, [0.036] + list(np.linspace(0.038, 0.026, 9)), 0.012)


def collar(p):
    return ring(p, (0, 0.52, -0.237), 0.089, 0.0125, turn(rx=-0.6))


def bandana(p):
    d = np.maximum(dog_trunk(p) - 0.012, p[:, 2] + 0.2)
    q = p - v(0, 0.5, -0.29)
    return np.maximum(d, np.maximum(q[:, 1] - 0.02 + 0.6 * (q[:, 2] + 0.02), np.abs(q[:, 0]) * 0.85 - (q[:, 1] + 0.14) * 0.72))


# --- everything ---------------------------------------------------------------


def up(f):
    return lambda p: f(p - NECK)


def both(f, *more):
    return lambda p: np.minimum(f(p, -1.0, *more), f(p, 1.0, *more))


def person_all(p):
    d = np.minimum(np.minimum(trunk(p), hips(p)), up(lambda q: face(q, HEAD))(p))
    for s in (-1.0, 1.0):
        d = np.minimum(d, np.minimum(np.minimum(sleeve(p, s), leg(p, s)), np.minimum(shoe(p, s), hand(p, s))))
    return d


def dog_all(p):
    d = np.minimum(dog_trunk(p), dog_head(p))
    for s in (-1.0, 1.0):
        for front in (True, False):
            d = np.minimum(d, dog_leg(p, s, front))
    return d


HEAD_BOX = ((-0.26, 1.08, -0.36), (0.26, 1.77, 0.27))


def limbs(f, lo, hi, step, most, region, left, *more):
    out = []
    for side, tag in ((-1.0, left), (1.0, left + 1)):
        a, b = sorted((side * lo[0], side * hi[0]))
        out.append(((lambda p, s=side: f(p, s, *more)), (a, *lo[1:]), (b, *hi[1:]), step, most, region, tag, ALWAYS))
    return out


# shape, corner, corner, step, triangles, region, limb, feature
PERSON = [
    (trunk, (-0.24, 0.64, -0.18), (0.24, 1.25, 0.18), 0.009, 760, TOP, NONE, ALWAYS),
    (hips, (-0.2, 0.56, -0.16), (0.2, 0.8, 0.16), 0.01, 200, BOTTOM, NONE, ALWAYS),
    *limbs(sleeve, (0.06, 0.62, -0.1), (0.33, 1.2, 0.1), 0.008, 300, TOP, L_ARM),
    *limbs(hand, (0.13, 0.54, -0.1), (0.31, 0.74, 0.08), 0.005, 210, SKIN, L_ARM),
    *limbs(leg, (-0.02, 0.06, -0.12), (0.18, 0.76, 0.12), 0.008, 300, BOTTOM, L_LEG),
    *limbs(shoe, (0.0, -0.01, -0.19), (0.17, 0.13, 0.11), 0.006, 230, SHOES, L_LEG),
    (up(lambda p: face(p, HEAD)), *HEAD_BOX, 0.007, 1200, SKIN, NONE, ALWAYS),
    (up(brow), (-0.13, 1.45, -0.22), (0.13, 1.54, -0.1), 0.004, 110, HAIR, NONE, ALWAYS),
    (skirt, (-0.28, 0.4, -0.24), (0.28, 0.86, 0.24), 0.008, 420, BOTTOM, NONE, SKIRT),
    (up(flowing), *HEAD_BOX, 0.007, 760, HAIR, NONE, LONG),
    (bag, (-0.33, 0.55, -0.18), (0.24, 1.24, 0.18), 0.006, 260, ACCENT, NONE, BAG),
    (up(sun_hat), (-0.36, 1.45, -0.36), (0.36, 1.76, 0.37), 0.006, 460, ACCENT, NONE, HAT),
    (backpack, (-0.17, 0.78, 0.07), (0.17, 1.22, 0.31), 0.007, 300, ACCENT, NONE, PACK),
    (pack_straps, (-0.24, 0.82, -0.18), (0.24, 1.25, 0.18), 0.0045, 380, DARK, NONE, PACK),
    (up(cap), *HEAD_BOX, 0.006, 460, ACCENT, NONE, CAP),
    (phone, (0.14, 0.53, -0.1), (0.3, 0.74, 0.0), 0.004, 44, DARK, R_ARM, PHONE),
    (screen, (0.14, 0.53, -0.1), (0.3, 0.74, 0.0), 0.002, 12, SCREEN, R_ARM, PHONE),
    (up(crop), *HEAD_BOX, 0.007, 600, HAIR, NONE, SHORT),
    (up(bun), *HEAD_BOX, 0.007, 640, HAIR, NONE, BUN),
    (up(curly), *HEAD_BOX, 0.007, 860, HAIR, NONE, CURLS),
    (up(beard), (-0.2, 1.16, -0.24), (0.2, 1.42, 0.05), 0.005, 420, HAIR, NONE, BEARD),
    (up(glasses), (-0.24, 1.32, -0.24), (0.24, 1.5, 0.06), 0.0035, 420, DARK, NONE, GLASSES),
]

DOG_BOX = ((-0.2, 0.48, -0.56), (0.2, 0.88, -0.12))
DOG = [
    (dog_trunk, (-0.18, 0.18, -0.38), (0.18, 0.68, 0.32), 0.008, 620, TOP, NONE, ALWAYS),
    (dog_head, *DOG_BOX, 0.0055, 900, TOP, NONE, ALWAYS),
    (dog_nose, (-0.04, 0.57, -0.54), (0.04, 0.64, -0.47), 0.004, 70, DARK, NONE, ALWAYS),
    *limbs(dog_leg, (-0.02, -0.01, -0.28), (0.16, 0.42, -0.08), 0.006, 210, TOP, L_LEG, True),
    *limbs(dog_leg, (-0.03, -0.01, 0.05), (0.17, 0.46, 0.27), 0.006, 240, TOP, L_ARM, False),
    (collar, (-0.13, 0.42, -0.36), (0.13, 0.62, -0.1), 0.005, 200, ACCENT, NONE, ALWAYS),
    (floppy, *DOG_BOX, 0.005, 260, HAIR, NONE, FLOPPY),
    (pricked, *DOG_BOX, 0.005, 240, HAIR, NONE, PRICKED),
    (whip, (-0.06, 0.36, 0.17), (0.06, 0.74, 0.43), 0.006, 160, TOP, TAIL, WHIP),
    (curled, (-0.07, 0.36, 0.12), (0.17, 0.7, 0.36), 0.006, 300, TOP, TAIL, CURLED),
    (bandana, (-0.18, 0.3, -0.42), (0.18, 0.62, -0.18), 0.005, 240, ACCENT, NONE, BANDANA),
]


def tagged(m, region, limb, feature, shade=None):
    n = len(m["pos"])
    col = np.zeros((n, 4))
    col[:, :3] = np.array([region, limb, feature]) / 255.0
    col[:, 3] = m["col"][:, 1] if shade is None else shade
    return {"pos": m["pos"], "nor": m["nor"], "col": col, "idx": m["idx"]}


def ball(c, r, sides=10, rings=7):
    a, b = np.meshgrid(np.linspace(0, 2 * np.pi, sides + 1), np.linspace(0, np.pi, rings + 1))
    n = np.stack([np.sin(b) * np.cos(a), np.cos(b), np.sin(b) * np.sin(a)], axis=-1).reshape(-1, 3)
    idx = []
    for j in range(rings):
        for i in range(sides):
            k = j * (sides + 1) + i
            if j > 0:
                idx.append((k, k + 1, k + sides + 1))
            if j < rings - 1:
                idx.append((k + 1, k + sides + 2, k + sides + 1))
    p = c + n * r
    t = np.array(idx)
    way = np.einsum("ij,ij->i", np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]]), n[t[:, 0]])
    t[way < 0] = t[way < 0][:, [0, 2, 1]]
    return {"pos": p, "nor": n, "col": np.ones((len(p), 3)), "idx": t}


def make(job):
    kind, i, coarse = job
    f, lo, hi, step, most, region, limb, feature = {"Person": PERSON, "Dog": DOG}[kind][i]
    lo = v(*lo) - v(0.0017, 0.0013, 0.0011)  # no flat face on the grid: thinning chokes on it
    whole = person_all if kind == "Person" else dog_all
    if coarse:
        most = max(24, int(most * 0.2))
    m = sculpt(f, lo, hi, step, most, None if coarse else (lambda p: np.minimum(whole(p), f(p))))
    return tagged(m, region, limb, feature)


def joined(parts):
    out, base = {"pos": [], "nor": [], "col": [], "idx": []}, 0
    for m in parts:
        for k in ("pos", "nor", "col"):
            out[k].append(m[k])
        out["idx"].append(m["idx"] + base)
        base += len(m["pos"])
    return {k: np.concatenate(x) for k, x in out.items()}


def bake():
    jobs = []
    for kind, parts in (("Person", PERSON), ("Dog", DOG)):
        for coarse in (False, True):
            # a shadow needs no brows, glasses, noses or phones
            jobs += [(kind, i, coarse) for i, q in enumerate(parts) if not (coarse and (q[5] in (DARK, SCREEN) or q[0] is dog_nose or q[4] < 150))]
    with Pool(3) as pool:
        made = pool.map(make, jobs, chunksize=1)
    meshes = {}
    for kind in ("Person", "Dog"):
        for coarse in (False, True):
            parts = [m for j, m in zip(jobs, made) if j[0] == kind and j[2] == coarse]
            if not coarse:
                c, r = (EYE + NECK, EYE_R) if kind == "Person" else (DOG_EYE, DOG_EYE_R)
                if kind == "Person":
                    parts.append(tagged(strap(), ACCENT, NONE, BAG))
                parts += [tagged(ball(c * v(s, 1, 1), r), EYES, NONE, ALWAYS) for s in (-1, 1)]
            meshes[kind + ("Shade" if coarse else "")] = {"crowd": joined(parts)}
            print(kind, "shade" if coarse else "", sum(len(m["idx"]) for m in parts), [len(m["idx"]) for m in parts])
    write_glb(OUT / "crowd.glb", meshes)


if __name__ == "__main__":
    bake()
    print("baked crowd")
