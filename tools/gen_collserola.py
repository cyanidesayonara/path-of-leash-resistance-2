"""Generates data/layouts/collserola.json, the fourteenth barri
(docs/specs/collserola.md).

The forest behind Tibidabo in TownMapV2 format (170 x 150 m, open to the
south): a halt on the train line, a clearing with picnic tables and the boars
who know about them, a stone farmhouse, and up a bank with log steps the old
reservoir behind its dam. The paths are drawn where the walks go
(world/forest_trails.gd); the trees are strewn here, clear of all of it.
"""

import math
import random
from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import anchor, around, block, ground, layout, level, pond, prop, row, stairs, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "collserola.json"

STEPS = 14
LOW = 0.15  # the valley
HIGH = level(LOW, STEPS)  # the reservoir
WEST, EAST, NORTH, SOUTH = 4, 166, 5, 142
BANK, FOOT = 62, 70  # the top of the bank, the foot of its steps
STAIRS = {"w": (27, 33), "m": (83, 90), "e": (137, 143)}
WATER = [((60, 114), (17, 44)), ((50, 60), (20, 37)), ((114, 124), (22, 40))]
SHORE = [((60, 17), (60, 20)), ((60, 20), (50, 20)), ((50, 20), (50, 37)), ((50, 37), (60, 37)),
         ((60, 37), (60, 44)), ((60, 17), (87, 17)), ((87, 17), (114, 17)), ((114, 17), (114, 22)),
         ((114, 22), (124, 22)), ((124, 22), (124, 40)), ((124, 40), (114, 40)), ((114, 40), (114, 44))]
# Where the reeds part and one can go in: from the west, the north and the east.
WAYS_IN = {((50, 20), (50, 37)): ((50, 24), (50, 33)), ((60, 17), (87, 17)): ((68, 17), (78, 17)),
           ((124, 22), (124, 40)): ((124, 26), (124, 35))}
DEEP = 1.9  # m of water in the middle
DAM = ((58, 116), (44, 49))

FAR_WALK = [
    (70, 122), (116, 124), (150, 119), (154, 98), (152, 82), (140, 74), (140, 56), (135, 48), (130, 30), (126, 13),
    (88, 11), (48, 13), (42, 26), (38, 44),
]
BOARS = [(103, 113), (118, 118), (138, 113), (147, 100), (144, 86), (128, 83), (110, 88), (101, 100)]
BIKES = [(56, 133.4), (156, 133.4), (158.5, 135), (156, 136.6), (56, 136.6), (53.5, 135)]
TREES, APART = 150, 6.0
# Where a pair turns round something: no trunk this near it.
SHOULDER = 2.5  # m of low wall on either side of the steps
ROOM = {"trail_post": 4.6, "forager": 4.6, "forest_spring": 4.0, "picnic_table": 3.4}
SEED = 1864  # the year of the dam


def surfaces() -> list[dict]:
    flights = [(x, (BANK, FOOT)) for x in STAIRS.values()]
    return [
        ground("col_station", (20, 46), (108, 130), LOW),
        ground("col_yard", (14, 42), (88, 97), LOW),
        ground("col_clearing", (104, 142), (90, 111), LOW),
        ground("col_track", (50, 162), (131.8, 138.2), LOW),
        ground("col_dam", *DAM, HIGH),
        *around("woods_low", (WEST, EAST), (BANK, SOUTH), LOW, *flights),
        *around("woods_high", (WEST, EAST), (NORTH, BANK), HIGH, *WATER, DAM),
        *[ground(f"sea_water_panta_{n}", x, z, round(HIGH - 0.14, 2)) for n, (x, z) in enumerate(WATER, 1)],
        *[stairs(f"col_stair_{n}", x, FOOT, BANK, LOW, STEPS, 0.5) for n, x in STAIRS.items()],
    ]


