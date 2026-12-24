"""Sculpts the traffic (docs/specs/hazards.md, How it looks) into
view/models/traffic.glb: a delivery scooter, a bicycle and a van.

    python tools/sculpt/traffic.py

Wheels and cranks are apart, in their own frames, so they turn. "paint" takes
the vehicle's color; "trim" and "glass" carry their own. Whoever rides is one
of the crowd (view/shaders/crowd_body.gdshader). Feet of it at 0, facing -z.
"""

from __future__ import annotations

import sys
from multiprocessing import Pool
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *  # noqa: E402,F403
from slim import slimmed  # noqa: E402

CLOSE = 0.001  # m a surface may move to save triangles
OUT = Path(__file__).resolve().parent.parent.parent / "view" / "models"

INK, STEEL, SEAT = "#26262b", "#a9adb3", "#3a2f2b"
CREAM, LAMP, TAIL, TAN = "#f3ead8", "#fff0c0", "#c8322b", "#a8683c"
AXLE = turn(rz=np.pi / 2)

# shared with view/hazard_view.gd
SCOOTER_WHEEL, SCOOTER_Z = 0.2, 0.6
BIKE_WHEEL, BIKE_Z = 0.32, 0.53
CRANK, CRANK_AT = 0.095, v(0, 0.3, 0.02)
VAN_WHEEL, VAN_Z = 0.36, 1.22


def rgb(h):
    return np.array([int(h[i : i + 2], 16) / 255.0 for i in (1, 3, 5)])


def mirror(p):
    return np.abs(p * v(1, 0, 0)) + p * v(0, 1, 1)


def any_of(*many):
    d = many[0]
    for e in many[1:]:
        d = np.minimum(d, e)
    return d


def disc(p, c, r, half, k=0.01):
    """A wheel's worth of cylinder, its axle along x."""
    q = p - np.asarray(c)
    d = np.stack([np.hypot(q[:, 1], q[:, 2]) - r + k, np.abs(q[:, 0]) - half + k], axis=1)
    return np.linalg.norm(np.maximum(d, 0), axis=1) + np.minimum(d.max(axis=1), 0) - k


# --- a scooter, for getting dinner there --------------------------------------


def scooter_paint(p):
    q = mirror(p)
    d = egg(p, (0, 0.5, 0.42), (0.205, 0.2, 0.37))
    d = melt(d, box(p, (0, 0.6, 0.36), (0.13, 0.09, 0.28), 0.07), 0.08)
    d = carve(d, disc(p, (0, SCOOTER_WHEEL, SCOOTER_Z), 0.25, 0.085), 0.02)
    d = melt(d, box(p, (0, 0.3, -0.06), (0.17, 0.028, 0.34), 0.025), 0.06)
    lean = turn(rx=-0.24)
    shield = box(p, (0, 0.62, -0.45), (0.205, 0.3, 0.028), 0.026, lean)
    shield = np.maximum(shield, np.hypot(q[:, 0], (p[:, 1] - 0.55) * 0.55) - 0.21)
    d = melt(d, shield, 0.05)
    d = melt(d, bone(p, (0, 0.45, -0.5), (0, 0.95, -0.4), 0.055, 0.05), 0.05)
    guard = np.maximum(egg(p, (0, 0.25, -SCOOTER_Z), (0.085, 0.215, 0.25)), 0.24 - p[:, 1])
    guard = carve(guard, disc(p, (0, SCOOTER_WHEEL, -SCOOTER_Z), 0.215, 0.062), 0.005)
    d = melt(d, guard, 0.03)
    return melt(d, egg(p, (0, 0.985, -0.42), (0.105, 0.075, 0.1)), 0.04)


