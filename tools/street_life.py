"""Fills a barri's streets (docs/specs/street-life.md): what stands against
its walls, who sits on its benches and who stands about chatting. A generator
calls `dress(doc)` last, so what it places by hand always wins; everything
here goes where there is room, clear of every walk, and the same each time.

    python tools/street_life.py    # how full each barri is
"""

from __future__ import annotations

import json
import math
import random
from pathlib import Path

from bends import line, streets
from parked import parked
from passing import RUGS, passing
from sellers import sellers

ROOT = Path(__file__).resolve().parent.parent
KINDS = {k["id"]: k for k in json.loads((ROOT / "data" / "registry.json").read_text(encoding="utf-8"))["kinds"]}

WALK = 2.0  # m clear on either side of a walk's own line
OTHERS = 1.0  # m, and of where passersby and traffic go
WAVES = 1.0  # m of sand left to the sea
GAP = 0.75  # m between two things: nobody is wedged there (LayoutAudit.slots)
WALL_GAP = 0.08  # m off the wall
PAST = 2.0  # m left in front of a thing by a wall, to walk past it: no passage is blocked
SEEN = 15.0  # m from a walk that is worth filling
TERRACE = 32.0  # m from which somebody at a table still shows
SIT, STAND = "sit", "stand"
SEATS = {"bench": (0.42, 0.04), "cafe_chair": (0.0, 0.02)}  # either side of its middle, forward
OLD_TOWN = {"crates": 3, "bin_bags": 3, "moped": 5, "street_bike": 5, "menu_board": 3, "gas_bottles": 3,
            "planter": 5, "fruit_stand": 2, "old_sofa": 1}
SEASIDE = {"street_bike": 6, "menu_board": 4, "planter": 6, "crates": 2, "moped": 4, "postcards": 3, "fruit_stand": 1}
SIGHTS = {"postcards": 5, "menu_board": 4, "planter": 5, "street_bike": 4, "moped": 4, "bin_bags": 1, "fruit_stand": 1}
WORKS = {"old_sofa": 4, "bin_bags": 4, "crates": 3, "street_bike": 3, "moped": 3, "gas_bottles": 2}
TREES_ONLY: dict[str, int] = {}
LITTER = {"paper_cup": 5, "wrapper": 5, "drink_can": 4, "food_box": 3, "paper_bag": 3, "pizza_box": 1}
FOODS = ("kebab", "croissant", "pizza", "churros", "sandwich", "croquettes")  # SnackSim.FOODS
DROPPED_BY = {"bench", "cafe_table", "cafe_chair", "bin", "bin_bags", "container", "kiosk", "crates"}
LITTER_PER = (3.0, 16.0)  # pieces for each 100 m of walks, in a spotless barri and a filthy one
FOOD_PER = 1.6  # for each 100 m of walks
FOOD_APART = 9.0  # m
FOOD_OFF = (1.2, 4.5)  # m from a walk's line: she has to go and get it
# For each layout: what is about, things and people for each 100 m of walks.
BARRIS = {
    "poblenou": (SEASIDE, 11, 10),
    "raval": (OLD_TOWN, 16, 10),
    "gotic": (OLD_TOWN, 18, 12),
    "gracia_loop": (OLD_TOWN, 9, 7),
    "santa_coloma": (OLD_TOWN, 12, 8),
    "badalona": (SEASIDE, 10, 10),
    "barceloneta": (SEASIDE, 12, 10),
    "sitges": (SEASIDE, 12, 9),
    "eixample": (SEASIDE, 12, 9),
    "tarragona": (SIGHTS, 9, 8),
    "sagrada_familia": (SIGHTS, 9, 11),
    "montjuic": (SIGHTS, 6, 8),
    "park_guell": (SIGHTS, 6, 9),
    "tibidabo": (SIGHTS, 5, 8),
    "sant_adria": (WORKS, 7, 4),
    "collserola": (TREES_ONLY, 0, 3),
}


