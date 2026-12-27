"""Streets that bend (sim/layout/bend.gd). A generator writes its barri as if every
street were straight, and says of a street how it bends: `"bend": ["arc", 2.5]`, one
of the WAYS and how many meters off at the most. `shape` finds where its houses can
turn and writes the line out ([[along, off], ...]); `carry` then moves what stands in
the streets to where it is. The points of the walks stay: people walk straight past a
bend, so what is put by the walls keeps clear of their lines as the straight street
sees them (`line`, tools/street_life.py).
"""

from __future__ import annotations

import json
import math
import re
from pathlib import Path

STYLES = Path(__file__).resolve().parent.parent / "data" / "styles"
NUMBERED = re.compile(r"_\d+$")
STANDS = ("sit", "stand", "snack", "camera", "place")  # numbered, and no walk's
DEEP, RING = 10.0, 26.0  # m, a house in a wide block and how wide one is (Houses)
TOUCH = 0.05  # m
STEEP = 0.24  # m aside for each m along
WAYS = {  # how a street bends: share of the way along, share of how far
    "arc": [(0.15, 0.45), (0.32, 0.86), (0.5, 1), (0.68, 0.84), (0.85, 0.42)],
    "s": [(0.14, 0.6), (0.27, 1), (0.42, 0.45), (0.58, -0.5), (0.74, -0.9), (0.88, -0.4)],
    "kink": [(0.3, 0.12), (0.55, 1), (0.78, 0.55)],
    "drift": [(0.3, 0.35), (0.62, 1), (0.8, 0.8)],
    "lane": [(0.08, 0.7), (0.17, 1), (0.3, 0.2), (0.42, -0.75), (0.55, -0.2), (0.68, 0.9), (0.8, 0.5), (0.92, -0.4)],
    "nearly": [(0.2, 0.7), (0.4, -0.2), (0.6, 0.5), (0.8, 1)],
}


def _along_z(s: dict) -> bool:
    return s["z1"] - s["z0"] >= s["x1"] - s["x0"]


def _axes(street: dict) -> tuple[str, str, str, str]:
    """Its ends, and its sides."""
    return ("z0", "z1", "x0", "x1") if _along_z(street) else ("x0", "x1", "z0", "z1")


def beside(parcels: list[dict], street: dict) -> tuple[list[dict], list[dict]]:
    """The blocks along its low side and along its high one."""
    lo, hi, near, far = _axes(street)
    by = [p for p in parcels if p[lo] < street[hi] and p[hi] > street[lo]]
    return [p for p in by if abs(p[far] - street[near]) < TOUCH], [p for p in by if abs(p[near] - street[far]) < TOUCH]


def _landmarks(style: str) -> dict:
    return json.loads((STYLES / f"{style}.json").read_text(encoding="utf-8")).get("houses", {}).get("landmarks", {})


def shape(doc: dict) -> dict:
    """Every street's `bend` written out. A house is straight from its one party wall to
    the next and a wall across the end of a row is straight too, so a street turns on
    the bays of its houses, at the corner of a block, or not within a row's depth of
    one. A landmark is one house, and stands straight."""
    style = doc["manifest"]["style"]
    look = json.loads((STYLES / f"{style}.json").read_text(encoding="utf-8"))
    bay, narrow = look["bay_width"], look["houses"]["narrowest"]
    for d in doc["districts"]:
        for p in d["parcels"]:
            if p["id"] in _landmarks(style):
                p["straight"] = True
        bending = [p for p in d["parcels"] if not p.get("straight")]
        turned: dict[tuple[str, bool], set[float]] = {}  # where a block turns already
        for street in d["surfaces"]:
            if "bend" not in street:
                continue
            way, by = street["bend"]
            lo, hi, *_ = _axes(street)
            z = _along_z(street)
            blocks = [b for side in beside(bending, street) for b in side]
            free = _turns(street, blocks, bay, narrow)
            line: list[list[float]] = []
            for share, off in [(0, 0), *WAYS[way], (1, 0)]:
                at = street[lo] + (street[hi] - street[lo]) * share
                near = {t for b in blocks for t in turned.get((b["id"], z), ()) if b[lo] < t < b[hi]}
                fits = [
                    t
                    for t in free
                    if (not line or t >= line[-1][0] + narrow)
                    and all(t == o or abs(t - o) >= narrow for o in near)
                ]
                if not fits:
                    break
                t = min(fits, key=lambda t: (abs(t - at), t))
                line.append([t, round(by * off, 2) + 0.0])
            line[-1][1] = 0
            for way_on in (line, line[::-1]):  # no sharper than old walls turn
                for a, b in zip(way_on, way_on[1:]):
                    most = STEEP * abs(b[0] - a[0])
                    b[1] = round(min(max(b[1], a[1] - most), a[1] + most), 2) + 0.0
            street["bend"] = line
            for b in blocks:
                turned.setdefault((b["id"], z), set()).update(t for t, _ in line)
    return doc