def scooter_dark(p):
    q = mirror(p)
    d = box(p, (0, 0.73, 0.28), (0.125, 0.042, 0.29), 0.04)
    d = np.minimum(d, bone(q, (0.2, 1.01, -0.36), (0.33, 1.0, -0.33), 0.021, 0.023))
    d = np.minimum(d, tube(q, [v(0.17, 1.02, -0.38), v(0.21, 1.14, -0.4), v(0.235, 1.18, -0.4)], [0.008] * 3))
    d = np.minimum(d, egg(q, (0.25, 1.2, -0.4), (0.055, 0.036, 0.014)))
    d = np.minimum(d, bone(p, (0.15, 0.24, 0.4), (0.17, 0.27, 0.78), 0.03, 0.042))
    return np.minimum(d, box(p, (0, 0.74, 0.66), (0.14, 0.014, 0.16), 0.012))


def scooter_bar(p):
    return bone(mirror(p), (0, 1.0, -0.4), (0.21, 1.01, -0.36), 0.017, 0.017)


def scooter_box(p):
    d = box(p, (0, 0.98, 0.68), (0.225, 0.225, 0.215), 0.035)
    return d


def scooter_lid(p):
    return np.maximum(box(p, (0, 0.98, 0.68), (0.231, 0.231, 0.221), 0.035), np.abs(p[:, 1] - 1.13) - 0.012)


def scooter_plate(p):
    return box(p, (0, 0.43, 0.8), (0.085, 0.055, 0.006), 0.005, turn(rx=0.2))


def tyre(r, fat, half):
    return lambda p: ring(p, (0, 0, 0), r - fat, fat, AXLE) if half is None else disc(p, (0, 0, 0), r, half, 0.035)


def hub(r, half):
    def f(p):
        d = disc(p, (0, 0, 0), r, half, 0.012)
        a = np.arctan2(p[:, 1], p[:, 2])
        holes = np.hypot(np.hypot(p[:, 1], p[:, 2]) - r * 0.62, r * 0.62 * (np.abs(((a / (2 * np.pi) * 5) % 1.0) - 0.5) / 5 * 2 * np.pi)) - r * 0.17
        return np.maximum(d, np.minimum(-holes, np.abs(p[:, 0]) - half * 0.6))

    return f


# --- a bicycle ------------------------------------------------------------------

HEAD_TUBE = (v(0, 0.8, -0.36), v(0, 0.6, -0.41))
SADDLE = v(0, 0.79, 0.21)


def bike_paint(p):
    q = mirror(p)
    d = tube(p, [HEAD_TUBE[1], CRANK_AT, v(0, 0.7, 0.19)], [0.024, 0.026, 0.022])
    d = np.minimum(d, bone(p, HEAD_TUBE[0] + v(0, -0.05, 0.01), v(0, 0.52, 0.12), 0.022, 0.02))
    d = melt(d, bone(p, *HEAD_TUBE, 0.027, 0.027), 0.02)
    d = np.minimum(d, tube(q, [v(0.02, 0.32, 0.05), v(0.05, BIKE_WHEEL, BIKE_Z)], [0.014, 0.012]))
    d = np.minimum(d, tube(q, [v(0.015, 0.62, 0.17), v(0.05, BIKE_WHEEL, BIKE_Z)], [0.011, 0.011]))
    d = np.minimum(d, tube(q, [v(0.0, 0.61, -0.41), v(0.046, 0.55, -0.43), v(0.046, BIKE_WHEEL, -BIKE_Z)], [0.022, 0.017, 0.013]))
    # mudguards
    for z, a in ((BIKE_Z, 0.6), (-BIKE_Z, 0.2)):
        c = p - v(0, BIKE_WHEEL, z)
        g = np.maximum(np.abs(np.hypot(c[:, 1], c[:, 2]) - 0.352) - 0.006, np.abs(p[:, 0]) - 0.03)
        d = np.minimum(d, np.maximum(g, 0.08 - c[:, 1] - a * c[:, 2]))
    return d


def bike_dark(p):
    d = egg(p, SADDLE + v(0, 0.0, 0.03), (0.085, 0.032, 0.1))
    d = melt(d, bone(p, SADDLE, SADDLE + v(0, 0.002, -0.12), 0.036, 0.022), 0.04)
    q = mirror(p)
    d = np.minimum(d, bone(q, (0.225, 0.98, -0.27), (0.26, 0.975, -0.17), 0.018, 0.018))
    return np.minimum(d, ring(p, CRANK_AT + v(0.035, 0, 0), 0.07, 0.008, AXLE))


