"""Cars parked along the streets where people have them (docs/specs/street-life.md, Cars):
beside the houses with room to walk between, clear of everything that is placed or walked,
and only in a street, never on a square. `tools/street_life.py` calls `parked` last of all,
so no car moves anything else.
"""

from __future__ import annotations

import math
import random

OFF = 2.8  # m from a house front to the middle of a car: a pavement's width between
WIDE = 1.8  # m
CIRCLES = (-1.1, 0.0, 1.1)  # m along it, which three rounds of it have to be clear
ROUND = 0.95  # m
ACROSS = (7.0, 22.0)  # m from front to front of what is a street
NEXT = 5.3  # m from one to the next at the least
STEP = 0.7  # m
MARKET = 16.0  # m from a stall: nobody parks in a market
MOST = {"santa_coloma": 16, "sant_adria": 9, "poblenou": 8}  # the others' streets are closed to cars
FACES = {"+x": (1, 0), "-x": (-1, 0), "+z": (0, 1), "-z": (0, -1)}


def parked(town, name: str) -> list[dict]:
    """`MOST` cars for the barri `name`, in rows as they come."""
    rng = random.Random(f"{name} parked")
    stalls = [(p["x"], p["z"]) for d in town.districts for p in d["props"] if "stall" in p["kind"]]
    rows = [(b, f) for b in town.blocks for f in b["faces"]]
    rng.shuffle(rows)
    out: list[dict] = []
    for b, face in rows:
        nx, nz = FACES[face]
        edge = b["x1"] if nx > 0 else b["x0"] if nx < 0 else b["z1"] if nz > 0 else b["z0"]
        low, high = (b["z0"], b["z1"]) if nx else (b["x0"], b["x1"])
        along, row = low + 2.5, 0
        while along < high - 2.5 and row < 4 and len(out) < MOST.get(name, 0):
            x, z = (edge + nx * OFF, along) if nx else (along, edge + nz * OFF)
            if min((math.dist((x, z), s) for s in stalls), default=MARKET) < MARKET:
                along += STEP
                continue
            if _fits(town, x, z, nx, nz) and all(math.dist((x, z), (c["x"], c["z"])) > NEXT for c in out):
                yaw = (90 if nx else 0) + (180 if nx + nz > 0 else 0)
                out.append({"id": f"parked_car_{len(out) + 1}", "kind": "parked_car", "x": round(x, 2), "z": round(z, 2), "y": town.floor(x, z), "yaw": yaw})
                row += 1
            along += STEP
    return out


def _fits(town, x: float, z: float, nx: int, nz: int) -> bool:
    if town.level(x, z, 1.6) is None or not town.seen(x, z) or not _in_a_street(town, x, z, nx, nz):
        return False
    return all(town.free(x + abs(nz) * d, z + abs(nx) * d, ROUND, by_wall=True) for d in CIRCLES) and town.passable(x, z, nx, nz, WIDE)


def _in_a_street(town, x: float, z: float, nx: int, nz: int) -> bool:
    """Whether houses stand across from it, neither too near nor a square away."""
    for k in range(1, int(ACROSS[1] - OFF) * 2):
        ax, az = x + nx * k / 2, z + nz * k / 2
        if any(b["x0"] <= ax <= b["x1"] and b["z0"] <= az <= b["z1"] for b in town.blocks):
            return k / 2 + OFF >= ACROSS[0]
    return False