def _turns(street: dict, blocks: list[dict], bay: float, narrow: float) -> list[float]:
    """Where along a street its houses let it turn."""
    lo, hi, near, far = _axes(street)
    out = {street[lo], street[hi]} | {b[k] for b in blocks for k in (lo, hi)}
    out |= {round(k * bay, 2) for k in range(math.ceil(street[lo] / bay), math.floor(street[hi] / bay) + 1)}
    good = []
    for t in sorted(out):
        if not street[lo] <= t <= street[hi]:
            continue
        for b in blocks:
            if t in (b[lo], b[hi]) or not b[lo] < t < b[hi]:
                continue
            if abs(t / bay - round(t / bay)) > 1e-3:
                break  # through a window
            long, wide = b[hi] - b[lo], b[far] - b[near]
            margin = narrow
            if min(long, wide) >= RING:
                margin = DEEP + bay / 2 + narrow
            elif wide > long or (wide == long and near == "z0"):
                break  # the end of a row, straight from corner to corner
            if t < b[lo] + margin or t > b[hi] - margin:
                break
        else:
            good.append(t)
    return good


def _off(points: list[list[float]], at: float) -> tuple[float, float]:
    for a, b in zip(points, points[1:]):
        if a[0] <= at < b[0]:
            slope = (b[1] - a[1]) / (b[0] - a[0])
            return a[1] + slope * (at - a[0]), slope
    return 0.0, 0.0


def streets(doc: dict) -> list[dict]:
    """The streets that bend, and from where to where a block bends with each side."""
    out = []
    for d in doc["districts"]:
        bending = [p for p in d["parcels"] if not p.get("straight")]
        for s in d["surfaces"]:
            if "bend" in s:
                lo, hi, *_ = _axes(s)
                out.append({**s, "sides": [[(b[lo], b[hi]) for b in side] for side in beside(bending, s)]})
    return out


def aside(bent: list[dict], x: float, z: float) -> tuple[float, float, float]:
    """How far off it is at `x`, `z` (m to +x, m to +z), and how far a wall is turned
    there (degrees)."""
    dx = dz = turned = 0.0
    for s in bent:
        if not (s["x0"] - TOUCH <= x <= s["x1"] + TOUCH and s["z0"] - TOUCH <= z <= s["z1"] + TOUCH):
            continue
        way = _along_z(s)
        along, across = (z, x) if way else (x, z)
        _, _, near, far = _axes(s)
        by, slope = _off(s["bend"], along)
        share = min(1.0, max(0.0, (across - s[near]) / (s[far] - s[near])))
        low, high = (any(a <= along <= b for a, b in side) for side in s["sides"])
        # its middle goes the whole way, a side only where a block bends with it
        part = low + (1 - low) * share * 2 if share < 0.5 else 1 + (high - 1) * (share * 2 - 1)
        if way:
            dx, turned = dx + by * part, turned + math.degrees(math.atan(slope * part))
        else:
            dz, turned = dz + by * part, turned - math.degrees(math.atan(slope * part))
    return dx, dz, turned


def is_step(anchor: dict) -> bool:
    """Whether an anchor is a point of a walk."""
    return bool(NUMBERED.search(anchor["id"])) and anchor["kind"] not in STANDS


def carry(doc: dict) -> dict:
    """Every prop, every anchor that is not a walk's and every wall and bridge across a
    street, to where it is."""
    bent = streets(doc)
    for d in doc["districts"]:
        for wall in d["barriers"]:
            off = [aside(bent, x, z) for x, z in wall["points"]]
            wall["points"] = [[round(x + a, 3), round(z + b, 3)] for (x, z), (a, b, _) in zip(wall["points"], off)]
        for thing in d["props"] + [a for a in d["anchors"] if not is_step(a)]:
            dx, dz, turned = aside(bent, thing["x"], thing["z"])
            if dx:
                thing["x"] = round(thing["x"] + dx, 3)
            if dz:
                thing["z"] = round(thing["z"] + dz, 3)
            if turned and "yaw" in thing:
                thing["yaw"] = round(thing["yaw"] + turned, 1)
            if "to" in thing:
                tx, tz, _ = aside(bent, *thing["to"])
                thing["to"] = [round(thing["to"][0] + tx, 3), round(thing["to"][1] + tz, 3)]
    return doc


def line(bent: list[dict], a: tuple[float, float], b: tuple[float, float]) -> list[tuple[float, float]]:
    """A walk's straight line from `a` to `b` (x, z) as the straight street sees it."""
    cuts = {0.0, 1.0}
    for s in bent:
        k = 1 if _along_z(s) else 0
        if a[k] != b[k]:
            at = [p[0] for p in s["bend"]] + [t for side in s["sides"] for ends in side for t in ends]
            cuts |= {t for p in at if 0 < (t := (p - a[k]) / (b[k] - a[k])) < 1}
    out = []
    for t in sorted(cuts):
        x, z = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
        dx, dz, _ = aside(bent, x, z)
        out.append((x - dx, z - dz))
    return out