def bike_steel(p):
    q = mirror(p)
    d = bone(p, v(0, 0.7, 0.19), SADDLE, 0.014, 0.014)
    d = np.minimum(d, bone(p, HEAD_TUBE[0], v(0, 0.95, -0.34), 0.016, 0.016))
    d = np.minimum(d, tube(q, [v(0, 0.95, -0.34), v(0.15, 0.985, -0.36), v(0.225, 0.98, -0.27)], [0.013] * 3))
    d = np.minimum(d, tube(q, [v(0.05, 0.66, 0.36), v(0.05, 0.66, 0.68), v(0, 0.66, 0.7)], [0.009] * 3))
    return np.minimum(d, bone(q, (0.05, 0.66, 0.6), (0.05, BIKE_WHEEL, BIKE_Z), 0.007, 0.007))


def bike_basket(p):
    d = box(p, (0, 0.83, -0.53), (0.16, 0.1, 0.12), 0.03)
    d = np.maximum(d, -box(p, (0, 0.87, -0.53), (0.145, 0.12, 0.105), 0.02))
    weave = np.sin(p[:, 1] * 190.0) * np.sin((p[:, 0] + p[:, 2]) * 150.0)
    return d - 0.003 * weave


def shopping(p):
    d = egg(p, (-0.06, 0.9, -0.54), (0.055, 0.07, 0.06))
    return np.minimum(d, egg(p, (0.05, 0.88, -0.5), (0.05, 0.05, 0.05)))


def bread(p):
    return bone(p, (0.07, 0.84, -0.58), (0.12, 1.08, -0.6), 0.026, 0.02)


def spokes(p):
    d = disc(p, (0, 0, 0), 0.03, 0.035)
    a = np.arctan2(p[:, 1], p[:, 2])
    r = np.hypot(p[:, 1], p[:, 2])
    off = r * np.abs(((a / (2 * np.pi) * 9) % 1.0) - 0.5) / 9 * 2 * np.pi
    d = np.minimum(d, np.maximum(np.hypot(r / 9 * np.pi - off, p[:, 0]) - 0.0045, r - 0.29))
    return np.minimum(d, ring(p, (0, 0, 0), 0.286, 0.011, AXLE))


def crank(p):
    d = None
    for s in (-1, 1):
        e = bone(p, (s * 0.045, 0, 0), (s * 0.055, s * CRANK, 0), 0.012, 0.011)
        e = np.minimum(e, box(p, (s * 0.1, s * CRANK, 0), (0.045, 0.011, 0.032), 0.008))
        d = e if d is None else np.minimum(d, e)
    return np.minimum(d, bone(p, (-0.05, 0, 0), (0.05, 0, 0), 0.018, 0.018))


# --- a van that parks where it likes ---------------------------------------------


def van_shape(p):
    d = box(p, (0, 1.13, 0.14), (0.94, 0.87, 1.84), 0.2)
    n = v(0, 0.56, -0.83) / np.hypot(0.56, 0.83)
    d = -melt(-d, -((p - v(0, 1.32, -1.62)) @ n), 0.1)
    return melt(d, box(p, (0, 0.72, -1.62), (0.92, 0.42, 0.36), 0.16), 0.12)


def wells(p):
    q = mirror(p)
    return np.minimum(disc(q, (0.9, VAN_WHEEL, VAN_Z), 0.45, 0.3, 0.03), disc(q, (0.9, VAN_WHEEL, -VAN_Z), 0.45, 0.3, 0.03))


def van_low(p):
    return np.maximum(carve(van_shape(p), wells(p), 0.03), p[:, 1] - 1.02)


def van_high(p):
    return np.maximum(carve(van_shape(p), wells(p), 0.03), 1.02 - p[:, 1])


