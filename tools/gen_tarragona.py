"""Generates data/layouts/tarragona.json, the thirteenth barri
(docs/specs/tarragona.md).

Tarragona on three levels over the sea (240 x 170 m, open south):
  - the Rambla Nova in the west, down to the Balco del Mediterrani and its
    iron railing on the edge of the cliff
  - the upper town behind the Roman wall: the arcaded lane, the square where
    the colla rehearses, the steps up to the cathedral, the gardens
  - down below by the water, the beach and the amphitheatre, its seats cut
    in the slope and a ruined church in the sand of its arena
"""

from math import asin, cos, dist, radians, sin, sqrt
from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import PARAPET, anchor, around, block, ground, layout, level, prop, row, stairs, swim, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "tarragona.json"

EAST = 240
TREAD = 0.34
Y = 0.15  # the shore and the arena
M = level(Y, 30)  # the Rambla, the Balco, the rim of the amphitheatre
T = level(M, 28)  # the upper town
C = level(T, 12)  # before the cathedral
SAND = 0.08
SEA = -1.3
BED = -2.2
SHORE = 109  # the sand's last flat metre, and the seawall
SWIM = (2, 114)  # x, the sea off the Miracle, as far as the breakwater
CLIFF = 82  # the edge of the Balco
WALL = 50  # the Roman wall's line
RIM = 66  # the edge of the ground round the amphitheatre
GATE = (94, 102)  # the flight up through the wall
DOWN = (208, 216)  # and the one down again
BEACH = (108, 116)  # from the Balco to the shore
ARENA = (226, 234)  # from the rim to the arena's gate
MID = (178, 84)  # the arena's middle
SANDS = (21, 12.5)  # its half axes
WIDE = 2.85  # half the way in through the seats, to its walls' middle

# The third walk's corners (backlog 61): the Rambla's far side, the beach,
# the west gate, round the arena, up and along the rim.
FAR_WALK = [(55, 15), (55, 64), (112, 64), (112, 86), (100, 98), (130, 84), (157, 84), (178, 75.4),
            (196, 84), (230, 84), (230, 54.5), (120, 54.5)]


def on_oval(half: tuple, a: float) -> tuple:
    """A point of an oval round the arena's middle, `a` in degrees from east
    round by north."""
    return round(MID[0] + half[0] * cos(radians(a)), 2), round(MID[1] - half[1] * sin(radians(a)), 2)


def arc(half: tuple, a: float, b: float, parts: int) -> list[tuple]:
    """`parts` stretches of one length from `a` to `b`. A human sees no wall in
    a stretch under 6 m (sim/way_round.gd), so the long arcs have none."""
    fine = [on_oval(half, a + (b - a) * k / 400) for k in range(401)]
    gone = [0.0]
    for p, q in zip(fine, fine[1:]):
        gone.append(gone[-1] + dist(p, q))
    out = [min(range(401), key=lambda k, n=n: abs(gone[k] - gone[-1] * n / parts)) for n in range(parts + 1)]
    return [fine[k] for k in out]


def rim() -> list[dict]:
    """The ground behind the railing, in strips that follow the oval."""
    out = []
    a, b = 43.1, 23.1
    for n, x in enumerate(range(148, 208, 2), 1):
        off = max(abs(x - MID[0]), abs(x + 2 - MID[0]))
        z = MID[1] - b * sqrt(max(1 - (off / a) ** 2, 0))
        out.append(ground(f"tar_cami_r{n}", (x, x + 2), (WALL, min(RIM, z)), M))
    return out


