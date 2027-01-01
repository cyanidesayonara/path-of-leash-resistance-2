"""Who passes through a barri (docs/specs/street-life.md, Passing through): loops down
one side of a street and back up the other, where there is room for it clear of the
houses, the things in the street and the lines the walks take. People stroll on the
narrow ones; bicycles, electric scooters, skaters and joggers go round the wide ones
and stop for anybody in their way (sim/rider_sim.gd). `tools/street_life.py` calls
`passing` last of all, so nothing it places makes anything else move.
"""

from __future__ import annotations

import json
import math
import random
from pathlib import Path

from bends import aside, streets

CELL = 0.5  # m, of the raster of what is free
STEEP = 0.4  # a walk turned less than this from a lane runs along it
ALONG = 1.1  # m a lane keeps from a walk's own line that runs along it
STROLL = {"half": 0.85, "room": 0.45, "least": 16.0, "most": 60.0}  # m
RIDE = {"half": 0.8, "room": 0.55, "least": 30.0, "most": 110.0}
BAND = {"half": 1.5, "room": 1.35, "least": 18.0, "most": 70.0}  # whole parties, abreast
BAND_ALONG = 2.3  # m they keep from a walk's own line
BETWEEN = 0.5  # m between two lanes side by side
SEEN = 24.0  # m from a walk that is worth filling
EVERY = 6.0  # m between two points of a loop where its street bends
# people and riders for each 100 m of the longest walk, and what they ride
CITY = {"bike": 4, "kick": 4, "skate": 1, "jog": 1}
SHORE = {"bike": 3, "kick": 2, "skate": 3, "jog": 4}
PATHS = {"bike": 1, "jog": 3}
CAST = json.loads((Path(__file__).resolve().parent.parent / "data" / "cast.json").read_text(encoding="utf-8"))
OFF_CAST = 1.55  # m a loop keeps from a dog who waits there to be met
OWN = ("crowd_pass_", "crowd_ride_", "crowd_band_")  # the anchors made here
NEAR = 11.0  # m from a walk, where it pays twice to be seen
SANDY = ("beach_sand", "court_")  # where no wheel goes
RUG = (1.7, 1.3)  # m, half of what is laid out on the ground at Els Encants, and a step
RUGS = [  # MarketFurniture.RUGS, which are no solids; tests/unit/test_passing.gd compares
    (35.5, 30.5), (46, 31), (50, 31.2), (54, 30.8), (58, 31), (71, 30.6),
    (75, 30.9), (91.5, 33.5), (91.6, 37.5), (72, 35), (76.4, 38), (81, 38.4),
    (85, 38), (72.4, 44.6), (81, 45), (72.6, 50.4), (46, 42), (50.2, 42.4),
    (41.6, 41.6), (54.2, 42.2), (53, 47), (41, 47.6), (33, 49),
]
SIGHTS = ("sagrada_familia", "park_guell", "gotic", "barceloneta", "tibidabo", "tarragona", "montjuic", "sitges")  # tours go there
BEER = ("barceloneta", "badalona", "sitges", "gotic", "gracia_loop")  # and somebody with a cool box
BANDS = 34.0  # m of a street with parties on it for each 100 m walked
def waiting(layout: str) -> list[tuple[float, float]]:
    """Where the dogs wait who can be met there (data/cast.json)."""
    return [tuple(d["at"]) for d in CAST["dogs"] if Path(d["layout"]).stem == layout]


BARRIS = {
    "poblenou": (16, 2.4, CITY),
    "raval": (18, 2.0, {"kick": 3, "skate": 3, "bike": 2}),
    "gotic": (18, 1.2, {"bike": 2, "kick": 2}),
    "gracia_loop": (15, 1.6, {"bike": 3, "kick": 3, "jog": 1}),
    "santa_coloma": (15, 1.6, CITY),
    "badalona": (15, 1.8, SHORE),
    "barceloneta": (16, 2.2, SHORE),
    "sitges": (15, 1.6, SHORE),
    "eixample": (18, 2.4, CITY),
    "tarragona": (14, 1.4, CITY),
    "sagrada_familia": (19, 1.8, CITY),
    "montjuic": (14, 1.2, PATHS),
    "park_guell": (14, 0.6, {"jog": 1}),
    "tibidabo": (12, 0.0, PATHS),
    "sant_adria": (10, 1.8, SHORE),
    "collserola": (6, 1.4, PATHS),
}