def barriers() -> list[dict]:
    gaps = sorted(STAIRS.values())
    fronts = list(zip([WEST, *[x1 for _, x1 in gaps]], [*[x0 for x0, _ in gaps], EAST]))
    z = BANK + 0.25
    out = [wall(f"bank_{n}", "retaining_wall", LOW, HIGH - 0.05, (a, z), (b, z)) for n, (a, b) in enumerate(fronts, 1)]
    # The rail stops short of the steps and a low shoulder goes on: a leash bent
    # round a rail's end there held a human at the top of the steps for good.
    for n, (a, b) in enumerate(fronts, 1):
        ra, rb = a + (SHOULDER if a > WEST else 0), b - (SHOULDER if b < EAST else 0)
        out.append(wall(f"bank_rail_{n}", "rope_rail", HIGH - 0.05, HIGH + 0.9, (ra, z), (rb, z)))
        if a > WEST:
            out.append(wall(f"bank_shoulder_{n}a", "retaining_wall", HIGH - 0.05, HIGH + 0.4, (a, z), (ra, z)))
        if b < EAST:
            out.append(wall(f"bank_shoulder_{n}b", "retaining_wall", HIGH - 0.05, HIGH + 0.4, (rb, z), (b, z)))
    for n, (x0, x1) in STAIRS.items():
        for side, x in [("a", x0 - 0.25), ("b", x1 + 0.25)]:
            out += [wall(f"steps_{n}{side}", "retaining_wall", LOW, HIGH + 0.4, (x, BANK), (x, 65)),
                    wall(f"steps_{n}{side}_mid", "retaining_wall", LOW, LOW + 1.9, (x, 65), (x, 67.5)),
                    wall(f"steps_{n}{side}_low", "retaining_wall", LOW, LOW + 1.1, (x, 67.5), (x, FOOT))]
    # the shore: a rail along the dam, reeds the rest of the way round
    y, tall = HIGH - 0.1, HIGH + 1.15
    for n, (a, b) in enumerate(SHORE, 1):
        parts = [(a, b)] if (a, b) not in WAYS_IN else [(a, WAYS_IN[a, b][0]), (WAYS_IN[a, b][1], b)]
        out += [wall(f"reeds_{n}{s}", "reeds", y, tall, *part) for s, part in zip(("", "b"), parts)]
    out += [wall("dam_rail", "rope_rail", HIGH, HIGH + 0.95, (60, 44.2), (114, 44.2))]
    w, e, n, s = WEST + 0.6, EAST - 0.6, NORTH + 0.6, SOUTH - 0.6
    out += [wall("fence_nw", "rail_fence", HIGH, HIGH + 1.1, (w, n), (w, BANK)),
            wall("fence_w", "rail_fence", LOW, LOW + 1.1, (w, BANK + 0.6), (w, s)),
            wall("fence_n", "rail_fence", HIGH, HIGH + 1.1, (w, n), (85, n), (e, n)),
            wall("fence_ne", "rail_fence", HIGH, HIGH + 1.1, (e, n), (e, BANK)),
            wall("fence_e", "rail_fence", LOW, LOW + 1.1, (e, BANK + 0.6), (e, s)),
            wall("fence_s", "rail_fence", LOW, LOW + 1.1, (w, s), (85, s), (e, s))]
    return out