def surfaces() -> list[dict]:
    return [
        # the Rambla: its walk between the trees, the roads and the pavements
        ground("tar_rambla", (32, 52), (10, 60), M),
        ground("tar_calcada_w", (26, 32), (10, 60), M),
        ground("tar_calcada_e", (52, 58), (10, 60), M),
        ground("tar_vorera_w", (22, 26), (10, 60), M),
        ground("tar_vorera_e", (58, 62), (10, 60), M),
        # the Balco and its gardens
        *[ground(f"tar_gespa_{n}", x, z, M) for n, (x, z) in enumerate([
            ((6, 18), (65, 72.6)), ((22, 34), (65, 72.6)), ((60, 74), (67.6, 72.6)), ((79, 92), (67.6, 72.6)),
            ((118, 146), (58.4, 65.4)), ((217, 225), (57, 65)),
            ((85, 94.6), (54, 61)), ((103.4, 113.4), (54, 60.6)),
        ], 1)],
        *around("tar_balco", (0, 116), (60, CLIFF), M, (BEACH, (71.8, CLIFF))),
        *around("tar_cami", (84, 148), (WALL, 60), M),
        ground("tar_cami_s", (116, 148), (60, RIM), M),
        *rim(),
        *around("tar_cami_e", (208, EAST), (WALL, RIM), M, (ARENA, (55.8, RIM))),
        stairs("tar_escales_platja", BEACH, CLIFF, 71.8, Y, 30, TREAD),
        stairs("tar_escales_arena", ARENA, RIM, 55.8, Y, 30, TREAD),
        # the upper town
        ground("tar_placa", (104, 146), (40.4, WALL), T),
        *[ground(f"tar_prat_{n}", x, z, T) for n, (x, z) in enumerate([
            ((152, 165), (42.6, 47.4)), ((171, 184), (42.6, 47.4)), ((199, 209), (15, 31)), ((214, 236), (15, 31)),
            ((219, 236), (42.4, 48)),
        ], 1)],
        *around("tar_alta", (84, EAST), (2, WALL), T, (GATE, (40.4, WALL)), (DOWN, (40.4, WALL)), ((146, 190), (2, 34))),
        stairs("tar_escales_mur", GATE, WALL, 40.4, M, 28, TREAD),
        stairs("tar_escales_jardi", DOWN, WALL, 40.4, M, 28, TREAD),
        ground("tar_seu", (146, 190), (2, 30), C),
        stairs("tar_escales_seu", (146, 190), 34, 30, T, 12, TREAD),
        # by the water
        ground("tar_porta_w", (133, 157), (81.5, 86.5), Y),
        ground("tar_porta_e", (199, 223), (81.5, 86.5), Y),
        ground("tar_nau", (170, 186), (81.9, 86.1), Y),
        ground("tar_fossa_1", (160, 169), (83.1, 84.9), Y),
        ground("tar_fossa_2", (188.6, 196), (83.1, 84.9), Y),
        ground("tar_arena", (150, 206), (70.6, SHORE), Y),
        *[ground(f"tar_verd_{n}", x, z, Y) for n, (x, z) in enumerate([
            ((117, 129), (67, 77)), ((224, 239), (90, 106)), ((6, 40), (85, 88.4)), ((48, 72), (85, 88.4)), ((80, 101), (85, 88.4)), ((222.6, 227), (68.4, 76.4)), ((234.4, 239), (67.6, 74.6)),
        ], 1)],
        ground("tar_baixa", (0, 150), (CLIFF, 97), Y),
        ground("tar_baixa_n", (116, 150), (RIM, CLIFF), Y),
        ground("tar_baixa_s", (118, 150), (97, SHORE), Y),
        ground("tar_baixa_e", (206, EAST), (RIM, SHORE), Y),
        ground("beach_sand_miracle", (0, 118), (97, SHORE), SAND),
        ground("sea_water_med", (0, 118), (SHORE, 170), SEA),
        ground("sea_water_cove", (118, EAST), (SHORE, 170), SEA),
    ]