class Free:
    """Every row of a barri's ground as the bits of a number, 1 where it is free: along
    x, or along z if `turned`."""

    def __init__(self, town, turned: bool, room: float, *, wheels: bool, rugs: bool, along: float = ALONG) -> None:
        self.turned = turned
        ground = [s for s in town.ground if "grade" not in s]
        xs = [s[k] for s in ground for k in ("x0", "x1")]
        zs = [s[k] for s in ground for k in ("z0", "z1")]
        self.at = (min(xs), min(zs)) if not turned else (min(zs), min(xs))
        self.wide = math.ceil(((max(zs) - min(zs)) if turned else (max(xs) - min(xs))) / CELL)
        self.rows = math.ceil(((max(xs) - min(xs)) if turned else (max(zs) - min(zs))) / CELL)
        self.floors: dict[float, list[int]] = {}
        for s in sorted(ground, key=lambda s: s["elevation"]):
            self._floor(s)
        for s in ground if wheels else []:
            if s["id"].startswith(SANDY):
                self._close((s["x0"], s["z0"]), (s["x1"], s["z1"]), room)
        for x, z in RUGS if rugs else []:
            self._close((x - RUG[0], z - RUG[1]), (x + RUG[0], z + RUG[1]), 0.0)
        for b in town.blocks:
            self._close((b["x0"], b["z0"]), (b["x1"], b["z1"]), room + 0.3)
        for x0, x1, z0, z1 in town.stairs:
            self._close((x0, z0), (x1, z1), room + 0.4)
        for s in town.ground:
            if "grade" in s:
                self._close((s["x0"], s["z0"]), (s["x1"], s["z1"]), 0.0)
        for (a, b), half in zip(town.walls, town.thick):
            self._line(a, b, half + room + 0.25)
        for (a, b), half in town.roads:
            self._line(a, b, half + 0.3)
        for x, z, r in town.props:
            self._close((x, z), (x, z), r + room + 0.1)
        for a in town.anchors:
            if a["kind"] in ("stand", "sit", "sell", "hawk", "cheat", "watch", "boss", "gegant", "flock"):
                self._close((a["x"], a["z"]), (a["x"], a["z"]), room + (0.35 if a["kind"] != "flock" else 2.0))
        for x, z in waiting(town.name):
            self._close((x, z), (x, z), room + OFF_CAST)
        for kind, segs in town.paths:
            for a, b in segs:
                if kind in ("hazard", "ride", "skate", "gegant", "boar") or self._runs_along(a, b):
                    self._line(a, b, along if kind not in ("hazard", "skate") else along + 0.6)

    def _runs_along(self, a: tuple, b: tuple) -> bool:
        dx, dz = abs(b[0] - a[0]), abs(b[1] - a[1])
        return (dx if self.turned else dz) <= STEEP * (dz if self.turned else dx)

    def _cells(self, a: tuple, b: tuple, by: float) -> tuple[range, int]:
        """The rows between two corners, and the bits."""
        (x0, z0), (x1, z1) = ((a[1], a[0]), (b[1], b[0])) if self.turned else (a, b)
        x0, x1, z0, z1 = min(x0, x1) - by, max(x0, x1) + by, min(z0, z1) - by, max(z0, z1) + by
        lo = max(0, math.ceil((x0 - self.at[0]) / CELL - 0.5))
        hi = min(self.wide, math.floor((x1 - self.at[0]) / CELL - 0.5) + 1)
        top = max(0, math.ceil((z0 - self.at[1]) / CELL - 0.5))
        low = min(self.rows, math.floor((z1 - self.at[1]) / CELL - 0.5) + 1)
        return range(top, low), ((1 << max(0, hi - lo)) - 1) << lo

    def _floor(self, s: dict) -> None:
        rows, bits = self._cells((s["x0"], s["z0"]), (s["x1"], s["z1"]), 0.0)
        for floor in self.floors.values():
            for k in rows:
                floor[k] &= ~bits
        mine = self.floors.setdefault(s["elevation"], [0] * self.rows)
        for k in rows:
            mine[k] |= bits

    def _close(self, a: tuple, b: tuple, by: float) -> None:
        rows, bits = self._cells(a, b, by)
        for floor in self.floors.values():
            for k in rows:
                floor[k] &= ~bits

    def _line(self, a: tuple, b: tuple, by: float) -> None:
        if a[0] == b[0] or a[1] == b[1]:
            self._close(a, b, by)
            return
        many = max(1, math.ceil(math.dist(a, b) / CELL))
        for k in range(many + 1):
            p = (a[0] + (b[0] - a[0]) * k / many, a[1] + (b[1] - a[1]) * k / many)
            self._close(p, p, by)

    def lanes(self, half: float, least: float) -> list[tuple]:
        """Every straight run of ground `half` m free to both sides: how long, the floor,
        its row's middle and its ends."""
        out = []
        by = math.ceil(half / CELL)
        for y, floor in self.floors.items():
            for k in range(by, self.rows - by, 2):
                bits = floor[k]
                for j in range(k - by, k + by + 1):
                    bits &= floor[j]
                start = 0
                for n, piece in enumerate(reversed(f"{bits:0{self.wide + 1}b}")):
                    if piece == "1":
                        continue
                    if (n - start) * CELL >= least:
                        row = self.at[1] + (k + 0.5) * CELL
                        out.append(((n - start) * CELL, y, row, self.at[0] + start * CELL, self.at[0] + n * CELL))
                    start = n + 1
        return out