class Town:
    """What is where, to ask whether something else fits."""

    def __init__(self, doc: dict) -> None:
        self.districts = doc["districts"]
        parts = [d for d in self.districts]
        self.ground = [s for d in parts for s in d["surfaces"] if "x0" in s and "stairs" not in s and not s["id"].endswith("_roof")]
        self.ground = [s for s in self.ground if not s["id"].startswith("sea_water")]  # nobody stands on the sea
        if "shore" in doc.get("swim", {}):  # nor walks where the last of the waves reach
            dry = doc["swim"]["shore"] - WAVES
            self.ground = [{**s, "z1": min(s["z1"], dry)} if s["elevation"] < 0.5 and s["z0"] < dry else s for s in self.ground]
        self.stairs = [_rect(s) for d in parts for s in d["surfaces"] if "stairs" in s]
        self.blocks = [p for d in parts for p in d["parcels"]]
        self.walls = [seg for d in parts for b in d["barriers"] for seg in _segments(b["points"])]
        self.thick = [KINDS[b["kind"]].get("thickness", 0.3) / 2 for d in parts for b in d["barriers"] for _ in b["points"][1:]]
        self.roads = [(seg, r["carriagewayWidth"] / 2) for d in parts for r in d["roads"] for seg in _segments(r["points"])]
        self.props = [_circle(p) for d in parts for p in d["props"] if "to" not in p and p["kind"] not in LITTER]
        self.wires = [((p["x"], p["z"]), tuple(p["to"])) for d in parts for p in d["props"] if "to" in p]
        self.anchors = [a for d in parts for a in d["anchors"]]
        bent = streets(doc)
        self.paths = [
            (kind, [part for a, b in segs for part in _segments(line(bent, a, b))]) for kind, segs in _paths(self.anchors)
        ]
        self.walks = [seg for kind, segs in self.paths for seg in segs if kind in WALKED]
        self.others = [seg for kind, segs in self.paths for seg in segs if kind not in WALKED]

    def floor(self, x: float, z: float) -> float | None:
        on = [s["elevation"] for s in self.ground if s["x0"] <= x <= s["x1"] and s["z0"] <= z <= s["z1"]]
        return max(on) if on else None

    def level(self, x: float, z: float, r: float) -> float | None:
        """The floor there, if it is one floor as far as `r` around."""
        found = {self.floor(x + dx * r, z + dz * r) for dx, dz in ((0, 0), (1, 1), (1, -1), (-1, 1), (-1, -1))}
        return found.pop() if len(found) == 1 else None

    def taken(self, seat: dict) -> bool:
        """Whether a generator put somebody on it already."""
        return any(a["kind"] == SIT and math.dist((a["x"], a["z"]), (seat["x"], seat["z"])) < 0.6 for a in self.anchors)

    def free(self, x: float, z: float, r: float, *, by_wall: bool = False, gap: float = GAP) -> bool:
        at = (x, z)
        if any(_rect_gap(at, _rect(b)) < (0.0 if by_wall else r + 0.3) for b in self.blocks):
            return False
        if any(_rect_gap(at, s) < r + 0.6 for s in self.stairs):
            return False
        if any(_seg_gap(at, s) < r + 0.7 for s in self.walls):
            return False
        if any(_seg_gap(at, s) < r + half + 0.4 for s, half in self.roads):
            return False
        if any(math.dist(at, (px, pz)) < r + pr + gap for px, pz, pr in self.props):
            return False
        if any(_seg_gap(at, s) < r + WALK for s in self.walks):
            return False
        if any(_seg_gap(at, s) < r + OTHERS for s in self.others):
            return False
        return all(math.dist(at, (a["x"], a["z"])) > r + 1.4 for a in self.anchors if a["kind"] not in ("place", "camera", "snack", SIT))

    def passable(self, x: float, z: float, nx: float, nz: float, deep: float) -> bool:
        """Whether a thing `deep` off its wall, which faces (nx, nz), can be walked past."""
        for k in range(1, 9):
            out = deep / 2 + PAST * k / 8
            at = (x + nx * out, z + nz * out)
            if any(_rect_gap(at, _rect(b)) == 0.0 for b in self.blocks):
                return False
            if any(_seg_gap(at, s) < PAST / 8 for s in self.walls):
                return False
        return True

    def seen(self, x: float, z: float, far: float = SEEN) -> bool:
        return any(_seg_gap((x, z), s) < far for s in self.walks)

    def walked(self) -> float:
        return sum(math.dist(a, b) for a, b in self.first)

    @property
    def first(self) -> list:
        """The one walk to measure by: the longest."""
        return max((segs for kind, segs in self.paths if kind in WALKED), key=lambda s: sum(math.dist(*x) for x in s))