def parcels() -> list[dict]:
    cream, gold = "#e8dcc2", "#d6b88a"
    return [
        block("tar_rambla_n", (22, 62), (2, 10), M, 4, cream, "+z"),
        block("tar_rambla_w1", (0, 22), (2, 31), M, 5, cream, "+x"),
        block("tar_rambla_w2", (0, 22), (31, 60), M, 4, gold, "+x", "+z"),
        block("tar_rambla_e1", (62, 84), (2, 31), M, 5, gold, "-x"),
        block("tar_rambla_e2", (62, 84), (31, 60), M, 4, cream, "-x", "+z"),
        # the upper town
        block("tar_casa_1", (84, 104), (2, 34), T, 3, gold, "+z"),
        block("tar_casa_2", (104, 140), (2, 18), T, 3, cream, "+z"),
        block("tarraco_merceria", (104, 140), (18, 30.8), T, 3, gold, "+z"),
        block("tar_casa_3", (140, 146), (2, 34), T, 3, cream, "+z", "+x"),
        block("tar_casa_4", (190, 214), (2, 12), T, 2, cream, "+z"),
        block("tar_casa_5", (214, EAST), (2, 12), T, 3, gold, "+z"),
        block("tarraco_tower", (84, 92.4), (42, WALL), M, 4.6, gold, "+z", "+x"),
        block("tarraco_cathedral", (146, 190), (2, 22), C, 7, gold, "+z"),
    ]


def seats() -> list[dict]:
    """The amphitheatre's walls: the one round the sand, the ways in through
    the seats, and the outside, which has fallen lower toward the sea."""
    kind = "arena_wall"
    inner = (SANDS[0] + 0.35, SANDS[1] + 0.35)
    outer = (43.85, 23.85)
    a0 = round(asin(WIDE / inner[1]) * 57.2958, 2)
    b0 = round(asin(WIDE / outer[1]) * 57.2958, 2)
    b1 = round(asin((MID[1] - RIM - 0.2) / outer[1]) * 57.2958, 2)
    out = [
        wall("podium_n", kind, Y, Y + 1.2, *arc(inner, a0, 180 - a0, 8)),
        wall("podium_s", kind, Y, Y + 1.0, *arc(inner, -a0, a0 - 180, 8)),
        wall("oval_e", kind, Y, M + 0.3, *arc(outer, b0, b1, 3)),
        wall("oval_w", kind, Y, M + 0.3, *arc(outer, 180 - b1, 180 - b0, 3)),
        wall("rim_rail", "iron_rail", M, M + 1.05, *arc((43.1, 23.1), 50.8, 129.2, 8)),
        # under the seats, and what tells a human that the rim is not the arena
        wall("under_seats", "retaining_wall", Y, Y + 2.4, (156, RIM + 0.25), (178, RIM + 0.25), (200, RIM + 0.25)),
    ]
    for n, (a, b, high) in enumerate([
        (-b0, -22, 1.6), (-22, -38, 3.0), (-38, -56, 3.2), (-56, -76, 2.2), (-76, -104, 1.5), (-104, -124, 2.2),
        (-124, -142, 3.2), (-142, -158, 3.0), (-158, b0 - 180, 1.6),
    ], 1):
        out.append(wall(f"oval_s{n}", kind, Y, Y + high, *arc(outer, a, b, 2)))
    for side, sign in (("e", 1), ("w", -1)):
        for at, z in (("n", MID[1] - WIDE), ("s", MID[1] + WIDE)):
            for n in range(3):
                x0, x1 = 20.4 + 7.6 * n, 20.4 + 7.6 * (n + 1)
                ends = sorted((MID[0] + sign * x0, MID[0] + sign * x1))
                out.append(wall(f"porta_{side}{at}{n + 1}", kind, Y, Y + (1.7 + 1.2 * n if at == "n" else 1.45), (ends[0], z), (ends[1], z)))
    return out