def _loop(lane: tuple, turned: bool, half: float, bent: list) -> list[tuple[float, float]]:
    """Up one side and down the other, round at the ends, as its street bends."""
    _, _, row, lo, hi = lane
    many = max(1, round((hi - lo - 2 * half) / EVERY)) if bent else 1
    along = [lo + half + (hi - lo - 2 * half) * k / many for k in range(many + 1)]
    flat = [(t, row + half) for t in along]
    flat += [(hi - half + half * math.cos(a), row + half * math.sin(a)) for a in (math.pi / 4, 0, -math.pi / 4)]
    flat += [(t, row - half) for t in reversed(along)]
    flat += [(lo + half + half * math.cos(a), row + half * math.sin(a)) for a in (-3 * math.pi / 4, math.pi, 3 * math.pi / 4)]
    out = []
    for t, c in flat:
        x, z = (c, t) if turned else (t, c)
        dx, dz, _ = aside(bent, x, z)
        out.append((round(x + dx, 2), round(z + dz, 2)))
    straight = [out[0]]  # no point that only says to go straight on
    for p, q, r in zip(out, out[1:], out[2:] + out[:1]):
        if abs((q[0] - p[0]) * (r[1] - q[1]) - (q[1] - p[1]) * (r[0] - q[0])) > 0.02:
            straight.append(q)
    return straight


def _pick(free: list[Free], how: dict, rng: random.Random, town, taken: list, metres: float) -> list[tuple]:
    """Lanes until they are `metres` long together, the long ones sooner."""
    found = [(lane, f.turned) for f in free for lane in f.lanes(how["half"], how["least"])]

    def worth(it: tuple) -> float:
        (span, _, row, lo, hi), turned = it
        mids = [(row, lo + (hi - lo) * k / 4) if turned else (lo + (hi - lo) * k / 4, row) for k in range(5)]
        by_a_walk = sum(town.seen(x, z, NEAR) for x, z in mids) >= 3
        return -min(span, how["most"]) * rng.uniform(0.35, 1.0) * (2.0 if by_a_walk else 1.0)

    found.sort(key=worth)
    out, sum_of = [], 0.0
    for (span, y, row, lo, hi), turned in found:
        if sum_of >= metres:
            break
        if span > how["most"]:
            lo = lo + rng.uniform(0.0, span - how["most"])
            hi = lo + how["most"]
        mids = [(lo + (hi - lo) * k / 4, row) for k in range(5)]
        if sum(town.seen(*((c, t) if turned else (t, c)), SEEN) for t, c in mids) < 3:
            continue
        by = how["half"] + how["room"]
        box = (row - by, row + by, lo, hi) if turned else (lo, hi, row - by, row + by)
        if any(
            box[0] < b[1] + BETWEEN and b[0] < box[1] + BETWEEN and box[2] < b[3] + BETWEEN and b[2] < box[3] + BETWEEN
            for b, along in taken
            if along == turned
        ):
            continue
        taken.append((box, turned))
        sum_of += hi - lo
        out.append(((hi - lo, y, row, lo, hi), turned))
    return out


def passing(doc: dict, town, name: str) -> list[dict]:
    """The anchors of everybody who passes."""
    people, riders, bag = BARRIS[name]
    town.name = name
    rng = random.Random(f"{name} passing")
    hundreds = town.walked() / 100
    bent = streets(doc)
    taken: list = []
    out: list[dict] = []
    rugs = name == "poblenou"
    wheels = [Free(town, turned, RIDE["room"], wheels=True, rugs=rugs) for turned in (False, True)]
    runs = [Free(town, turned, RIDE["room"], wheels=False, rugs=rugs) for turned in (False, True)]
    for n in range(round(riders * hundreds)):
        kind = rng.choices(list(bag), list(bag.values()))[0]
        got = _pick(runs if kind == "jog" else wheels, RIDE, rng, town, taken, 1.0)
        if not got:
            continue
        out += _anchors(f"crowd_ride_{kind}_{n}", "ride", f"Passing by: {kind}", got[0], RIDE, bent)
    wide = [Free(town, turned, BAND["room"], wheels=False, rugs=rugs, along=BAND_ALONG) for turned in (False, True)]
    what = "sights" if name in SIGHTS else "city"
    quiet = 0.4 if name in ("collserola", "sant_adria") else 1.0
    for n, lane in enumerate(_pick(wide, BAND, rng, town, taken, BANDS * quiet * hundreds)):
        out += _anchors(f"crowd_band_{what}_{n}", "crowd", "In company", lane, BAND, bent)
    feet = [Free(town, turned, STROLL["room"], wheels=False, rugs=rugs) for turned in (False, True)]
    per = 9.0  # m of a street to each of them
    for n, lane in enumerate(_pick(feet, STROLL, rng, town, taken, people * hundreds * per)):
        beer = "beer_" if name in BEER and n < 2 else ""
        out += _anchors(f"crowd_pass_{beer}{n}", "crowd", "Passing through", lane, STROLL, bent)
    return out


def _anchors(prefix: str, kind: str, label: str, got: tuple, how: dict, bent: list) -> list[dict]:
    lane, turned = got
    y = lane[1]
    points = _loop(lane, turned, how["half"], bent)
    return [{"id": f"{prefix}_{k}", "kind": kind, "label": label, "x": x, "z": z, "y": y} for k, (x, z) in enumerate(points)]