WALKED = ("route", "poi", "spawn", "start")


def _segments(points: list) -> list:
    return [(tuple(a[:2]), tuple(b[:2])) for a, b in zip(points, points[1:])]


def _paths(anchors: list[dict]) -> list[tuple[str, list]]:
    """Every numbered run of anchors: walks, crowds, traffic, boars."""
    by_id = {a["id"]: a for a in anchors}
    out = []
    for a in anchors:
        if not a["id"].endswith("_0"):
            continue
        prefix, n, points = a["id"][:-1], 0, []
        while f"{prefix}{n}" in by_id:
            points.append((by_id[f"{prefix}{n}"]["x"], by_id[f"{prefix}{n}"]["z"]))
            n += 1
        start = {"route_": "spawn_human", "back_": "back_human", "far_": "spawn_human"}.get(prefix)
        if start in by_id:
            points.insert(0, (by_id[start]["x"], by_id[start]["z"]))
        out.append((a["kind"], _segments(points)))
    ends = [(a["x"], a["z"]) for a in anchors if a["kind"] == "skate"]
    return out + [("skate", _segments(ends))]


def _rect(b: dict) -> tuple:
    return (b["x0"], b["x1"], b["z0"], b["z1"])


def _rect_gap(p: tuple, r: tuple) -> float:
    return math.hypot(max(r[0] - p[0], 0, p[0] - r[1]), max(r[2] - p[1], 0, p[1] - r[3]))


def _seg_gap(p: tuple, s: tuple) -> float:
    (ax, az), (bx, bz) = s
    dx, dz = bx - ax, bz - az
    span = dx * dx + dz * dz
    t = 0.0 if span == 0 else max(0.0, min(1.0, ((p[0] - ax) * dx + (p[1] - az) * dz) / span))
    return math.hypot(p[0] - ax - t * dx, p[1] - az - t * dz)


def _circle(p: dict) -> tuple:
    k = KINDS[p["kind"]]
    size = p.get("size", k.get("size"))
    r = math.hypot(size[0], size[2]) / 2 if size else k.get("radius", 0.3)
    return (p["x"], p["z"], r)


FACES = {"+x": (1, 0, 90), "-x": (-1, 0, -90), "+z": (0, 1, 0), "-z": (0, -1, 180)}


def _against_walls(town: Town, rng: random.Random, bag: dict[str, int], most: int) -> list[dict]:
    """Things with their back to a house front, in clusters as they come."""
    spots = []
    for b in town.blocks:
        for face in b["faces"]:
            nx, nz, yaw = FACES[face]
            edge = b["x1"] if nx > 0 else b["x0"] if nx < 0 else b["z1"] if nz > 0 else b["z0"]
            lo, hi = (b["z0"], b["z1"]) if nx else (b["x0"], b["x1"])
            along = lo + 1.5
            while along < hi - 1.5:
                spots.append((edge, along, nx, nz, yaw))
                along += 1.1
    rng.shuffle(spots)
    out: list[dict] = []
    names, weights = list(bag), list(bag.values())
    for edge, along, nx, nz, yaw in spots:
        if len(out) >= most:
            break
        kind = rng.choices(names, weights)[0]
        k = KINDS[kind]
        wide, _, deep = k.get("size", [2 * k.get("radius", 0), 0, 2 * k.get("radius", 0)])
        off = deep / 2 + WALL_GAP
        x, z = (edge + nx * off, along) if nx else (along, edge + nz * off)
        y = town.level(x + nx * 0.2, z + nz * 0.2, 0.3)
        r = math.hypot(wide, deep) / 2
        if y is None or not town.seen(x, z) or not town.free(x, z, r, by_wall=True):
            continue
        if any(_rect_gap((x, z), _rect(b)) < deep / 2 for b in town.blocks):
            continue  # into the wall round the corner
        if not town.passable(x, z, nx, nz, deep):
            continue
        n = sum(1 for p in out if p["kind"] == kind) + 1
        out.append({"id": f"life_{kind}_{n}", "kind": kind, "x": round(x, 2), "z": round(z, 2), "y": y, "yaw": yaw})
        town.props.append((x, z, r))
    return out