def barriers() -> list[dict]:
    stone, top, high = "retaining_wall", T + PARAPET, M + PARAPET
    rail = "iron_rail"
    return [
        # the Roman wall, and the two flights that come up through it
        wall("muralla_1", "roman_wall", M, top, (84, WALL + 0.3), (93.8, WALL + 0.3)),
        wall("muralla_2", "roman_wall", M, top, (102.2, WALL + 0.3), (120, WALL + 0.3), (138, WALL + 0.3), (156, WALL + 0.3),
             (174, WALL + 0.3), (191, WALL + 0.3), (207.8, WALL + 0.3)),
        wall("muralla_3", "roman_wall", M, top, (216.2, WALL + 0.3), (EAST, WALL + 0.3)),
        *[wall(f"mur_{n}", stone, M, top, (x, WALL), (x, 40.4))
          for n, x in enumerate((93.75, 102.25, 207.75, 216.25), 1)],
        # the cathedral's terrace and its steps
        wall("seu_e", stone, T, C + PARAPET, (190.25, 12), (190.25, 30)),
        wall("seu_e1", stone, T, T + 2.7, (190.25, 30), (190.25, 32)),
        wall("seu_e2", stone, T, T + 1.8, (190.25, 32), (190.25, 34)),
        # the Balco: rock below, iron along the top
        wall("cingle_1", "sea_cliff", Y, M + 0.05, (0, CLIFF + 0.7), (26, CLIFF + 0.7), (52, CLIFF + 0.7), (78, CLIFF + 0.7),
             (107.5, CLIFF + 0.7)),
        wall("balco_rail", rail, M, M + 1.05, (0, CLIFF - 0.2), (26, CLIFF - 0.2), (52, CLIFF - 0.2), (78, CLIFF - 0.2),
             (107.5, CLIFF - 0.2)),
        wall("platja_w", stone, Y, high, (BEACH[0] - 0.25, CLIFF), (BEACH[0] - 0.25, 71.8)),
        wall("balco_e", stone, Y, high, (116.25, CLIFF + 1.4), (116.25, RIM)),
        wall("cami_w", stone, Y, high, (116, RIM + 0.25), (134, RIM + 0.25), (151, RIM + 0.25)),
        wall("cami_e", stone, Y, high, (205, RIM + 0.25), (ARENA[0] - 0.01, RIM + 0.25)),
        wall("cami_e2", stone, Y, high, (ARENA[1] + 0.01, RIM + 0.25), (EAST, RIM + 0.25)),
        wall("arena_flight_w", stone, Y, high, (ARENA[0] - 0.25, RIM), (ARENA[0] - 0.25, 55.8)),
        wall("arena_flight_e", stone, Y, high, (ARENA[1] + 0.25, RIM), (ARENA[1] + 0.25, 55.8)),
        *seats(),
        # Santa Maria del Miracle: a cross of low walls in the sand
        wall("miracle_n1", "church_ruin", Y, Y + 1.3, (169.1, 81.5), (175.2, 81.5)),
        wall("miracle_n2", "church_ruin", Y, Y + 0.95, (175.2, 81.5), (175.2, 79.6), (179.2, 79.6), (179.2, 81.5)),
        wall("miracle_n3", "church_ruin", Y, Y + 1.5, (179.2, 81.5), (185.3, 81.5), (186.8, 83)),
        wall("miracle_e", "church_ruin", Y, Y + 1.9, (186.8, 83), (186.8, 85)),
        wall("miracle_s3", "church_ruin", Y, Y + 1.3, (186.8, 85), (185.3, 86.5), (179.2, 86.5)),
        wall("miracle_s2", "church_ruin", Y, Y + 0.8, (179.2, 86.5), (179.2, 88.4), (175.2, 88.4), (175.2, 86.5)),
        wall("miracle_s1", "church_ruin", Y, Y + 1.0, (175.2, 86.5), (169.1, 86.5)),
        # by the water
        # nobody walks into the corners behind the oval: there is no way on, nor one in sight
        wall("raco_se", "roman_wall", Y, Y + 2.2, (216, 96), (216, SHORE - 0.3)),
        wall("raco_ne", "roman_wall", Y, Y + 2.4, (214.6, RIM + 0.3), (214.6, 70.7)),
        wall("seawall_w", "canal_wall", BED, Y + 0.55, (118, SHORE), (156, SHORE)),
        wall("seawall_m", "canal_wall", BED, Y + 0.55, (156, SHORE), (200, SHORE)),
        wall("seawall_e", "canal_wall", BED, Y + 0.55, (200, SHORE), (EAST, SHORE)),
        wall("oval_end_w", stone, Y, Y + 1.6, (154, 103.6), (154, SHORE)),
        wall("oval_end_e", stone, Y, Y + 1.6, (202, 103.6), (202, SHORE)),
        wall("espigo", "breakwater", BED, 0.3, (118.2, SHORE + 1.6), (117.4, SHORE + 16), (118.4, SHORE + 34)),
        wall("rocks_1", "breakwater", BED, -0.1, (119, SHORE + 2.4), (150, SHORE + 2.4)),
        wall("rocks_2", "breakwater", BED, -0.3, (156, SHORE + 2.2), (188, SHORE + 2.2)),
        wall("rocks_3", "breakwater", BED, -0.1, (196, SHORE + 2.6), (EAST - 2, SHORE + 2.6)),
        # hedges round the gardens
        *[wall(f"tar_hedge_{n}", "hedge", M, M + 0.7, *points) for n, points in enumerate([
            ((6.5, 64.6), (17.5, 64.6)), ((6.5, 73), (17.5, 73)), ((22.5, 64.6), (33.5, 64.6)), ((22.5, 73), (33.5, 73)),
            ((60.5, 73), (73.5, 73)), ((79.5, 73), (91.5, 73)), ((85.5, 60.7), (94.1, 60.7)), ((103.9, 60.3), (112.9, 60.3)),
        ], 1)],
        *[wall(f"tar_verdissa_{n}", "hedge", T, T + 0.7, *points) for n, points in enumerate([
            ((152.5, 42.2), (164.5, 42.2)), ((171.5, 42.2), (183.5, 42.2)), ((199.5, 31.4), (208.5, 31.4)),
            ((214.5, 31.4), (235.5, 31.4)),
        ], 1)],
        *[wall(f"tar_flors_{n}", "border", y, y + 0.45, *points) for n, (y, points) in enumerate([
            (M, ((7, 68.8), (17, 68.8))), (M, ((23, 68.8), (33, 68.8))), (M, ((61, 69.2), (73, 69.2))),
            (M, ((80, 69.2), (91, 69.2))), (T, ((153, 44.4), (164, 44.4))), (T, ((172, 44.4), (183, 44.4))),
            (T, ((215, 27.8), (235, 27.8))), (M, ((119, 64.2), (145, 64.2))), (M, ((86.6, 57.4), (93, 57.4))), (M, ((105, 57.2), (111.6, 57.2))), (M, ((45.6, 21.4), (45.6, 28))),
        ], 1)],
        # the stones left over from the front nobody finished
        wall("carreus_1", "church_ruin", T, T + 1.1, (192, 16), (196, 16)),
        wall("carreus_2", "church_ruin", T, T + 0.8, (194.4, 20.4), (197.4, 20.4)),
        wall("carreus_3", "church_ruin", T, T + 1.4, (192.2, 24.6), (195, 24.6)),
        # the map's edges
        wall("edge_w", rail, M, M + 1.05, (0.1, 60), (0.1, CLIFF - 0.3)),
        wall("edge_w2", rail, Y, Y + 1.05, (0.1, CLIFF + 1.4), (0.1, 97)),
        wall("edge_w3", "rope_rail", SAND, SAND + 0.6, (0.1, 97), (0.1, SHORE - 0.4)),
        wall("edge_e_t", rail, T, T + 1.05, (EAST - 0.1, 12), (EAST - 0.1, WALL - 0.3)),
        wall("edge_e_m", rail, M, M + 1.05, (EAST - 0.1, WALL + 0.9), (EAST - 0.1, RIM)),
        wall("edge_e_y", rail, Y, Y + 1.05, (EAST - 0.1, RIM + 0.5), (EAST - 0.1, SHORE - 0.3)),
    ]