def windows(p):
    skin = np.abs(van_shape(p) - 0.002) - 0.008
    q = mirror(p)
    # the side of the cab, cut along the screen, and the windscreen itself
    side = box(p, (0, 1.4, -1.03), (2.0, 0.25, 0.36), 0.08)
    side = np.maximum(side, (p[:, 1] - 1.3) * 0.56 - (p[:, 2] + 1.42) * 0.83)
    side = np.maximum(side, 0.8 - q[:, 0])
    screen = np.maximum(np.maximum(np.abs(p[:, 0]) - 0.76, np.abs(p[:, 1] - 1.47) - 0.27), p[:, 2] + 1.05)
    back = np.maximum(box(q, (0.42, 1.5, 2.0), (0.3, 0.2, 0.2), 0.05), 1.7 - p[:, 2])
    return np.maximum(skin, any_of(side, screen, back))


def van_dark(p):
    q = mirror(p)
    d = box(p, (0, 0.36, -1.98), (0.86, 0.1, 0.07), 0.05)
    d = np.minimum(d, box(p, (0, 0.36, 1.98), (0.86, 0.09, 0.06), 0.045))
    d = np.minimum(d, box(p, (0, 0.78, -1.985), (0.42, 0.085, 0.02), 0.015))
    d = np.minimum(d, box(p, (0, 0.36, 0.1), (0.78, 0.1, 1.8), 0.04))
    # mirrors, handles, the gaps round the doors
    d = np.minimum(d, box(q, (1.04, 1.3, -1.36), (0.07, 0.13, 0.05), 0.04))
    d = np.minimum(d, bone(q, (0.9, 1.22, -1.3), (1.02, 1.26, -1.35), 0.022, 0.022))
    d = np.minimum(d, box(q, (0.945, 1.02, -0.78), (0.016, 0.018, 0.08), 0.012))
    for z in (-0.62, 0.62):
        d = np.minimum(d, box(q, (0.939, 1.08, z), (0.004, 0.62, 0.009), 0.003))
    d = np.minimum(d, box(q, (0.939, 1.72, 0.62), (0.004, 0.012, 1.2), 0.003))
    return np.minimum(d, box(p, (0, 1.1, 1.979), (0.009, 0.68, 0.004), 0.003))


def van_lamps(p):
    return egg(mirror(p), (0.7, 0.8, -1.94), (0.13, 0.12, 0.07))


def van_tails(p):
    return box(mirror(p), (0.82, 0.86, 1.95), (0.05, 0.14, 0.05), 0.04)


def plates(p):
    return np.minimum(box(p, (0, 0.52, -2.035), (0.24, 0.05, 0.006), 0.005), box(p, (0, 0.6, 1.985), (0.24, 0.05, 0.008), 0.005))


def steel_cap(p):
    return any_of(disc(p, (0, 0, 0), 0.23, 0.128, 0.03), egg(mirror(p), (0.128, 0, 0), (0.03, 0.07, 0.07)))


SCOOTER = ((-0.4, 0.0, -0.9), (0.4, 1.3, 1.0))
BIKE = ((-0.32, -0.02, -0.92), (0.32, 1.15, 0.92))
VAN = ((-1.18, 0.1, -2.15), (1.18, 2.1, 2.15))
SMALL = ((-0.14, -0.42, -0.42), (0.14, 0.42, 0.42))
WHITE = "#ffffff"

