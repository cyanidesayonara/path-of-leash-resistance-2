"""Streets that bend (sim/layout/bend.gd). A generator writes its barri as if every
street were straight; `bend` then carries what stands along the bends to where
it is. The points of the walks stay: people walk straight past a bend, so what
is put by the walls keeps clear of their lines as the straight street sees them
(`line`, tools/street_life.py).
"""

from __future__ import annotations

import math
import re

NUMBERED = re.compile(r"_\d+$")
STANDS = ("sit", "stand", "snack", "camera", "place")  # numbered, and no walk's


def aside(bends: list[dict], z: float) -> float:
    """How far to the side it is at `z` (m), as Bend.at says."""
    return _piece(bends, z)[0]


def slant(bends: list[dict], z: float) -> float:
    """How far its walls are turned there (degrees)."""
    return math.degrees(math.atan(_piece(bends, z)[1]))


def _piece(bends: list[dict], z: float) -> tuple[float, float]:
    for a, b in zip(bends, bends[1:]):
        if a["z"] <= z < b["z"]:
            slope = (b["by"] - a["by"]) / (b["z"] - a["z"])
            return a["by"] + slope * (z - a["z"]), slope
    return 0.0, 0.0


def is_step(anchor: dict) -> bool:
    """Whether an anchor is a point of a walk."""
    return bool(NUMBERED.search(anchor["id"])) and anchor["kind"] not in STANDS


def bend(doc: dict, way: int = 1) -> dict:
    """Every prop and every anchor that is not a walk's, carried along the bends;
    `way` -1 takes them back to the straight street."""
    for d in doc["districts"]:
        bends = [{"z": b["z"], "by": b["by"] * way} for b in d.get("bends", [])]
        for p in d["props"]:
            if "yaw" in p and slant(bends, p["z"]):
                turned = p["yaw"] + slant(bends, p["z"])
                p["yaw"] = round(turned, 1 if way > 0 else None)
            _carry(p, bends)
            if "to" in p:
                p["to"][0] = round(p["to"][0] + aside(bends, p["to"][1]), 3)
        for a in d["anchors"]:
            if not is_step(a):
                _carry(a, bends)
    return doc


def _carry(thing: dict, bends: list[dict]) -> None:
    by = aside(bends, thing["z"])
    if by:
        thing["x"] = round(thing["x"] + by, 3)


def line(bends: list[dict], a: tuple[float, float], b: tuple[float, float]) -> list[tuple[float, float]]:
    """A walk's straight line from `a` to `b` (x, z) as the straight street sees it."""
    turns = sorted((p["z"] for p in bends if min(a[1], b[1]) < p["z"] < max(a[1], b[1])), reverse=a[1] > b[1])
    out = [(a[0] - aside(bends, a[1]), a[1])]
    for z in turns:
        out.append((a[0] + (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) - aside(bends, z), z))
    return [*out, (b[0] - aside(bends, b[1]), b[1])]