def props() -> list[dict]:
    out = [
        prop("tar_castellers", "casteller_bronze", 43.6, 40, M),
        prop("tar_admiral", "admiral", 46, 67.5, M),
        prop("tar_kiosk", "kiosk", 46.4, 16, M),
        prop("tar_flowers", "spice_stall", 46.6, 32, M, variant="fruit"),
        prop("tar_dock", "bike_dock", 24, 24, M, yaw=90),
        prop("tar_glass", "container", 24, 50, M, yaw=90, variant="vidre"),
        prop("tar_paper", "container", 24, 52, M, yaw=90, variant="paper"),
        prop("tar_hydrant", "hydrant", 31.4, 57.6, M),
        prop("tar_bin_1", "bin", 50.6, 36.4, M),
        prop("tar_bin_2", "bin", 57, 80.4, M),
        prop("tar_finder_1", "viewfinder", 34, 80.4, M),
        prop("tar_finder_2", "viewfinder", 74, 80.4, M),
        prop("tar_finder_3", "viewfinder", 172, 59.6, M),
        # the upper town
        prop("tar_stall_1", "spice_stall", 107, 44.6, T, variant="spices"),
        prop("tar_stall_2", "spice_stall", 111.6, 44.6, T, variant="fruit"),
        prop("tar_stall_3", "spice_stall", 109.4, 48, T, variant="bakery"),
        prop("tar_bed_seu", "flower_bed", 188, 47.4, T),
        prop("tar_bed_1", "flower_bed", 204, 25.4, T),
        prop("tar_bed_2", "flower_bed", 224.4, 21, T),
        prop("tar_cannon", "cannon", 199, 47.2, T),
        prop("tar_hydrant_2", "hydrant", 103.4, 35, T),
        prop("tar_cup", "cup", 136.1, 44.3, T + 0.75),
        # by the water
        prop("tar_dig", "flower_bed", 98, 98.4, SAND),
        prop("tar_bar", "kiosk", 62, 103.4, SAND),
        prop("tar_tickets", "kiosk", 236.8, 87.4, Y),
        prop("tar_shower", "beach_shower", 96, 94.4, Y),
        prop("tar_guard", "lifeguard_tower", 34, 104, SAND),
        prop("tar_boat_bin", "bin", 72, 95, Y),
        prop("tar_cone_1", "traffic_cone", 104.6, 84.6, Y),
        prop("tar_pot_1", "flower_pot", 151, 23.4, C),
        prop("tar_pot_2", "flower_pot", 185, 23.4, C),
    ]
    out += row("tar_tree_w", "tree", M, *[(33.2, z) for z in (14, 21, 28, 35, 44.6, 51.6, 58)])
    out += row("tar_tree_e", "tree", M, *[(50.6, z) for z in (14, 21, 28, 44.6, 51.6, 58)])
    out += row("tar_seat_w", "bench", M, *[(33, z) for z in (17.5, 31.5, 48.1)], yaw=90)
    out += row("tar_seat_e", "bench", M, *[(50.8, z) for z in (24.5, 48.1)], yaw=-90)
    out += row("tar_seat", "bench", M, (12, 80.2), (22, 80.2), (52, 80.2), (66, 80.2), (84, 80.2), (96, 80.2), (156, 60.8),
               (201, 60.8))
    out += row("tar_lamp", "lamppost", M, (31, 24.4), (31, 40), (52.6, 32), (52.6, 55), (17, 80.6), (44, 80.6), (60, 80.6),
               (90, 80.6), (78, 62.4), (122, 56.8), (142, 56.8), (178, 58.4), (218.4, 61.6))
    out += row("tar_table", "cafe_table", M, (46, 50), (47.4, 53), (45.6, 56))
    out += row("tar_chair", "cafe_chair", M, (46.9, 50.4), (46.7, 53.4), (46.5, 55.4), (45.2, 49.6))
    out += row("palm_balco", "tree", M, (12, 68.8), (28, 68.8), (67, 70.2), (85.4, 70.2), (106, 68.2), (103.6, 76), (3, 62.4),
               (20, 62.4))
    out += row("tar_ruin", "old_column", M, (121, 61.2), (125.6, 61.2), height=3.2)
    out += row("tar_stump", "old_column", M, (130.2, 61.2), (139.4, 61.2), (220.6, 60.6), (88, 55.4), (91.6, 55.4), (108.4, 55.2), height=1.7)
    out += row("tar_agave", "agave", M, (134.8, 61.6), (144, 62), (219, 63.4), (223.6, 58.8), (236.6, 63), (236.8, 58))
    out += row("cypress_cami", "tree", M, *[(x, 52.2) for x in (92.4, 103.8, 114.6, 128, 146, 164, 182, 200, 236)], variant="cypress")
    out += row("tar_plane", "tree", T, (88, 38), (142.6, 46), (190.8, 44))
    out += row("tar_dalt_seat", "bench", T, (128, 48.7), (146.8, 48.6), (168, 48.6), (195, 48.6), (92, 39.2))
    out += row("tar_dalt_lamp", "lamppost", T, (104.6, 41.2), (145, 41.4), (168, 41.6), (193, 35), (217.4, 41.4), (236, 36))
    out += row("tar_seu_lamp", "lamppost", C, (149, 24), (187, 24))
    out += row("tar_dalt_table", "cafe_table", T, (136, 44.3), (139.4, 45.6), (136.6, 47.6))
    out += row("tar_dalt_chair", "cafe_chair", T, (136.9, 44.8), (138.6, 45), (137.4, 48), (135.6, 47))
    out += row("cypress_dalt", "tree", T, (154, 45.6), (182, 45.6), (201, 17), (207, 17), (201, 28.4),
               (207, 28.4), (216, 17), (222, 17), (228, 17), (234, 17), (234, 24), (222, 45.4), (228, 45.4), (234, 45.4),
               variant="cypress")
    out += row("tar_dalt_column", "old_column", T, (217, 24), (221, 24), (228, 24), height=2.4)
    out += row("tar_pilar", "gothic_pier", T, *[(x, 33.4) for x in (104.6, 110.4, 116.2, 122, 127.8, 133.6, 139.4)])
    out += row("palm_platja", "tree", Y, *[(x, 86.6) for x in (10, 20, 30, 52, 60, 68)], (90, 94.8), (20, 95), (40, 95),
               (56, 95), (120, 70), (126, 74), (226, 104), (237, 104), (237, 92))
    out += row("tar_platja_lamp", "lamppost", Y, (30, 95), (48, 95), (100, 87), (130, 95), (130, 78.6), (237.6, 84))
    out += row("tar_platja_seat", "bench", Y, (25, 95.2), (45, 95.2), (86, 95.2), (124, 107.4), (134, 107.4), (224.4, 88.8))
    out += row("tar_ruin_y", "old_column", Y, (120, 104), (127, 104.6), (227, 92), (223.4, 69.8), (236.6, 71), height=2.0)
    out += row("tar_spina", "old_column", Y, (186, 92.8), (168.6, 92.4), height=1.9)
    out += row("tar_agave_y", "agave", Y, (3, 85), (44, 86.4), (76, 86), (84, 86.2), (93, 86.4), (119, 79), (138, 104), (225, 107), (232, 107),
               (237, 72))
    out += row("tar_pine", "tree", Y, (122, 72), (236, 76), (229, 102), variant="pine")
    out += row("parasol_tar", "parasol", SAND, (8, 101), (15, 105), (22, 100), (28, 105), (43, 102), (50, 105), (72, 105),
               (91, 105.4), (100, 105), (110, 105.4))
    out += row("tar_bar_table", "cafe_table", SAND, (66, 101), (67.4, 104))
    out += row("tar_bar_chair", "cafe_chair", SAND, (66.9, 101.5), (68.2, 103.4), (65.2, 100.6))
    return out