def _yaw(dx: float, dz: float) -> int:
    return round(math.degrees(math.atan2(dx, dz)))


def _sitting(town: Town, rng: random.Random, most: int) -> list[dict]:
    out: list[dict] = []
    seats = [p for d in town.districts for p in d["props"] if p["kind"] in SEATS and "variant" not in p and not town.taken(p)]
    rng.shuffle(seats)
    for p in seats:
        if len(out) >= most:
            break
        if not town.seen(p["x"], p["z"], TERRACE) or p["id"].startswith(("trencadis", "guell")):
            continue
        side, forward = SEATS[p["kind"]]
        yaw = math.radians(p.get("yaw", 0))
        places = [0.0] if side == 0 else rng.choice(([-side], [side], [-side, side]))
        for s in places:
            x = p["x"] + math.cos(yaw) * s + math.sin(yaw) * forward
            z = p["z"] - math.sin(yaw) * s + math.cos(yaw) * forward
            if any(_seg_gap((x, z), w) < 0.9 for w in town.walks):
                continue
            out.append(_person(SIT, len(out) + 1, "Sitting there", x, z, p["y"], p.get("yaw", 0)))
    return out


def _standing(town: Town, rng: random.Random, most: int) -> list[dict]:
    """Twos and threes with something to say to each other, and some alone."""
    out: list[dict] = []
    for _ in range(4000):
        if len(out) >= most:
            break
        a, b = rng.choice(town.walks)
        t, turn, off = rng.random(), rng.uniform(0, math.tau), rng.uniform(2.8, 9.0)
        x = a[0] + (b[0] - a[0]) * t + math.cos(turn) * off
        z = a[1] + (b[1] - a[1]) * t + math.sin(turn) * off
        y = town.level(x, z, 1.0)
        if y is None or not town.free(x, z, 0.75, gap=0.35) or any(_seg_gap((x, z), w) < 1.0 for w in town.wires):
            continue
        many = rng.choice((1, 2, 2, 2, 3, 3))
        start = rng.uniform(0, math.tau)
        for k in range(many):
            angle = start + math.tau * k / many
            r = 0.0 if many == 1 else 0.46 if many == 2 else 0.55
            px, pz = x + math.sin(angle) * r, z + math.cos(angle) * r
            face = _yaw(x - px, z - pz) if many > 1 else round(math.degrees(start)) % 360
            label = "Chatting" if many > 1 else "Waiting for somebody"
            out.append(_person(STAND, len(out) + 1, label, px, pz, y, face))
        town.props.append((x, z, 1.6))
    return out


def _person(kind: str, n: int, label: str, x: float, z: float, y: float, yaw: float) -> dict:
    return {"id": f"{kind}_{n}", "kind": kind, "label": label, "x": round(x, 2), "z": round(z, 2), "y": y, "yaw": yaw}


def _on_foot(town: Town, x: float, z: float, r: float) -> float | None:
    """The floor of a spot that something small could lie on, None for no such spot."""
    y, at = town.level(x, z, r), (x, z)
    if y is None or any(_rect_gap(at, _rect(b)) < r for b in town.blocks):
        return None
    if any(_rect_gap(at, s) < r + 0.3 for s in town.stairs) or any(_seg_gap(at, s) < r + 0.1 for s in town.walls):
        return None
    if any(_seg_gap(at, s) < half + 0.1 for s, half in town.roads):
        return None
    return None if any(math.dist(at, (px, pz)) < r + pr for px, pz, pr in town.props) else y


def _dropped(town: Town, rng: random.Random, sources: list[dict]) -> tuple[float, float]:
    """Somewhere to have dropped something: by where people eat, or anywhere on the way."""
    turn = rng.uniform(0, math.tau)
    if sources and rng.random() < 0.6:
        p, off = rng.choice(sources), rng.uniform(0.6, 1.9)
        return round(p["x"] + math.cos(turn) * off, 2), round(p["z"] + math.sin(turn) * off, 2)
    a, b = rng.choice(town.walks)
    t, off = rng.random(), rng.uniform(0.0, 7.0)
    return (round(a[0] + (b[0] - a[0]) * t + math.cos(turn) * off, 2), round(a[1] + (b[1] - a[1]) * t + math.sin(turn) * off, 2))