def things() -> list[dict]:
    return [
        # the halt
        prop("halt_post", "trail_post", 47.5, 111, LOW),
        prop("halt_bench_1", "bench", 26, 109.6, LOW),
        prop("halt_bench_2", "bench", 34, 109.6, LOW),
        prop("halt_lamp_1", "lamppost", 24, 128.4, LOW, height=4.4),
        prop("halt_lamp_2", "lamppost", 44, 128.4, LOW, height=4.4),
        prop("halt_bin", "bin", 38.4, 109.8, LOW),
        prop("halt_kiosk", "kiosk", 30, 126.6, LOW),
        # the farmhouse's yard
        *row("yard_pot", "flower_bed", LOW, (17, 88.9), (24, 88.9), (31, 88.9)),
        prop("yard_table", "picnic_table", 18.5, 93.6, LOW),
        prop("yard_bench", "bench", 27.6, 96.2, LOW),
        prop("yard_cypress_1", "tree", 40.4, 87, LOW, variant="cypress", height=7.0),
        prop("yard_cypress_2", "tree", 12.4, 98.6, LOW, variant="cypress", height=7.0),
        # the clearing
        *row("picnic", "picnic_table", LOW, (112, 95), (121, 93.6), (133, 94.6), (114, 106), (126, 106.4), (120, 100.2)),
        prop("clearing_bin_1", "bin", 107, 109, LOW),
        prop("clearing_bin_2", "bin", 138.6, 108.6, LOW),
        prop("clearing_post", "trail_post", 106.4, 91.6, LOW),
        prop("budellera", "forest_spring", 113, 63.6, LOW),
        prop("spring_bench", "bench", 119, 65, LOW),
        *row("log", "forest_log", LOW, (72, 108), (60, 90), (96, 78), (150, 72), (88, 126)),
        *row("high_log", "forest_log", HIGH, (150, 40), (20, 30)),
        prop("dam_post", "trail_post", 90.2, 55.6, HIGH),
        prop("shore_post", "trail_post", 129.4, 37, HIGH),
        prop("panta_bench_1", "bench", 70, 47.9, HIGH),
        prop("panta_bench_2", "bench", 103, 47.9, HIGH),
        prop("panta_bench_3", "bench", 86, 8, HIGH),
        # what comes up under the pines after rain, and who comes for it
        *row("rovellons", "rovellons", LOW, (80, 100), (56, 104), (94, 118), (156, 108)),
        *row("rovellons_high", "rovellons", HIGH, (40.6, 52.4), (146, 24), (34, 14)),
        prop("boletaire", "forager", 77.6, 101.4, LOW),
        # left behind
        prop("picnic_bottle", "bottle", 112.4, 95.2, LOW + 0.76),
        prop("picnic_cup", "cup", 121.3, 93.4, LOW + 0.76),
        prop("picnic_box", "cardboard_box", 108.6, 108.4, LOW),
    ]


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 46, 118, LOW),
        anchor("spawn_human", "start", "Start human", 44, 118, LOW),
        *[anchor(f"route_{n}", "route", label, x, z, HIGH if z < FOOT else LOW) for n, (label, x, z) in enumerate([
            ("Into the trees", 68, 115), ("The big log", 82, 107), ("By the clearing", 96, 96), ("Foot of the steps", 87, 74),
            ("Top of the steps", 86.5, 55), ("Below the dam", 58, 53), ("The west shore", 46, 40), ("Under the oaks", 36, 48),
            ("West steps", 30, 58), ("Foot of the west steps", 30, 71.6), ("Behind the farm", 46.5, 74.5), ("Home", 50, 106),
        ])],
        *[anchor(f"boar_{n}", "boar", "Boars", x, z, LOW) for n, (x, z) in enumerate(BOARS)],
        *[anchor(f"hazard_bike_a_{n}", "hazard", "Cyclist", x, z, LOW) for n, (x, z) in enumerate([*BIKES, BIKES[0]])],
        *[anchor(f"hazard_bike_b_{n}", "hazard", "Cyclist", x, z, LOW) for n, (x, z) in enumerate([*BIKES, BIKES[0]])],
        anchor("flock_station", "flock", "Station pigeons", 38, 122, LOW),
        anchor("flock_clearing", "flock", "Clearing pigeons", 126, 100, LOW),
        anchor("flock_dam", "flock", "Dam pigeons", 74, 46.4, HIGH),
        anchor("place_station", "place", "Baixador de Vallvidrera", 32, 119, LOW),
        anchor("place_villa", "place", "Vil·la Joana", 27, 92, LOW),
        anchor("place_font", "place", "Font de la Budellera", 113, 68, LOW),
        anchor("place_panta", "place", "Pantà de Vallvidrera", 87, 46.5, HIGH),
        # Llista finds (docs/specs/llista.md)
        anchor("find_heron", "poi", "Where the heron stands", 48.3, 35.2, HIGH),
        anchor("find_cellar", "poi", "Behind the farmhouse", 25, 72.6, LOW),
        anchor("find_ridge", "poi", "The last oak", 29.6, 50, HIGH),
        anchor("cam_col_s", "camera", "Track cam", 90, 138, 9),
        anchor("cam_col_w", "camera", "Halt cam", 22, 112, 8),
        anchor("cam_col_n", "camera", "Dam cam", 87, 42, 9),
        anchor("crowd_ped_a_0", "crowd", "Hikers W", 48, 126.6, LOW),
        anchor("crowd_ped_a_1", "crowd", "Hikers E", 154, 127.6, LOW),
        anchor("crowd_ped_b_0", "crowd", "Shore walkers W", 56, 51, HIGH),
        anchor("crowd_ped_b_1", "crowd", "Shore walkers E", 126, 51, HIGH),
        anchor("crowd_walker_a_0", "crowd", "Dog walker W", 52, 76.4, LOW),
        anchor("crowd_walker_a_1", "crowd", "Dog walker E", 132, 76.4, LOW),
    ]
    far = drawn_walk(out, FAR_WALK)
    for a in far:
        a["y"] = HIGH if a["z"] < FOOT else LOW
    return out + far + reverse_walk(out)


