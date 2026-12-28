"""Generates data/layouts/montjuic.json, the seventh barri
(docs/specs/montjuic.md).

Montjuïc (190 x 150 m), from the sea side up:
  - the mirador, a long balustrade over the harbor
  - the gardens round the Font Màgica, hedged, between the two palaces of
    the exhibition
  - the four great columns and the cascade, a flight of stairs either side
  - the castle on its terrace, with its cannons and its pines
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import PARAPET, anchor, around, block, ground, layout, level, prop, row, stairs, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "montjuic.json"

STEPS = 16
LOW = 0.15  # the ground of the gardens
HIGH = level(LOW, STEPS)  # and of the castle's terrace
WEST, EAST = -10, 180
EDGE = 52  # the terrace's front
FOOT = 60  # where its stairs start
STAIRS = {"w": (53, 61), "e": (109, 117), "ww": (16, 24), "ee": (141, 149)}
BASIN = ((71, 99), (67, 85))

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (80, 113), (82, 115), (85, 116), (20, 110), (20, 64), (20, 45), (41, 42), (85, 40), (145, 40),
    (145, 64), (145, 110), (108, 104), (100, 100),
]


def surfaces() -> list[dict]:
    flights = [(x, (EDGE, FOOT)) for x in STAIRS.values()]
    return [
        # the paths first: they are laid over the grass
        *around("mont_plaza", (62, 108), (61, 92), LOW, BASIN),
        ground("mont_path_1", (34, 136), (92, 100), LOW),
        ground("mont_path_2", (34.5, 43), (62, 92), LOW),
        ground("mont_path_3", (127, 135.5), (62, 92), LOW),
        ground("mont_path_4", (16, 24), (FOOT, 104), LOW),
        ground("mont_path_5", (141, 149), (FOOT, 104), LOW),
        ground("mont_path_6", (24, 62), (FOOT, 62), LOW),
        ground("mont_path_7", (108, 141), (FOOT, 62), LOW),
        ground("mont_mirador", (WEST, EAST), (104, 127), LOW),
        ground("mont_walk", (WEST, EAST), (38, EDGE), HIGH),
        *around("mont_gardens", (WEST, EAST), (EDGE, 104), LOW, *flights, BASIN),
        ground("mont_slope", (WEST, EAST), (127, 146), LOW),
        ground("mont_castle", (WEST, EAST), (0, 38), HIGH),
        ground("sea_water_magica", *BASIN, LOW + 0.3),
        *[stairs(f"mont_stair_{n}", x, FOOT, EDGE, LOW, STEPS, 0.46) for n, x in STAIRS.items()],
    ]


def low_wall(wid: str, low: float, high: float, *points: tuple) -> dict:
    return wall(wid, "retaining_wall", low, high, *points)


def barriers() -> list[dict]:
    (bx0, bx1), (bz0, bz1) = BASIN
    top = HIGH + PARAPET
    z = EDGE + 0.25
    gaps = sorted(STAIRS.values())
    fronts = zip([WEST, *[x1 for _, x1 in gaps]], [*[x0 for x0, _ in gaps], EAST])
    out = [low_wall(f"terrace_{n}", LOW, HIGH - 0.05, (a, z), (b, z)) for n, (a, b) in enumerate(fronts, 1)]
    fronts = zip([WEST, *[x1 for _, x1 in gaps]], [*[x0 for x0, _ in gaps], EAST])
    out += [wall(f"terrace_rail_{n}", "balustrade", HIGH - 0.05, top, (a, z), (b, z))
            for n, (a, b) in enumerate(fronts, 1)]
    for n, (x0, x1) in STAIRS.items():
        for side, x in [("a", x0 - 0.25), ("b", x1 + 0.25)]:
            out += [low_wall(f"stair_{n}{side}", LOW, HIGH + 0.4, (x, EDGE), (x, 55)),
                    low_wall(f"stair_{n}{side}_mid", LOW, LOW + 2.2, (x, 55), (x, 57.5)),
                    low_wall(f"stair_{n}{side}_low", LOW, LOW + 1.2, (x, 57.5), (x, FOOT))]
    out += [
        wall("magica_n", "basin_rim", LOW, LOW + 0.6, (bx0, bz0), (bx1, bz0)),
        wall("magica_s", "basin_rim", LOW, LOW + 0.6, (bx0, bz1), (bx1, bz1)),
        wall("magica_w", "basin_rim", LOW, LOW + 0.6, (bx0, bz0), (bx0, bz1)),
        wall("magica_e", "basin_rim", LOW, LOW + 0.6, (bx1, bz0), (bx1, bz1)),
        wall("mirador_rail", "balustrade", LOW, LOW + 1.0, (WEST, 127), (EAST, 127)),
        low_wall("edge_w", LOW, LOW + 1.6, (WEST + 0.25, FOOT), (WEST + 0.25, 127)),
        low_wall("edge_e", LOW, LOW + 1.6, (EAST - 0.25, FOOT), (EAST - 0.25, 127)),
        low_wall("edge_nw", LOW, HIGH + 1.6, (WEST + 0.25, 0), (WEST + 0.25, FOOT)),
        low_wall("edge_ne", LOW, HIGH + 1.6, (EAST - 0.25, 0), (EAST - 0.25, FOOT)),
        low_wall("edge_n", LOW, HIGH + 1.6, (WEST, 0.25), (EAST, 0.25)),
    ]
    return out + planted()


def planted() -> list[dict]:
    """The parterres: a west one, and the same again across the fountain."""
    out = []
    for kind, y, tall, lines in [
        ("hedge", LOW, 1.0, [
            ((27, 66), (27, 76)), ((27, 80), (27, 90)), ((32, 66), (32, 76)), ((32, 80), (32, 90)),
            ((51, 66.5), (59, 66.5)), ((48, 90), (59, 90)), ((59, 69), (59, 87)), ((13, 64), (13, 100)),
            ((-4, 106.5), (13, 106.5)),
        ]),
        ("border", LOW, 0.45, [
            ((29.5, 67), (29.5, 75)), ((29.5, 81), (29.5, 89)), ((50, 68.3), (56, 68.3)), ((49, 87), (56, 87)),
            ((47, 75), (47, 83)), ((64.5, 68), (64.5, 84)), ((46, 102.3), (60, 102.3)),
        ]),
        ("hedge", HIGH, 1.0, [((-6, 40), (12, 40)), ((26, 51), (50, 51)), ((64, 51), (69, 51))]),
        ("border", HIGH, 0.45, [((20, 35.8), (54, 35.8)), ((64, 37.8), (80, 37.8))]),
    ]:
        for k, (a, b) in enumerate(lines, 1):
            for side in ("w", "e"):
                ends = [a, b] if side == "w" else [(170 - a[0], a[1]), (170 - b[0], b[1])]
                out.append(wall(f"mont_{kind}_{'up' if y == HIGH else 'low'}_{side}{k}", kind, y, y + tall, *ends))
    return out


def mirrored(*spots: tuple) -> list[tuple]:
    return [*spots, *[(170 - x, z) for x, z in spots]]


def props() -> list[dict]:
    out = [
        # the fountain, the columns and the cascade over it
        prop("magica_jets", "water_jets", 85, 76, LOW + 0.3),
        prop("magica_cascade", "cascade", 85, 56, LOW),
        prop("magica_lamp_nw", "lamppost", 66, 63.5, LOW, height=5.8),
        prop("magica_lamp_ne", "lamppost", 104, 63.5, LOW, height=5.8),
        prop("magica_lamp_sw", "lamppost", 54, 93, LOW, height=5.8),
        prop("magica_lamp_se", "lamppost", 116, 93, LOW, height=5.8),
        # where the walks call
        prop("palm_mont_w1", "tree", 30, 64, LOW),
        prop("palm_mont_w2", "tree", 29.5, 78, LOW),
        prop("palm_mont_e1", "tree", 140, 64, LOW),
        prop("palm_mont_e2", "tree", 140.5, 78, LOW),
        prop("mont_pine_nw", "tree", 36, 45.5, HIGH),
        prop("mont_pine_ne", "tree", 130, 45.5, HIGH),
        prop("mont_bed_w", "flower_bed", 44.5, 71, LOW),
        prop("mont_bed_e", "flower_bed", 125.5, 71, LOW),
        prop("mont_bench_w", "bench", 44, 104.5, LOW),
        prop("mont_bench_e", "bench", 126, 104.5, LOW),
        prop("mont_bin_1", "bin", 62, 104, LOW),
        # the mirador
        prop("mirador_kiosk", "kiosk", 85, 111.5, LOW),
        prop("mirador_t1", "cafe_table", 98, 112, LOW),
        prop("mirador_t2", "cafe_table", 104, 112, LOW),
        prop("mirador_cup_1", "cup", 98.1, 112, LOW + 0.75),
        prop("mont_cable", "cable_stop", 139, 103.5, LOW),
        prop("mont_bin_2", "bin", 118, 125.8, LOW),
    ]
    out += row("magica_column", "giant_column", LOW, (75.5, 62.4), (81.8, 62.4), (88.2, 62.4), (94.5, 62.4))
    out += row("castle_cannon", "cannon", HIGH, *mirrored((30, 48.6), (45, 48.6), (66.5, 48.6), (73.5, 48.6)))
    out += row("palm_gardens", "tree", LOW, *mirrored((53, 70), (53, 77), (53, 84), (11, 70), (11, 86), (10.5, 98)))
    out += row("palm_mirador", "tree", LOW, *mirrored((6, 122), (30, 122), (46, 122), (62, 122)))
    out += row("mont_pine", "tree", HIGH, *mirrored((-4, 6), (6, 9), (16, 6), (30, 7), (44, 5), (58, 8), (72, 5), (85, 7),
                                                   (-5, 20), (8, 24), (-3, 33), (10, 36), (4, 46), (-6, 48)))
    out += row("mont_pine_slope", "tree", LOW, *mirrored((-4, 136), (9, 133), (20, 139), (33, 134), (46, 140), (59, 135),
                                                         (71, 141), (81, 136)))
    out += row("mirador_tt", "cafe_table", LOW, (101, 108.8), (107, 108.4), (94.5, 108.6))
    out += row("mont_agave", "agave", LOW, *mirrored((50, 71), (51, 82), (56, 74), (56, 80), (27, 63.5), (8, 104), (45, 87)))
    out += row("mont_agave_up", "agave", HIGH, *mirrored((14, 44), (12, 49), (0, 43)))
    out += row("mont_view", "viewfinder", LOW, *mirrored((22, 125.6), (54, 125.6), (76, 125.6)))
    out += row("mont_seat", "bench", LOW, *mirrored((14, 125), (38, 125), (69, 125)))
    out += row("mont_lamp", "lamppost", LOW, *mirrored((14, 120), (38, 120), (70, 120), (25.5, 92)))
    out += row("mont_lamp_up", "lamppost", HIGH, *mirrored((28, 45), (50, 50), (81, 50)))
    out += row("mont_seat_up", "bench", HIGH, *mirrored((56, 36.2),))
    return out


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 76, 96, LOW),
        anchor("spawn_human", "start", "Start human", 78, 96, LOW),
        # through the gardens, up to the castle, along its walk and down
        anchor("route_0", "route", "Gardens SW", 38, 96, LOW),
        anchor("route_1", "route", "Gardens west", 38, 66, LOW),
        anchor("route_2", "route", "Foot of the west stairs", 57, 61, LOW),
        anchor("route_3", "route", "Castle terrace W", 57, 45, HIGH),
        anchor("route_4", "route", "Castle terrace E", 113, 45, HIGH),
        anchor("route_5", "route", "Foot of the east stairs", 113, 61, LOW),
        anchor("route_6", "route", "Gardens east", 132, 66, LOW),
        anchor("route_7", "route", "Gardens SE", 132, 96, LOW),
        anchor("route_8", "route", "Mirador return", 85, 96, LOW),
        anchor("flock_castle", "flock", "Castle pigeons", 78, 39.9, HIGH),
        anchor("flock_gardens", "flock", "West garden pigeons", 48, 101.4, LOW),
        anchor("flock_mirador", "flock", "Mirador pigeons", 118, 101, LOW),
        anchor("place_castle", "place", "Castell de Montjuïc", 85, 34, HIGH),
        anchor("place_magica", "place", "Font Màgica", 85, 76, LOW),
        anchor("place_columns", "place", "Les Quatre Columnes", 85, 64, LOW),
        anchor("place_mirador", "place", "Mirador del Migdia", 85, 118, LOW),
        # Llista finds (docs/specs/llista.md): off the route, in reach of the leash
        anchor("find_cannon", "poi", "Cannon on the castle walk", 70, 48.4, HIGH),
        anchor("find_magica_back", "poi", "Behind the Magic Fountain", 85, 89.5, LOW),
        anchor("find_cable_car", "poi", "Cable car stop", 134.8, 100.4, LOW),
        anchor("cam_mont_s", "camera", "Mirador cam", 85, 124, 10),
        anchor("cam_mont_w", "camera", "West garden cam", 20, 70, 9),
        anchor("cam_mont_e", "camera", "East garden cam", 150, 70, 9),
        anchor("crowd_ped_a_0", "crowd", "Castle visitors W", 46, 43, HIGH),
        anchor("crowd_ped_a_1", "crowd", "Castle visitors E", 124, 43, HIGH),
        anchor("crowd_walker_a_0", "crowd", "Mirador dog walker W", 46, 117, LOW),
        anchor("crowd_walker_a_1", "crowd", "Mirador dog walker E", 124, 117, LOW),
    ]
    far = drawn_walk(out, FAR_WALK)
    for a in far:
        a["y"] = HIGH if a["z"] < EDGE else LOW
    return out + far + reverse_walk(out)


def build() -> dict:
    parcels = [
        block("montjuic_castle_w", (18, 56), (14, 34), HIGH, 3, "#cbb89a", "+z", "+x"),
        block("montjuic_keep", (62, 108), (12, 36), HIGH, 4, "#d4c1a2", "+z", "+x", "-x"),
        block("montjuic_castle_e", (114, 152), (14, 34), HIGH, 3, "#c7b294", "+z", "-x"),
        # the exhibition's palaces, either side of the fountain
        block("montjuic_palace_w", (-9, 7), (62, 102), LOW, 3, "#d8c39d", "+x"),
        block("montjuic_palace_e", (163, 179), (62, 102), LOW, 3, "#e2d1b0", "-x"),
    ]
    return layout("montjuic", "Montjuïc Castle & Gardens", "montjuic", (WEST, EAST), (0, 150), {
        "surfaces": surfaces(), "parcels": parcels, "barriers": barriers(), "props": props(), "anchors": anchors(),
    })


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