# mesh, material, shape, box, step, triangles, color
PARTS = [
    ("Scooter", "paint", scooter_paint, *SCOOTER, 0.012, 2600, WHITE),
    ("Scooter", "trim", scooter_dark, *SCOOTER, 0.009, 1500, INK),
    ("Scooter", "trim", scooter_bar, *SCOOTER, 0.01, 200, STEEL),
    ("Scooter", "trim", scooter_box, *SCOOTER, 0.014, 420, "#2f9c8f"),
    ("Scooter", "trim", scooter_lid, *SCOOTER, 0.008, 420, CREAM),
    ("Scooter", "trim", scooter_plate, *SCOOTER, 0.006, 60, CREAM),
    ("Scooter", "lamp", lambda p: egg(p, (0, 0.98, -0.505), (0.066, 0.056, 0.034)), *SCOOTER, 0.008, 180, LAMP),
    ("Scooter", "trim", lambda p: egg(p, (0, 0.56, 0.785), (0.07, 0.032, 0.03)), *SCOOTER, 0.008, 120, TAIL),
    ("ScooterWheel", "trim", tyre(SCOOTER_WHEEL, 0, 0.05), *SMALL, 0.01, 420, INK),
    ("ScooterWheel", "trim", hub(0.115, 0.056), *SMALL, 0.006, 500, STEEL),
    ("Bike", "paint", bike_paint, *BIKE, 0.0065, 3400, WHITE),
    ("Bike", "trim", bike_dark, *BIKE, 0.007, 900, SEAT),
    ("Bike", "trim", bike_steel, *BIKE, 0.0065, 1200, STEEL),
    ("Bike", "trim", bike_basket, *BIKE, 0.0075, 1500, TAN),
    ("Bike", "trim", shopping, *BIKE, 0.01, 260, "#8fae4a"),
    ("Bike", "trim", bread, *BIKE, 0.008, 160, "#dca256"),
    ("BikeWheel", "trim", tyre(BIKE_WHEEL, 0.02, None), *SMALL, 0.008, 700, INK),
    ("BikeWheel", "trim", spokes, *SMALL, 0.005, 1500, STEEL),
    ("Crank", "trim", crank, (-0.2, -0.15, -0.08), (0.2, 0.15, 0.08), 0.006, 420, STEEL),
    ("Van", "paint", van_low, *VAN, 0.026, 2200, WHITE),
    ("Van", "trim", van_high, *VAN, 0.026, 1800, CREAM),
    ("Van", "glass", windows, *VAN, 0.013, 1400, "#2b3a46"),
    ("Van", "trim", van_dark, *VAN, 0.015, 1900, INK),
    ("Van", "lamp", van_lamps, *VAN, 0.016, 260, LAMP),
    ("Van", "trim", van_tails, *VAN, 0.014, 200, TAIL),
    ("Van", "trim", plates, *VAN, 0.0045, 80, CREAM),
    ("VanWheel", "trim", tyre(VAN_WHEEL, 0, 0.12), *SMALL, 0.014, 460, INK),
    ("VanWheel", "trim", steel_cap, (-0.18, -0.3, -0.3), (0.18, 0.3, 0.3), 0.01, 340, STEEL),
]


def make(i):
    name, _mat, f, lo, hi, step, most, color = PARTS[i]
    mates = [q[2] for q in PARTS if q[0] == name]

    def near(p):
        return any_of(*[g(p) for g in mates])

    # only where it is: thin parts want a fine grid and a small box
    lo, hi = v(*lo), v(*hi)
    coarse = np.stack(np.meshgrid(*[np.arange(a, b, 0.02) for a, b in zip(lo, hi)], indexing="ij"), axis=-1).reshape(-1, 3)
    hit = coarse[f(coarse) < 0.03]
    lo, hi = np.maximum(hit.min(axis=0) - 0.035, lo - 0.01), np.minimum(hit.max(axis=0) + 0.035, hi + 0.01)
    lo = lo - v(0.0017, 0.0013, 0.0011)
    tint = rgb(color)
    return sculpt(f, lo, hi, step, most, near, lambda p, _n: np.tile(tint, (len(p), 1)))


def bake():
    with Pool(3) as pool:
        made = pool.map(make, range(len(PARTS)), chunksize=1)
    meshes = {}
    for q, m in zip(PARTS, made):
        meshes.setdefault(q[0], {}).setdefault(q[1], []).append(m)
        print(q[0], q[1], len(m["idx"]), "of", q[6])
    for parts in meshes.values():
        for mat, many in parts.items():
            base, idx = 0, []
            for m in many:
                idx.append(m["idx"] + base)
                base += len(m["pos"])
            parts[mat] = {k: np.concatenate([m[k] for m in many]) for k in ("pos", "nor", "col")} | {"idx": np.concatenate(idx)}
    write_glb(OUT / "traffic.glb", slimmed(meshes, CLOSE))


if __name__ == "__main__":
    bake()
    print("baked traffic")