def near(p: tuple, a: tuple, b: tuple) -> float:
    dx, dz = b[0] - a[0], b[1] - a[1]
    span = dx * dx + dz * dz
    f = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / span)) if span else 0.0
    return math.dist(p, (a[0] + dx * f, a[1] + dz * f))


def lanes(points: list[dict]) -> list[tuple]:
    """Every line somebody walks, rides or roots along, and the room it needs."""
    by: dict[str, list[tuple]] = {}
    for a in points:
        head, _, n = a["id"].rpartition("_")
        if n.isdigit():
            by.setdefault(head, []).append((a["x"], a["z"]))
    start = next((a["x"], a["z"]) for a in points if a["id"] == "spawn_human")
    by["route"].insert(0, start)
    by["far"].insert(0, start)
    by["boar"].append(by["boar"][0])
    room = {"route": 2.8, "far": 2.8, "back": 2.8, "boar": 2.8}
    return [(a, b, room.get(head, 1.6)) for head, line in by.items() if head != "sea" for a, b in zip(line, line[1:])]


def trees(taken: list[dict], lines: list[tuple]) -> list[dict]:
    """The forest: strewn, no two trunks nearer than APART, clear of the rest."""
    luck = random.Random(SEED)
    keep = [(x, z, 1.2) for x, z in [*WATER, DAM]]
    keep += [((20, 46), (108, 130), 0.5), ((8, 42), (72, 97), 1.5), ((106, 140), (92, 109), 0.0),
             ((50, 162), (131.8, SOUTH), 0.6), ((104, 122), (BANK, 70), 0.0),
             ((WEST, EAST), (BANK - 1.0, BANK + 1.5), 0.0)]
    keep += [((x0, x1), (BANK, FOOT + 3), 1.4) for x0, x1 in STAIRS.values()]
    stood: list[tuple] = []
    for _try in range(9000):
        if len(stood) == TREES:
            break
        p = (round(luck.uniform(WEST + 2.2, EAST - 2.2), 1), round(luck.uniform(NORTH + 2.2, SOUTH - 2.4), 1))
        if any(math.dist(p, q) < APART for q in stood):
            continue
        if any(x[0] - m < p[0] < x[1] + m and z[0] - m < p[1] < z[1] + m for x, z, m in keep):
            continue
        if any(math.dist(p, (t["x"], t["z"])) < ROOM.get(t["kind"], 2.6) for t in taken):
            continue
        if any(near(p, a, b) < room for a, b, room in lines):
            continue
        stood.append(p)
    out = []
    for n, (x, z) in enumerate(stood, 1):
        pine = luck.random() < (0.5 if z < BANK else 0.28)
        tall = round(luck.uniform(6.2, 8.4) if pine else luck.uniform(4.6, 6.4), 1)
        out.append(prop(f"wood_{n}", "tree", x, z, HIGH if z < BANK else LOW, variant="pine" if pine else "oak",
                        height=tall))
    return out


def build() -> dict:
    parcels = [
        block("villa_joana", (14, 36), (75, 88), LOW, 2, "#c9b48f", "+z", "+x"),
        block("col_halt", (9, 20), (110, 128), LOW, 1, "#b06a4c", "+x", "+z"),
    ]
    spots = anchors()
    props = things()
    props += trees(props, lanes(spots))
    doc = layout("collserola", "Collserola", "collserola", (0, 170), (0, 150), {
        "surfaces": surfaces(), "parcels": parcels, "barriers": barriers(), "props": props, "anchors": spots,
    })
    doc["swim"] = pond(WATER, SHORE, HIGH, round(HIGH - 0.14, 2), 4.0, DEEP)
    return doc


def main() -> None:
    doc = build()
    OUT.write_text(compact(dress(doc)) + "\n", encoding="utf-8")
    print(f"wrote {OUT}: {sum(p['id'].startswith('wood_') for p in doc['districts'][0]['props'])} trees")


if __name__ == "__main__":
    main()
