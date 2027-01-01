"""Who sells what (docs/specs/street-life.md, Sellers): somebody behind every stall, cart
and kiosk and a customer or two before it, blankets of bags and sunglasses where the
tourists go, each with its seller, and a shell game with a ring of people round it that no
good comes of. `tools/street_life.py` calls `sellers` before those who pass are laid out.
"""

from __future__ import annotations

import math
import random

from passing import waiting

STALLS = ("kiosk", "candy_cart", "spice_stall", "fruit_stand")
WALLED = ("kiosk",)
ROOM = 0.34  # m round somebody who stands there
BEHIND = 0.42  # m off the back of a stall
BEFORE = 0.55  # m off its front
CLEAR = 1.5  # m a customer keeps from a walk's line
MAT = (1.9, 1.3)  # m
WARES = ("bags", "glasses", "shirts", "fans")
OFF = (2.9, 8.0)  # m from a walk's line, for what is laid out on the ground
# blankets and shell games in each barri
HAWKERS = {
    "barceloneta": (5, 1),
    "gotic": (3, 1),
    "sagrada_familia": (5, 1),
    "sitges": (3, 0),
    "park_guell": (3, 0),
    "badalona": (2, 0),
    "tarragona": (2, 0),
    "montjuic": (2, 0),
    "eixample": (2, 1),
    "raval": (2, 1),
}
RUG_SELLERS = 2  # one behind every so many rugs at Els Encants


def _yaw(dx: float, dz: float) -> int:
    return round(math.degrees(math.atan2(dx, dz)))


