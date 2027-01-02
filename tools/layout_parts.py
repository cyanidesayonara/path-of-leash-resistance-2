"""The records a barri generator lays a hill or a park out of: ground,
flights of stairs, walls, rows of things and named points
(docs/specs/layout.md). Metres; z grows to the south."""

RISE = 0.16  # m a step, under the 0.2 m a body steps up (sim/collide.gd)
PARAPET = 0.9  # m over a terrace's own ground


def level(below: float, steps: int) -> float:
    return round(below + RISE * steps, 2)


def ground(gid: str, x: tuple, z: tuple, y: float, **more) -> dict:
    return {"id": gid, "kind": "paving", "x0": x[0], "x1": x[1], "z0": round(z[0], 2), "z1": round(z[1], 2),
            "elevation": y, **more}


def around(gid: str, x: tuple, z: tuple, y: float, *holes: tuple) -> list[dict]:
    """The ground of a rectangle with rectangles cut out of it, each hole an
    ((x0, x1), (z0, z1)): for where a stair or a terrace stands on it. The
    pieces are `gid`_1 on, and a style paves them all by `gid`."""
    parts = [(x, z)]
    for hx, hz in holes:
        left = []
        for px, pz in parts:
            a, b = max(px[0], hx[0]), min(px[1], hx[1])
            c, d = max(pz[0], hz[0]), min(pz[1], hz[1])
            if a >= b or c >= d:
                left.append((px, pz))
                continue
            left += [(px, (pz[0], c)), (px, (d, pz[1])), ((px[0], a), (c, d)), ((b, px[1]), (c, d))]
        parts = [(px, pz) for px, pz in left if px[1] - px[0] > 0.001 and pz[1] - pz[0] > 0.001]
    return [ground(f"{gid}_{n}", px, pz, y) for n, (px, pz) in enumerate(parts, 1)]


def stairs(sid: str, x: tuple, bottom: float, top: float, y: float, steps: int, tread: float) -> dict:
    """Up from `y` at z `bottom` to a landing that ends at z `top`."""
    return ground(sid, x, (top, bottom), y, stairs={"steps": steps, "rise": RISE, "tread": tread})


def wall(wid: str, kind: str, low: float, high: float, *points: tuple) -> dict:
    """A barrier of `kind` from height `low` to `high` along `points`."""
    return {"id": wid, "kind": kind, "points": [list(p) for p in points],
            "baseY": round(low, 2), "height": round(high - low, 2)}


def block(bid: str, x: tuple, z: tuple, base: float, floors: float, color: str, *faces: str) -> dict:
    return {"id": bid, "x0": x[0], "x1": x[1], "z0": z[0], "z1": z[1], "floors": floors, "baseY": base,
            "color": color, "faces": list(faces)}


def prop(pid: str, kind: str, x: float, z: float, y: float, **more) -> dict:
    return {"id": pid, "kind": kind, "x": x, "z": z, "y": round(y, 2), **more}


def row(pid: str, kind: str, y: float, *spots: tuple, **more) -> list[dict]:
    """The same thing at each of `spots`, numbered from 1."""
    return [prop(f"{pid}_{n}", kind, x, z, y, **more) for n, (x, z) in enumerate(spots, 1)]


def anchor(aid: str, kind: str, label: str, x: float, z: float, y: float) -> dict:
    return {"id": aid, "kind": kind, "label": label, "x": x, "z": z, "y": round(y, 2)}


SWIM_OUT = 23  # m, from the last flat sand to the line of floats


def swim(span: tuple, zones: list, shore: float, sand: float, sea: float, out: float = SWIM_OUT) -> dict:
    """The sea open to swimmers (docs/specs/swimming.md), as far `out` as its floats."""
    return {"span": list(span), "zones": [list(z) for z in zones], "shore": shore, "far": shore + out,
            "sand": sand, "level": sea}


def pond(waters: list, banks: list, ground_y: float, water_y: float, shelf: float, deepest: float) -> dict:
    """Still water to go into, its bottom sloping down from `banks`."""
    return {"waters": [[[x[0], z[0]], [x[1], z[1]]] for x, z in waters], "banks": [[list(a), list(b)] for a, b in banks],
            "sand": ground_y, "level": water_y, "shelf": shelf, "deepest": deepest}


def layout(lid: str, label: str, style: str, x: tuple, z: tuple, parts: dict) -> dict:
    """A layout of one district as large as the map."""
    bounds = {"x0": x[0], "x1": x[1], "z0": z[0], "z1": z[1]}
    empty: dict = {"surfaces": [], "roads": [], "parcels": [], "barriers": [], "crossings": [], "props": [],
                   "anchors": []}
    return {
        "manifest": {"version": 2, "units": "meters", "worldBounds": bounds, "seaLevel": -2, "style": style,
                     "groundY": 0, "tracks": [], "districtRefs": []},
        "districts": [{"id": lid, "label": label, "bounds": bounds, **empty, **parts}],
    }