def filth(doc: dict) -> float:
    """How littered a barri is, 0 to 1: grimy ones and painted ones are."""
    style = json.loads((ROOT / "data" / "styles" / f"{doc['manifest']['style']}.json").read_text(encoding="utf-8"))
    return max(style["grime"], style["street_art"] * 0.6)


def _litter(town: Town, rng: random.Random, most: int) -> list[dict]:
    """Cups, wrappers and boxes: loose things, so they may lie in a walk's way."""
    sources = [p for d in town.districts for p in d["props"] if p["kind"] in DROPPED_BY and town.seen(p["x"], p["z"], 8.0)]
    out: list[dict] = []
    for _ in range(most * 40):
        if len(out) >= most:
            break
        x, z = _dropped(town, rng, sources)
        y = _on_foot(town, x, z, 0.2)
        if y is None:
            continue
        kind = rng.choices(list(LITTER), list(LITTER.values()))[0]
        n = sum(1 for p in out if p["kind"] == kind) + 1
        out.append({"id": f"litter_{kind}_{n}", "kind": kind, "x": x, "z": z, "y": y, "yaw": rng.randrange(360)})
        town.props.append((x, z, 0.2))
    return out


def _food(town: Town, rng: random.Random, most: int) -> list[dict]:
    """Things to eat, off the line of the walk but within a leash of it."""
    sources = [p for d in town.districts for p in d["props"] if p["kind"] in DROPPED_BY and town.seen(p["x"], p["z"], 6.0)]
    out: list[dict] = []
    for _ in range(most * 200):
        if len(out) >= most:
            break
        x, z = _dropped(town, rng, sources)
        y = _on_foot(town, x, z, 0.35)
        gap = min(_seg_gap((x, z), s) for s in town.walks)
        if y is None or not FOOD_OFF[0] <= gap <= FOOD_OFF[1]:
            continue
        if any(math.dist((x, z), (p["x"], p["z"])) < FOOD_APART for p in out):
            continue
        out.append({"id": f"snack_{len(out) + 1:02}", "kind": "snack", "label": FOODS[len(out) % len(FOODS)], "x": x, "z": z, "y": y})
        town.props.append((x, z, 0.2))
    return out


def dress(doc: dict, name: str = "") -> dict:
    name = name or doc["districts"][0]["id"]
    bag, things, people = BARRIS[name]
    town = Town(doc)
    rng = random.Random(f"{name} street life")
    hundreds = town.walked() / 100
    main = max(doc["districts"], key=lambda d: len(d["props"]))
    if bag:
        main["props"] += _against_walls(town, rng, bag, round(things * hundreds))
    folk = _sitting(town, rng, round(people * hundreds * 0.45))
    folk += _standing(town, rng, round(people * hundreds) - len(folk))
    main["anchors"] += folk
    rng = random.Random(f"{name} litter")  # its own, so nothing above moves
    low, high = LITTER_PER
    main["props"] += _litter(town, rng, round((low + (high - low) * filth(doc)) * hundreds))
    main["anchors"] += _food(town, rng, max(3, round(FOOD_PER * hundreds)))
    props, folk = sellers(Town(doc), KINDS, name, RUGS)
    main["props"] += props
    main["anchors"] += folk
    main["anchors"] += passing(doc, Town(doc), name)
    main["props"] += parked(Town(doc), name)
    return doc


def fullness(doc: dict) -> tuple[float, float, float]:
    """Metres walked, things and still people for each 100 m of it."""
    town = Town(doc)
    walked = town.walked()
    near = sum(1 for x, z, _ in town.props if any(_seg_gap((x, z), s) < 10 for s in town.first))
    folk = sum(1 for a in town.anchors if a["kind"] in (SIT, STAND))
    return walked, near / walked * 100, folk / walked * 100


def main() -> None:
    for path in sorted((ROOT / "data" / "layouts").glob("*.json")):
        if path.stem in BARRIS:
            walked, things, people = fullness(json.loads(path.read_text(encoding="utf-8")))
            print(f"{path.stem:16} {walked:5.0f} m  {things:5.1f} things  {people:4.1f} people to 100 m")


if __name__ == "__main__":
    main()
