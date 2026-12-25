"""Sculpts the plane trees' crowns into world/models/trees.glb.

    python tools/sculpt/trees.py

Three crowns, each for a tree 6 m tall, centered on the head of its trunk:
boughs run together, their leaves in clumps, darker below and in the hollows.
The vertices' color is a share of light; the leaves' own color is the style's.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from kit import *  # noqa: E402,F403
from slim import slimmed  # noqa: E402

CLOSE = 0.02  # m a surface may move to save triangles
MOST = 1500  # triangles a crown
CROWNS = 3
OUT = Path(__file__).resolve().parent.parent.parent / "world" / "models"


def clumps(p, turned):
    """-1 to 1: leaves gather in handfuls, not in balls."""
    q = p + turned
    a = np.sin(q[:, 0] * 4.3 + 1.6 * np.sin(q[:, 1] * 3.1)) * np.sin(q[:, 2] * 4.7 + 1.3 * np.sin(q[:, 0] * 2.7))
    b = np.sin(q[:, 1] * 7.9 + 1.4 * np.sin(q[:, 2] * 6.1)) * np.sin(q[:, 0] * 8.3 + 1.2 * np.sin(q[:, 1] * 5.3))
    return 0.62 * a + 0.38 * b


def crown(n):
    rng = np.random.default_rng(40 + n)
    boughs = [((0, 0.35, 0), (1.55, 1.05, 1.5))]
    count = 7 + n % 2
    for k in range(count):
        a = 2 * np.pi * (k + rng.uniform(-0.28, 0.28)) / count
        far = rng.uniform(1.45, 2.05)
        r = rng.uniform(0.85, 1.2)
        boughs.append(((np.sin(a) * far, rng.uniform(-0.45, 0.35), np.cos(a) * far), (r, r * 0.74, r)))
    for k in range(4):
        a = 2 * np.pi * (k + rng.uniform(-0.3, 0.3)) / 4 + 0.6
        r = rng.uniform(0.75, 1.0)
        boughs.append(((np.sin(a) * 0.95, rng.uniform(0.85, 1.25), np.cos(a) * 0.95), (r, r * 0.8, r)))
    turned = rng.uniform(0, 9, 3)

    def shape(p):
        d = None
        for at, r in boughs:
            e = egg(p, at, r)
            d = e if d is None else melt(d, e, 0.22)
        return d - 0.17 * clumps(p, turned)

    def light(p, n):
        high = smooth(-1.1, 1.7, p[:, 1]) * 0.55 + 0.45 * np.clip(n[:, 1] * 0.5 + 0.5, 0, 1)
        out = 0.5 + 0.5 * clumps(p, turned)
        share = np.clip(0.18 + 0.62 * high + 0.24 * out, 0.0, 1.0)
        return np.repeat(share[:, None], 3, axis=1)

    return {"leaves": sculpt(shape, v(-3.6, -1.7, -3.6), v(3.6, 2.6, 3.6), 0.13, MOST, paint=light)}


if __name__ == "__main__":
    write_glb(OUT / "trees.glb", slimmed({f"crown_{n}": crown(n) for n in range(CROWNS)}, CLOSE))
    print("baked the trees")