class Sellers:
    def __init__(self, town, kinds: dict, rng: random.Random, name: str) -> None:
        from street_life import _rect, _rect_gap, _seg_gap  # it calls this file

        self.town, self.kinds, self.rng = town, kinds, rng
        self.rect, self.rect_gap, self.seg_gap = _rect, _rect_gap, _seg_gap
        self.cast = waiting(name)
        self.out: list[dict] = []
        self.props: list[dict] = []
        self.count: dict[str, int] = {}

    def fits(self, x: float, z: float, y: float, mine: dict | None, clear: float) -> bool:
        """Whether somebody can stand there, by a stall of their own."""
        t, at = self.town, (x, z)
        if t.level(x, z, 0.25) != y or any(self.rect_gap(at, self.rect(b)) < 0.22 for b in t.blocks):
            return False
        if any(self.rect_gap(at, s) < 0.6 for s in t.stairs):
            return False
        if any(self.seg_gap(at, s) < half + 0.25 for s, half in zip(t.walls, t.thick)):
            return False
        if any(self.seg_gap(at, s) < half + 0.5 for s, half in t.roads):
            return False
        here = (mine["x"], mine["z"]) if mine else None
        if any(math.dist(at, (px, pz)) < r + 0.3 for px, pz, r in t.props if (px, pz) != here):
            return False
        if any(self.seg_gap(at, s) < clear for s in t.walks) or any(self.seg_gap(at, s) < 1.0 for s in t.others):
            return False
        if any(math.dist(at, c) < 2.0 for c in self.cast):
            return False
        people = [a for a in t.anchors if a["kind"] in ("stand", "sit")] + self.out
        return all(math.dist(at, (a["x"], a["z"])) > 0.5 for a in people)

    def put(self, kind: str, label: str, x: float, z: float, y: float, yaw: int) -> None:
        n = self.count[kind] = self.count.get(kind, 0) + 1
        name = {"stand": "buyer"}.get(kind, kind)
        self.out.append({"id": f"{name}_{n}", "kind": kind, "label": label, "x": round(x, 2), "z": round(z, 2), "y": y, "yaw": yaw})

    def stall(self, p: dict) -> None:
        wide, _, deep = p.get("size", self.kinds[p["kind"]]["size"])
        a = math.radians(p.get("yaw", 0))
        fx, fz = math.sin(a), math.cos(a)  # the way it faces
        front, back = (min(self.seg_gap((p["x"] + d * fx, p["z"] + d * fz), s) for s in self.town.walks) for d in (1.5, -1.5))
        if back < front and self.blocked(p, fx, fz, deep):
            fx, fz = -fx, -fz
        rx, rz = fz, -fx
        y = p["y"]
        # behind it, or at one end where it stands against a wall
        # (at its front corner if it is walled in and nobody would see them)
        places = [(-(deep / 2 + BEHIND), 0.0), (0.0, wide / 2 + BEHIND), (0.0, -wide / 2 - BEHIND)]
        if p["kind"] in WALLED:
            places = [(deep / 2 - 0.1, wide / 2 + BEHIND), (deep / 2 - 0.1, -wide / 2 - BEHIND)]
        for out, side in places:
            x, z = p["x"] + fx * out + rx * side, p["z"] + fz * out + rz * side
            if self.fits(x, z, y, p, 1.0):
                self.put("sell", f"Sells: {p['kind']}", x, z, y, _yaw(fx, fz))
                break
        else:
            return
        for k in range(self.rng.choice((0, 1, 1, 2))):
            side = (k - 0.5) * 0.6 + self.rng.uniform(-0.2, 0.2)
            x, z = p["x"] + fx * (deep / 2 + BEFORE) + rx * side, p["z"] + fz * (deep / 2 + BEFORE) + rz * side
            if self.fits(x, z, y, p, CLEAR):
                self.put("stand", "Buying something", x, z, y, _yaw(-fx, -fz))

    def blocked(self, p: dict, fx: float, fz: float, deep: float) -> bool:
        at = (p["x"] + fx * (deep / 2 + BEFORE), p["z"] + fz * (deep / 2 + BEFORE))
        return any(self.rect_gap(at, self.rect(b)) < 0.25 for b in self.town.blocks)

    def spot(self, r: float) -> tuple[float, float, float, tuple] | None:
        """Somewhere by a walk with `r` m free around, and the way to the walk."""
        t, rng = self.town, self.rng
        for _ in range(1500):
            a, b = rng.choice(t.first)
            k, turn, off = rng.random(), rng.uniform(0, math.tau), rng.uniform(*OFF)
            x, z = a[0] + (b[0] - a[0]) * k + math.cos(turn) * off, a[1] + (b[1] - a[1]) * k + math.sin(turn) * off
            y = t.level(x, z, r)
            if y is None or not t.free(x, z, r, gap=0.4) or any(self.seg_gap((x, z), w) < 1.0 for w in t.wires):
                continue
            if any(math.dist((x, z), (o["x"], o["z"])) < 2.6 for o in self.out) or any(math.dist((x, z), c) < 3.5 for c in self.cast):
                continue
            (ax, az), (bx, bz) = min(t.walks, key=lambda s: self.seg_gap((x, z), s))
            span = (bx - ax) ** 2 + (bz - az) ** 2
            s = max(0.0, min(1.0, ((x - ax) * (bx - ax) + (z - az) * (bz - az)) / span)) if span else 0.0
            dx, dz = ax + (bx - ax) * s - x, az + (bz - az) * s - z
            # square to the town, as people lay things out
            way = (math.copysign(1, dx), 0) if abs(dx) > abs(dz) else (0, math.copysign(1, dz))
            return x, z, y, way
        return None

    def blanket(self, n: int) -> None:
        got = self.spot(1.25)
        if got is None:
            return
        x, z, y, (fx, fz) = got
        ware = WARES[n % len(WARES)]
        self.props.append({"id": f"manta_{n + 1}", "kind": "manta", "x": round(x, 2), "z": round(z, 2), "y": y, "yaw": _yaw(fx, fz), "variant": ware})
        back = MAT[1] / 2 + 0.3
        self.put("hawk", f"Sells: {ware}", x - fx * back, z - fz * back, y, _yaw(fx, fz))
        if self.rng.random() < 0.6:
            side = self.rng.uniform(-0.5, 0.5)
            px, pz = x + fx * (back + 0.1) + fz * side, z + fz * (back + 0.1) - fx * side
            if self.fits(px, pz, y, None, CLEAR):
                self.put("stand", "Having a look", px, pz, y, _yaw(-fx, -fz))
        self.town.props.append((x, z, 1.25))

    def shells(self, n: int) -> None:
        got = self.spot(1.35)
        if got is None:
            return
        x, z, y, (fx, fz) = got
        self.props.append({"id": f"shell_game_{n + 1}", "kind": "shell_game", "x": round(x, 2), "z": round(z, 2), "y": y, "yaw": _yaw(fx, fz)})
        self.put("cheat", "Where is the ball?", x - fx * 0.62, z - fz * 0.62, y, _yaw(fx, fz))
        for k in range(5):
            a = math.atan2(fx, fz) + (k - 2) * 0.72
            px, pz = x + math.sin(a) * 0.88, z + math.cos(a) * 0.88
            self.put("stand", "Watching the cups", px, pz, y, _yaw(x - px, z - pz))
        self.town.props.append((x, z, 1.5))

    def rug(self, x: float, z: float) -> None:
        y = self.town.level(x, z, 0.4)
        for side in (-1, 1):
            at = (x, z + side * 1.15)
            if y is not None and self.fits(*at, y, None, 1.1):
                self.put("sell", "Sells: whatever was in the attic", *at, y, _yaw(0, -side))
                return


def sellers(town, kinds: dict, name: str, rugs: list[tuple]) -> tuple[list[dict], list[dict]]:
    """The props and the anchors of them all."""
    s = Sellers(town, kinds, random.Random(f"{name} sellers"), name)
    for d in town.districts:
        for p in d["props"]:
            if p["kind"] in STALLS and town.seen(p["x"], p["z"], 32.0):
                s.stall(p)
    for x, z in rugs[::RUG_SELLERS] if name == "poblenou" else []:
        s.rug(x, z)
    blankets, games = HAWKERS.get(name, (0, 0))
    for n in range(games):
        s.shells(n)
    for n in range(blankets):
        s.blanket(n)
    return s.props, s.out