def anchors() -> list[dict]:
    lane = 37.6  # the walk under the arcade, past the colla
    out = [
        anchor("spawn_dog", "start", "Start dog", 38, 14, M),
        anchor("spawn_human", "start", "Start human", 38, 16, M),
        *[anchor(f"route_{n}", "route", label, x, z, y) for n, (label, x, z, y) in enumerate([
            ("Down the Rambla", 38, 76.6, M), ("Along the iron", 98, 76.6, M),
            ("Up through the wall", 98, lane, T), ("Past the colla", 156, lane, T), ("Before the great door", 170, 26.2, C),
            ("Down the steps", 184, lane, T), ("The gardens", 212, lane, T),
            ("Out through the wall", 212, 53.4, M), ("The rim", 230, 53.4, M), ("Down to the arena", 230, 84, Y),
            ("Into the arena", 194, 84, Y), ("On the sand", 178, 92, Y),
        ])],
        anchor("pinya_0", "pinya", "The colla rehearses", 124, 41.4, T),
        anchor("flock_1", "flock", "Rambla pigeons", 45.4, 24.6, M),
        anchor("flock_2", "flock", "Balco pigeons", 56, 70, M),
        anchor("flock_3", "flock", "Cathedral pigeons", 181.5, 24, C),
        anchor("flock_4", "flock", "Arena pigeons", 186, 77.6, Y),
        anchor("place_rambla", "place", "Rambla Nova", 40, 34, M),
        anchor("place_balco", "place", "Balcó del Mediterrani", 46, 77, M),
        anchor("place_placa", "place", "Plaça de les Cols", 128, 40, T),
        anchor("place_seu", "place", "Pla de la Seu", 168, 26, C),
        anchor("place_jardins", "place", "Passeig Arqueològic", 212, 35, T),
        anchor("place_arena", "place", "Amfiteatre", 178, 91, Y),
        # Llista finds (docs/specs/llista.md)
        anchor("find_arcade", "poi", "Under the pointed arches", 137, 32.1, T),
        anchor("find_stones", "poi", "The stones left over", 198, 33.6, T),
        anchor("find_apse", "poi", "Where the altar was", 184.6, 84, Y),
        anchor("cam_tar_balco", "camera", "Balco cam", 60, 90, 12),
        anchor("cam_tar_placa", "camera", "Colla cam", 126, 54, 15),
        anchor("cam_tar_seu", "camera", "Cathedral cam", 160, 48, 19),
        anchor("cam_tar_arena", "camera", "Arena cam", 178, 108, 12),
        anchor("crowd_ped_a_0", "crowd", "Rambla N", 41.6, 13, M),
        anchor("crowd_ped_a_1", "crowd", "Rambla S", 41.6, 34, M),
        anchor("crowd_ped_b_0", "crowd", "Gardens S", 211.5, 34, T),
        anchor("crowd_ped_b_1", "crowd", "Gardens N", 211.5, 14, T),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, beach W", 8, 92.6, Y),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, beach E", 74, 92.6, Y),
    ]
    far = drawn_walk(out, FAR_WALK)
    for corner in far:
        corner["y"] = M if corner["z"] < CLIFF and corner["x"] < 116 or corner["z"] < RIM else Y
    far[4]["y"] = SAND
    return out + far + reverse_walk(out)


def build() -> dict:
    doc = layout("tarragona", "Tarragona", "tarragona", (0, EAST), (2, 170), {
        "surfaces": surfaces(), "parcels": parcels(), "barriers": barriers(), "props": props(), "anchors": anchors(),
    })
    doc["manifest"]["seaLevel"] = SEA
    doc["swim"] = swim((0, EAST), [SWIM], SHORE, SAND, SEA)
    return doc


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
