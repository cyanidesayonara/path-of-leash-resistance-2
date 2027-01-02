"""Generates data/layouts/park_guell.json, the sixth barri
(docs/specs/park-guell.md).

Park Güell as it climbs (242 x 240 m), five levels from the gate up. Where it
was before it grew (decision 55), in the middle:
  - the gate court between its two lodges, with a garden either side
  - the dragon's stairs, up to the hall of columns
  - over the hall, the Plaça de la Natura behind its long mosaic bench
  - the upper garden, with Gaudí's pink house
Round that:
  - the viaduct on its leaning columns, to walk under and over, and behind it
    the top of the park: the path of stone balls and Casa Trias
  - the hill of the three crosses in the west, the Àustria gardens under it
  - in the east the washerwoman's porch, and the school that was Casa Larrard
  - the street outside the gate
"""

import math
from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import PARAPET, RISE, anchor, around, block, ground, layout, level, prop, row, stairs, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "park_guell.json"

STEPS = (14, 26, 12)  # to the hall, to the square, to the garden
GATE = 0.15  # the ground of each level
HALL = level(GATE, STEPS[0])
NATURA = level(HALL, STEPS[1])
GARDEN = level(NATURA, STEPS[2])
TOP = level(GARDEN, 26)  # over the viaduct
CROSS = (level(GARDEN, 14), level(GARDEN, 28))  # the terraces of the three crosses
WEST, EAST, NORTH, SOUTH = 10, 150, 10, 142  # the park's middle
FAR_W, FAR_E, FAR_N, FAR_S = -42, 200, -80, 160  # all of it
VIADUCT = (58, 122)  # x of the bridge, and z of it
VIA_Z = (-14, -4)
VIA_W, VIA_E = (50, 57), (123, 130)  # the stairs either side of it
HILL_1, HILL_2 = ((-36, -4), (14, 48)), ((-29, -11), (18, 36))  # x, z of the two terraces
UP_1, UP_2 = (-23, -17), (-23, -17)  # x of their stairs
LONG_E = (160, 166)  # the long stair's twin in the east
TOP_OAKS = (
    (-38, -76), (-33, -54), (-22, -57), (-18, -38), (-15, -63), (-8, -61), (2, -72), (15, -63), (25, -76),
    (26, -47), (38, -75), (41, -46), (42, -65), (50, -44), (54, -50), (69, -67), (77, -74), (85, -32),
    (95, -47), (112, -76), (114, -33), (120, -48), (121, -64), (128, -73), (142, -65), (149, -63), (151, -54),
    (163, -50), (171, -38), (177, -47), (180, -76), (186, -33), (191, -50), (192, -66),
)  # the wood behind it
PORCH = ((151, 160), (72, 112))  # the washerwoman's porch
SQUARE = (40, 120)  # the plaza's west and east
DECK = (50.5, 109.5)  # the part of it that is the hall's roof
DRAGON_W, DRAGON_E = (72, 77.5), (82.5, 88)
SIDE_W, SIDE_E = (44, 50), (110, 116)
UP_W, UP_E = (56, 62), (98, 104)
LONG = (14, 20)  # the long stair, from the low garden to the high one
FENCE = 0.5  # m, half an arcade's thickness

DRAGONS = ((72, 88), (108, 118))  # the two flights and what is between them

BENCH = 26  # pieces of the mosaic bench
COLUMNS = 11  # a row of the hall, and there are three

FAR_WALK = [
    (161, 123), (163, 122), (156.5, 113), (156.5, 71), (163, 68), (163, 37), (159, 30), (145, 18), (131, 20),
    (126.5, 1), (126.5, -18), (119, -18), (119, -9), (61, -9), (61, -18), (53.5, -18), (53.5, 1), (48, 14), (53, 23),
    (58, 34), (59, 40), (59, 52), (50, 83), (47, 85.5), (47, 104.5), (84.5, 104.5), (84.5, 121), (80, 126),
]


# round the first two rows of the hall's columns, and then out by the east stairs
DRAC_ROUND = [(87.8, 104.3), (87.8, 98.5), (72.2, 98.5), (72.2, 104.3), (90, 104.3), (98, 104.3)]


def surfaces() -> list[dict]:
    return [
        # the paths first: they are laid over the grass
        *around("guell_path_court", (48, 112), (108, SOUTH), GATE, DRAGONS),
        ground("guell_path_w", (WEST, 48), (115, 127), GATE),
        ground("guell_path_e", (112, EAST), (115, 126), GATE),
        ground("guell_path_long", (14, 21), (62, 115), GATE),
        ground("guell_path_pines", (125, 133), (84.5, 89.5), GATE),
        ground("guell_path_top", (12, 148), (24, 33), GARDEN),
        ground("guell_path_top_w", (13.5, 21), (33, 40), GARDEN),
        ground("guell_path_uw", (55, 63), (33, 42), GARDEN),
        ground("guell_path_ue", (97, 105), (33, 42), GARDEN),
        *around("guell_gate", (WEST, EAST), (100, SOUTH), GATE, DRAGONS, ((40, 120), (100, 108))),
        ground("guell_gate_mid", (77.5, 82.5), (114, 118), GATE),
        ground("guell_low_w", (WEST, 39.5), (62, 100), GATE),
        ground("guell_low_e", (120.5, EAST), (62, 100), GATE),
        ground("guell_street", (WEST, EAST), (SOUTH, 149), GATE),
        ground("guell_tier", (77.5, 82.5), (108, 114), HALL - 0.5),
        ground("guell_hall", DECK, (90, 100), HALL),
        ground("guell_hall_court", (44, 116), (100, 108), HALL),
        *around("guell_natura", SQUARE, (42, 88), NATURA, (UP_W, (42, 48.5)), (UP_E, (42, 48.5))),
        ground("guell_natura_n", (50, 110), (88, 90), NATURA),
        ground("guell_natura_w", (40, 44), (88, 100), NATURA),
        ground("guell_natura_e", (116, 120), (88, 100), NATURA),
        ground("guell_deck", DECK, (90, 100), NATURA, deck=True),
        ground("guell_garden", (WEST, EAST), (NORTH, 40), GARDEN),
        ground("guell_garden_m", (39.5, 120.5), (40, 42), GARDEN),
        ground("guell_garden_w", (20, 39.5), (40, 62), GARDEN),
        ground("guell_garden_c", (WEST, 14), (40, 62), GARDEN),
        ground("guell_garden_e", (120.5, EAST), (40, 62), GARDEN),
        stairs("guell_stair_dw", DRAGON_W, 118, 108, GATE, STEPS[0], 0.6),
        stairs("guell_stair_de", DRAGON_E, 118, 108, GATE, STEPS[0], 0.6),
        stairs("guell_stair_w", SIDE_W, 100, 88, HALL, STEPS[1], 0.4),
        stairs("guell_stair_e", SIDE_E, 100, 88, HALL, STEPS[1], 0.4),
        stairs("guell_stair_uw", UP_W, 48.5, 42, NATURA, STEPS[2], 0.5),
        stairs("guell_stair_ue", UP_E, 48.5, 42, NATURA, STEPS[2], 0.5),
        stairs("guell_stair_long", LONG, 62, 40, GATE, sum(STEPS), 0.42),
    ]


def new_surfaces() -> list[dict]:
    mound = (HILL_1, ((UP_1[0], UP_1[1]), (48, 53.6)))
    return [
        # the paths, over the grass
        ground("guell_path_far_e", (EAST, 163), (115, 126), GATE),
        ground("guell_path_porch", (150, 166), (62, 115), GATE),
        ground("guell_path_far_top", (148, 166), (24, 33), GARDEN),
        ground("guell_path_far_top2", (159, 166), (33, 40), GARDEN),
        ground("guell_path_north", (44, 136), (2, 8), GARDEN),
        ground("guell_path_north_e", (128, 136), (8, 24), GARDEN),
        ground("guell_path_north_w", (44, 51), (8, 24), GARDEN),
        ground("guell_path_west", (-24, 12), (54, 59), GARDEN),
        ground("guell_path_west_n", (5, 12), (24, 54), GARDEN),
        ground("guell_path_balls", (36, 144), (-26, -18), TOP),
        ground("guell_path_trias", (-10, 36), (-26, -20), TOP),
        ground("guell_path_wood_w", (30, 35), (-60, -26), TOP),
        ground("guell_path_wood_n", (35, 145), (-60, -55), TOP),
        ground("guell_path_wood_e", (140, 145), (-55, -26), TOP),
        ground("guell_path_austria", (-34, WEST), (115, 121), GATE),
        ground("guell_path_austria_n", (-16, -10), (70, 115), GATE),
        # the gardens
        ground("guell_low_far_w", (FAR_W, WEST), (62, SOUTH), GATE),
        ground("guell_low_far_e", (EAST, FAR_E), (62, SOUTH), GATE),
        *around("guell_garden_far_w", (FAR_W, WEST), (NORTH, 62), GARDEN, mound[0], mound[1]),
        *around("guell_garden_far_e", (EAST, FAR_E), (NORTH, 62), GARDEN, (LONG_E, (40, 62))),
        ground("guell_garden_n", (FAR_W, VIA_W[0]), (VIA_Z[0], NORTH), GARDEN),
        *around("guell_garden_nm", (VIA_W[0], VIA_E[1]), (VIA_Z[0], NORTH), GARDEN,
                (VIA_W, (VIA_Z[0], -3.6)), (VIA_E, (VIA_Z[0], -3.6))),
        ground("guell_garden_ne", (VIA_E[1], FAR_E), (VIA_Z[0], NORTH), GARDEN),
        ground("guell_top", (FAR_W, FAR_E), (FAR_N, VIA_Z[0]), TOP),
        ground("guell_viaduct", VIADUCT, VIA_Z, TOP, deck=True),
        *around("guell_cross_low", *HILL_1, CROSS[0], HILL_2, (UP_2, (36, 41.6))),
        ground("guell_cross_top", *HILL_2, CROSS[1]),
        stairs("guell_stair_x1", UP_1, 53.6, 48, GARDEN, 14, 0.4),
        stairs("guell_stair_x2", UP_2, 41.6, 36, CROSS[0], 14, 0.4),
        stairs("guell_stair_vw", VIA_W, -3.6, VIA_Z[0], GARDEN, 26, 0.4),
        stairs("guell_stair_ve", VIA_E, -3.6, VIA_Z[0], GARDEN, 26, 0.4),
        stairs("guell_stair_long_e", LONG_E, 62, 40, GATE, sum(STEPS), 0.42),
        ground("guell_street_far", (FAR_W, FAR_E), (149, 152), GATE),
        ground("guell_street_w", (FAR_W, WEST), (SOUTH, 149), GATE),
        ground("guell_street_e", (EAST, FAR_E), (SOUTH, 149), GATE),
    ]


def new_barriers() -> list[dict]:
    garden, top = GARDEN + PARAPET, TOP + PARAPET
    vw, ve = VIADUCT
    back, front = VIA_Z
    out = [
        # the viaduct: the hill behind it, its beam and its parapet
        low_wall("via_back", GARDEN, TOP - 0.2, (vw, back), (ve, back)),
        wall("via_beam", "viaduct_beam", TOP - 1.0, TOP, (vw, front + 0.4), (ve, front + 0.4)),
        arcade("via_edge", TOP, top, (vw - 0.5, front - 0.5), (ve + 0.5, front - 0.5)),
        arcade("via_w_in", GARDEN, top, (vw - 0.5, back), (vw - 0.5, front)),
        arcade("via_e_in", GARDEN, top, (ve + 0.5, back), (ve + 0.5, front)),
        arcade("via_w_out", GARDEN, top, (VIA_W[0] - 0.5, back), (VIA_W[0] - 0.5, front)),
        arcade("via_e_out", GARDEN, top, (VIA_E[1] + 0.5, back), (VIA_E[1] + 0.5, front)),
        arcade("top_w", GARDEN, top, (FAR_W, back + 0.5), (VIA_W[0] - 1, back + 0.5)),
        arcade("top_e", GARDEN, top, (VIA_E[1] + 1, back + 0.5), (FAR_E, back + 0.5)),
        # the garden over the low ground, further out
        arcade("garden_far_w", 0, garden, (FAR_W, 62), (WEST, 62)),
        arcade("garden_far_e1", 0, garden, (EAST, 62), (LONG_E[0] - 1, 62)),
        arcade("garden_far_e2", 0, garden, (LONG_E[1] + 1, 62), (FAR_E, 62)),
        arcade("long_far_w", 0, garden, (LONG_E[0] - 0.5, 40), (LONG_E[0] - 0.5, 62)),
        arcade("long_far_e", 0, garden, (LONG_E[1] + 0.5, 40), (LONG_E[1] + 0.5, 62)),
        # the park's own edge
        arcade("edge_far_n", TOP, TOP + 2.6, (FAR_W, FAR_N + 0.5), (FAR_E, FAR_N + 0.5)),
        arcade("edge_far_nw", TOP, TOP + 1.4, (FAR_W + 0.5, FAR_N), (FAR_W + 0.5, back)),
        arcade("edge_far_ne", TOP, TOP + 1.4, (FAR_E - 0.5, FAR_N), (FAR_E - 0.5, back)),
        arcade("edge_far_w", GARDEN, GARDEN + 1.4, (FAR_W + 0.5, back + 1), (FAR_W + 0.5, 61.5)),
        arcade("edge_far_e", GARDEN, GARDEN + 1.4, (FAR_E - 0.5, back + 1), (FAR_E - 0.5, 61.5)),
        arcade("edge_far_w_low", 0, 1.9, (FAR_W + 0.5, 62.5), (FAR_W + 0.5, SOUTH)),
        arcade("edge_far_e_low", 0, 1.9, (FAR_E - 0.5, 62.5), (FAR_E - 0.5, SOUTH)),
        arcade("edge_far_sw", 0, 2.6, (FAR_W, SOUTH - 0.5), (WEST - 1, SOUTH - 0.5)),
        arcade("edge_far_se", 0, 2.6, (EAST + 1, SOUTH - 0.5), (FAR_E, SOUTH - 0.5)),
        # the porch: the hill it leans on, and the wave over it
        low_wall("porch_back", GATE, GATE + 5.2, (PORCH[0][1] + 0.4, PORCH[1][0]), (PORCH[0][1] + 0.4, PORCH[1][1])),
        wall("porch_wave", "wave_vault", GATE + 3.0, GATE + 5.6, (155.5, PORCH[1][0]), (155.5, PORCH[1][1])),
    ]
    # the three crosses' two terraces, open where the stairs come up
    for n, (((x0, x1), (z0, z1)), low, up) in enumerate(((HILL_1, GARDEN, UP_1), (HILL_2, CROSS[0], UP_2)), 1):
        high = CROSS[n - 1] + 0.5
        out += [arcade(f"cross_{n}_n", low, high, (x0, z0 + 0.5), (x1, z0 + 0.5)),
                arcade(f"cross_{n}_w", low, high, (x0 + 0.5, z0 + 1), (x0 + 0.5, z1)),
                arcade(f"cross_{n}_e", low, high, (x1 - 0.5, z0 + 1), (x1 - 0.5, z1)),
                arcade(f"cross_{n}_sw", low, high, (x0 + 1, z1 - 0.5), (up[0] - 0.5, z1 - 0.5)),
                arcade(f"cross_{n}_se", low, high, (up[1] + 0.5, z1 - 0.5), (x1 - 1, z1 - 0.5))]
        for side, x in (("w", up[0] - 0.25), ("e", up[1] + 0.25)):
            out += [low_wall(f"cross_{n}_up_{side}", low, high, (x, z1 - 1), (x, z1 + 2.6)),
                    low_wall(f"cross_{n}_foot_{side}", low, low + 1.5, (x, z1 + 2.6), (x, z1 + 5.8))]
    n = 0
    for kind, y, tall, lines in [
        ("hedge", GATE, 1.0, [((-34, 74), (-20, 74)), ((-34, 84), (-20, 84)), ((-34, 94), (-20, 94)),
                              ((-34, 104), (-20, 104)), ((-6, 74), (6, 74)), ((-6, 84), (6, 84)),
                              ((-6, 94), (6, 94)), ((-6, 104), (6, 104)), ((170, 130), (194, 130)),
                              ((170, 100), (194, 100))]),
        ("border", GATE, 0.45, [((-34, 113), (-18, 113)), ((-8, 113), (8, 113)), ((-34, 124), (-4, 124)),
                                ((170, 127), (194, 127)), ((170, 97), (194, 97))]),
        ("border", TOP, 0.45, [((64, -16), (78, -16)), ((82, -16), (98, -16)), ((102, -16), (116, -16)),
                               ((40, -29), (70, -29)), ((80, -29), (110, -29))]),
        ("border", GARDEN, 0.45, [((60, 10), (76, 10)), ((84, 10), (110, 10)), ((170, 36), (190, 36))]),
    ]:
        for a, b in lines:
            n += 1
            out.append(wall(f"guell_far_{kind}_{n}", kind, y, y + tall, a, b))
    return out


def new_props() -> list[dict]:
    out = [
        prop("guell_cross_w", "stone_cross", -24, 24, CROSS[1], height=4.2),
        prop("guell_cross_c", "stone_cross", -20, 21.5, CROSS[1], height=5.0),
        prop("guell_cross_e", "stone_cross", -16, 24, CROSS[1], height=4.2),
        prop("guell_view_cross", "viewfinder", -14, 33, CROSS[1]),
        prop("guell_bed_larrard", "flower_bed", 159, 117.5, GATE),
        prop("guell_bin_porch", "bin", 165, 110, GATE),
        prop("guell_stall_austria", "candy_cart", -4, 124, GATE, yaw=180),
        prop("guell_bench_top_1", "bench", 74, -27.6, TOP, yaw=180),
        prop("guell_bench_top_2", "bench", 114, -24.6, TOP, yaw=180),
    ]
    # two rows of columns under the viaduct, the front one leaning out
    for i in range(11):
        x = VIADUCT[0] + 2 + 6 * i
        out.append(prop(f"via_front_{i + 1}", "leaning_column", x, VIA_Z[1] - 0.6, GARDEN, height=3.1))
        out.append(prop(f"via_mid_{i + 1}", "leaning_column", x, VIA_Z[0] + 4.6, GARDEN, height=3.9))
    for i in range(7):
        out.append(prop(f"porch_{i + 1}", "leaning_column", 151.6, round(PORCH[1][0] + 1 + 6.3 * i, 1), GATE, height=3.0, yaw=-90))
    out += row("guell_ball", "stone_ball", TOP, *[(x, -17.4) for x in range(40, 145, 8) if not (49 < x < 58 or 117 < x < 131)])
    out += row("guell_ball_n", "stone_ball", TOP, *[(x, -26.6) for x in range(36, 145, 9)])
    out += row("guell_pine_top", "tree", TOP, (44, -34), (58, -40), (72, -35), (88, -42), (102, -35), (118, -40),
               (134, -34), (150, -44), (164, -30), (180, -40), (192, -24), (28, -36), (-4, -34), (-18, -30), (-32, -40),
               (156, -66), (184, -62), (-30, -64), (-10, -70), (12, -72), (48, -72), (96, -74), (142, -74), variant="pine")
    out += row("guell_oak_top", "tree", TOP, *TOP_OAKS, variant="oak")
    out += row("guell_pine_far", "tree", GARDEN, (-36, 2), (-14, 4), (6, -6), (24, 4), (36, -4), (150, 2), (168, -4),
               (186, 6), (160, 14), (178, 18), (194, 30), (174, 46), (190, 52), (154, 48), (-38, 24), (-38, 44), (0, 20),
               (-2, 40), (-34, 57), variant="pine")
    out += row("guell_pine_low_e", "tree", GATE, (172, 118), (184, 122), (194, 112), (174, 136), (190, 136), (156, 134),
               (194, 68), (168, 92), variant="pine")
    out += row("guell_cherry", "tree", GATE, *[(x, z) for z in (79, 89, 99, 109) for x in (-31, -24, -3, 4)],
               variant="cherry")
    out += row("guell_agave_far", "agave", GARDEN, (66, 7), (80, 9), (100, 7), (116, 9), (140, 12), (172, 30), (184, 40),
               (-8, 8), (18, 8))
    out += row("guell_agave_top", "agave", TOP, (66, -14.8), (74, -14.8), (106, -14.8), (114, -14.8), (30, -30),
               (146, -30))
    out += row("guell_lamp_top", "lamppost", TOP, (46, -27), (90, -27.4), (134, -27), (12, -27))
    out += row("guell_lamp_far", "lamppost", GARDEN, (47, 9), (137.6, 14), (158, 32), (3, 34))
    out += row("guell_lamp_low_far", "lamppost", GATE, (146, 126.6), (165, 108), (165, 78), (-9, 90), (-20, 122.4))
    out += row("guell_bench_far", "bench", GATE, (-28, 122.6), (-20, 113.8), (164.8, 96), (164.8, 86))
    return out


def new_anchors() -> list[dict]:
    return [
        anchor("place_portic", "place", "Pòrtic de la Bugadera", 155.5, 92, GATE),
        anchor("place_larrard", "place", "Casa Larrard", 168, 82, GATE),
        anchor("place_viaducte", "place", "Pont de Dalt", 90, -10, TOP),
        anchor("place_trias", "place", "Casa Trias", 4, -30, TOP),
        anchor("place_creus", "place", "Turó de les Tres Creus", -20, 30, CROSS[1]),
        anchor("place_austria", "place", "Jardins d'Àustria", -13, 96, GATE),
        anchor("cam_guell_via", "camera", "Viaduct cam", 90, 8, GARDEN + 7),
        anchor("cam_guell_porch", "camera", "Porch cam", 162, 124, GATE + 7),
        anchor("crowd_ped_t_0", "crowd", "Path of balls W", 40, -23, TOP),
        anchor("crowd_ped_t_1", "crowd", "Path of balls E", 142, -23, TOP),
    ]


def arcade(wid: str, low: float, high: float, *points: tuple) -> dict:
    return wall(wid, "arcade_wall", low, high, *points)


def low_wall(wid: str, low: float, high: float, *points: tuple) -> dict:
    return wall(wid, "retaining_wall", low, high, *points)


def bench() -> list[dict]:
    """The bench as one long wave along the hall's front, from west to east."""
    lo, hi = DECK[0] + 0.7, DECK[1] - 0.7
    at = [(lo + (hi - lo) * k / BENCH, 99.0 + 0.65 * math.sin(k / BENCH * math.tau * 5)) for k in range(BENCH + 1)]
    return [wall(f"trencadis_bench_{k + 1}", "mosaic_bench", NATURA, NATURA + 1.0,
                 (round(at[k][0], 2), round(at[k][1], 2)), (round(at[k + 1][0], 2), round(at[k + 1][1], 2)))
            for k in range(BENCH)]


def barriers() -> list[dict]:
    a, b = SQUARE[0] - FENCE, SQUARE[1] + FENCE
    natura, garden = NATURA + PARAPET, GARDEN + PARAPET
    out = [
        # round the plaza, and the hall under it
        arcade("natura_w", 0, natura, (a, 62), (a, 100.5)),
        arcade("natura_e", 0, natura, (b, 62), (b, 100.5)),
        arcade("natura_sw", 0, natura, (40, 100.5), (44, 100.5)),
        arcade("natura_se", 0, natura, (116, 100.5), (120, 100.5)),
        low_wall("hall_back", HALL, NATURA - 0.2, (DECK[0], 90), (DECK[1], 90)),
        wall("hall_front", "hall_front", NATURA - 1.05, NATURA, (DECK[0], 100.4), (DECK[1], 100.4)),
        # up either side of the hall
        low_wall("side_w_in", HALL, natura, (50.25, 90), (50.25, 100)),
        low_wall("side_e_in", HALL, natura, (109.75, 90), (109.75, 100)),
        low_wall("side_w_out", HALL, natura, (43.75, 90), (43.75, 100)),
        low_wall("side_e_out", HALL, natura, (116.25, 90), (116.25, 100)),
        # the hall's court, over the gate's
        low_wall("court_w", GATE, HALL + PARAPET, (43.75, 101), (43.75, 108.25)),
        low_wall("court_e", GATE, HALL + PARAPET, (116.25, 101), (116.25, 108.25)),
        arcade("court_sw", 0, HALL + PARAPET, (43.5, 108.5), (72, 108.5)),
        arcade("court_se", 0, HALL + PARAPET, (88, 108.5), (116.5, 108.5)),
        low_wall("dragon_out_w", GATE, HALL + 0.5, (71.75, 109), (71.75, 114)),
        low_wall("dragon_out_e", GATE, HALL + 0.5, (88.25, 109), (88.25, 114)),
        low_wall("dragon_in_w", GATE, HALL + 0.3, (77.75, 108.25), (77.75, 114)),
        low_wall("dragon_in_e", GATE, HALL + 0.3, (82.25, 108.25), (82.25, 114)),
        low_wall("dragon_side_w", GATE, GATE + 0.8, (78, 117.6), (79.2, 117.6)),
        low_wall("dragon_side_e", GATE, GATE + 0.8, (80.8, 117.6), (82, 117.6)),
        low_wall("dragon_tier", GATE, HALL - 0.2, (78, 114), (82, 114)),
        wall("dragon_top", "guardrail", HALL, HALL + 0.65, (77.75, 108.2), (82.25, 108.2)),
        # the garden over the plaza
        arcade("garden_w", NATURA, garden, (a, 41.5), (a, 62)),
        arcade("garden_e", NATURA, garden, (b, 41.5), (b, 62)),
        arcade("garden_sw", 0, garden, (21, 62), (a, 62)),
        arcade("garden_sc", 0, garden, (WEST, 62), (13, 62)),
        arcade("garden_se", 0, garden, (b, 62), (EAST, 62)),
        arcade("garden_nw", NATURA, garden, (SQUARE[0], 41.5), (UP_W[0] - 0.5, 41.5)),
        arcade("garden_n", NATURA, garden, (UP_W[1] + 0.5, 41.5), (UP_E[0] - 0.5, 41.5)),
        arcade("garden_ne", NATURA, garden, (UP_E[1] + 0.5, 41.5), (SQUARE[1], 41.5)),
        arcade("long_w", 0, garden, (13.5, 40), (13.5, 62)),
        arcade("long_e", 0, garden, (20.5, 40), (20.5, 62)),
        # the park's own edge
        arcade("edge_sw", 0, 2.6, (WEST - 1, SOUTH - 0.5), (58.5, SOUTH - 0.5)),
        arcade("edge_se", 0, 2.6, (101.5, SOUTH - 0.5), (EAST + 1, SOUTH - 0.5)),
        wall("gate_w", "rail_fence", GATE, 2.6, (71.5, SOUTH - 0.5), (77, SOUTH - 0.5)),
        wall("gate_m", "rail_fence", GATE, 3.2, (77, SOUTH - 0.5), (83, SOUTH - 0.5)),
        wall("gate_e", "rail_fence", GATE, 2.6, (83, SOUTH - 0.5), (88.5, SOUTH - 0.5)),
    ]
    for side, x in [("uw_a", UP_W[0] - 0.25), ("uw_b", UP_W[1] + 0.25), ("ue_a", UP_E[0] - 0.25),
                    ("ue_b", UP_E[1] + 0.25)]:
        out += [low_wall(f"up_{side}", NATURA, GARDEN + 0.5, (x, 42), (x, 46)),
                low_wall(f"up_{side}_low", NATURA, NATURA + 1.3, (x, 46), (x, 49))]
    for side, x in [("ow", 71.75), ("iw", 77.75), ("ie", 82.25), ("oe", 88.25)]:
        out += [low_wall(f"dragon_foot_{side}", GATE, GATE + 1.7, (x, 114), (x, 115.7)),
                low_wall(f"dragon_toe_{side}", GATE, GATE + 1.05, (x, 115.7), (x, 117.4))]
    return out + bench() + planted() + new_barriers()


def planted() -> list[dict]:
    """Hedges and borders: the gardens either side of the gate and above."""
    out = []
    n = 0
    for kind, y, tall, lines in [
        ("hedge", GATE, 1.1, [
            ((26, 70), (26, 84)), ((26, 88), (26, 104)), ((26, 70), (35, 70)), ((26, 104), (35, 104)),
            ((26, 113), (56, 113)), ((26, 129), (56, 129)),
            ((134, 70), (134, 84)), ((134, 88), (134, 104)), ((125, 70), (134, 70)), ((125, 104), (134, 104)),
            ((104, 113), (134, 113)), ((104, 133), (134, 133)), ((142, 68), (142, 108)),
        ]),
        ("border", GATE, 0.45, [
            ((29, 76), (36, 76)), ((29, 82), (36, 82)), ((29, 92), (36, 92)), ((29, 98), (36, 98)),
            ((28, 111), (54, 111)), ((28, 131), (54, 131)),
            ((124, 76), (131, 76)), ((124, 82), (131, 82)), ((124, 92), (131, 92)), ((124, 98), (131, 98)),
            ((106, 111), (132, 111)), ((106, 135), (132, 135)), ((139, 70), (139, 86)), ((139, 90), (139, 106)),
        ]),
        ("border", HALL - 0.5, 0.45, [((78.9, 111), (81.1, 111))]),
        ("border", NATURA, 0.45, [
            ((42, 68), (42, 84)), ((118, 78), (118, 86)), ((44, 44), (54, 44)), ((64.5, 44), (76, 44)),
            ((84, 44), (95.5, 44)), ((106.5, 44), (117, 44)),
            # islands of green on the sand, a palm in each
            ((56, 73), (64, 73)), ((97, 73.5), (105, 73.5)), ((76, 56), (84, 56)), ((60, 84.5), (67, 84.5)),
            ((92, 85), (99, 85)),
        ]),
        ("hedge", GARDEN, 1.0, [
            ((24, 14), (46, 14)), ((52, 14), (74, 14)), ((86, 14), (108, 14)),
            ((26, 46), (34, 46)), ((26, 56), (34, 56)), ((66, 38.5), (94, 38.5)),
            ((124, 40), (148, 40)), ((148, 26), (148, 40)),
        ]),
        ("border", GARDEN, 0.45, [
            ((24, 16), (46, 16)), ((52, 16), (74, 16)), ((86, 16), (108, 16)),
            ((26, 49), (34, 49)), ((26, 53), (34, 53)), ((68, 36.5), (92, 36.5)), ((124, 43), (136, 43)),
        ]),
    ]:
        for a, b in lines:
            n += 1
            out.append(wall(f"guell_{kind}_{n}", kind, y, y + tall, a, b))
    return out


def props() -> list[dict]:
    out = [
        prop("guell_dragon", "dragon", 80, 116.2, GATE),
        # where the walks call
        prop("palm_guell_nw", "tree", 70, 61, NATURA),
        prop("palm_guell_sw", "tree", 57, 106.5, HALL),
        prop("palm_guell_se", "tree", 91, 121, GATE),
        prop("guell_pine_w", "tree", 70, 121, GATE, variant="pine"),
        prop("guell_pine_e", "tree", 104, 32, GARDEN, variant="pine"),
        prop("guell_bed_w", "flower_bed", 54, 87.5, NATURA),
        prop("guell_bed_e", "flower_bed", 116.5, 68, NATURA),
        prop("guell_bin_1", "bin", 48, 83, NATURA),
        # the plaza: palms, a stall, somewhere to sit and to look
        prop("guell_stall", "candy_cart", 82, 70, NATURA, yaw=20),
        prop("guell_view_w", "viewfinder", 42, 96, NATURA),
        prop("guell_view_e", "viewfinder", 118, 96, NATURA),
        prop("guell_cafe_t1", "cafe_table", 46, 73, NATURA),
        prop("guell_cafe_t2", "cafe_table", 46, 77, NATURA),
        prop("guell_cup_1", "cup", 46.1, 73, NATURA + 0.75),
        prop("guell_bin_2", "bin", 90, 139, GATE),
    ]
    out += row("palm_plaza", "tree", NATURA, (48, 54), (78, 56), (82, 56), (92, 53), (112, 54),
               (58, 73), (62, 73), (99, 73.5), (103, 73.5), (63.5, 84.5), (95.5, 85))
    out += row("palm_gate", "tree", GATE, (64, 113), (96, 113), (55, 120), (105, 121))
    out += row("palm_hall", "tree", HALL, (103, 106.5))
    out += row("guell_lamp", "lamppost", NATURA, (54, 58), (106, 58), (72, 72), (88, 76), (54, 80), (106, 82))
    out += row("guell_lamp_low", "lamppost", GATE, (68, 128), (92, 128), (40, 121), (24, 104), (120, 123))
    out += row("guell_lamp_up", "lamppost", GARDEN, (46, 33), (80, 33), (112, 35), (24, 34))
    out += row("guell_pine_low", "tree", GATE, (31, 73), (31, 87), (31, 101), (23, 79), (23, 95), (36, 125),
               (48, 117), (129, 73), (129, 87), (129, 101), (137, 79), (137, 97), (112, 117), (124, 127), (140, 116),
               (146, 90), (146, 126), (22, 134), (44, 135), (108, 137), variant="pine")
    out += row("guell_pine_up", "tree", GARDEN, (30, 20), (42, 22), (56, 21), (70, 20), (90, 21), (104, 20),
               (116, 24), (26, 39), (30, 51), (23, 59), (52, 35), (126, 58), (146, 56), (144, 20), (68, 34),
               variant="pine")
    out += row("guell_agave", "agave", GATE, (29, 79), (34, 87), (36, 79), (131, 79), (126, 87), (124, 95), (45, 124),
               (52, 120), (110, 129), (118, 119), (60, 116), (100, 117), (144, 72))
    out += row("guell_agave_up", "agave", GARDEN, (36, 19), (62, 19), (98, 18), (76, 33), (88, 34), (30, 58), (124, 60))
    out += row("guell_bench_up", "bench", GARDEN, (48, 19), (86, 19), (112, 30))
    out += row("guell_bench_low", "bench", GATE, (30, 106), (130, 107), (44, 127.5))
    out += row("guell_pot", "flower_pot", NATURA, (47, 71), (47, 79), (83.5, 71))
    named = {(2, 0): "guell_pillar_w", (5, 0): "guell_pillar_c", (8, 0): "guell_pillar_e"}
    for i in range(COLUMNS):
        for j, z in enumerate([100.5, 96.6, 92.7]):
            out.append(prop(named.get((i, j), f"hall_{i}_{j}"), "hall_column", 54 + 5.2 * i, z, HALL,
                            height=round(NATURA - HALL - (1.05 if j == 0 else 0.3), 2)))
    return out


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 78, 126, GATE),
        anchor("spawn_human", "start", "Start human", 80, 126, GATE),
        # in at the gate, up past the dragon, round the plaza and down
        anchor("route_0", "route", "Foot of the dragon's stairs", 74, 121, GATE),
        anchor("route_1", "route", "Hall of columns", 74, 104.5, HALL),
        anchor("route_2", "route", "West stairs", 47, 104.5, HALL),
        anchor("route_3", "route", "Natura, west", 47, 86, NATURA),
        anchor("route_4", "route", "The bench, west", 58, 95.5, NATURA),
        anchor("route_5", "route", "The bench, east", 100, 95.5, NATURA),
        anchor("route_6", "route", "Natura, the palms", 72, 64, NATURA),
        anchor("route_7", "route", "Natura, north-east", 113, 64, NATURA),
        anchor("route_8", "route", "East stairs", 113, 86, NATURA),
        anchor("route_9", "route", "Hall, east", 113, 104.5, HALL),
        anchor("route_10", "route", "Over the dragon", 84.5, 104.5, HALL),
        anchor("route_11", "route", "Gate court", 84.5, 121, GATE),
        anchor("flock_natura", "flock", "Natura pigeons", 82, 88, NATURA),
        anchor("flock_palms", "flock", "Palm pigeons", 96, 70.2, NATURA),
        anchor("flock_stairs", "flock", "Stair pigeons", 88.8, 124.6, GATE),
        anchor("place_natura", "place", "Plaça de la Natura", 80, 78, NATURA),
        anchor("place_dragon", "place", "Escalinata del Drac", 80, 119, GATE),
        anchor("place_pavilions", "place", "Pavellons del Park Güell", 80, 134, GATE),
        anchor("place_hall", "place", "Sala Hipòstila", 80, 101, HALL),
        anchor("place_garden", "place", "Viaducte", 80, 24, GARDEN),
        # Llista finds (docs/specs/llista.md): off the route, in reach of the leash
        anchor("find_parakeets", "poi", "Parakeets' palm", 70, 62.4, NATURA),
        anchor("find_columns", "poi", "Among the columns", 69.6, 98.4, HALL),
        anchor("find_viaduct", "poi", "Terrace edge by the viaduct", 117.6, 74, NATURA),
        anchor("cam_guell_s", "camera", "Gate cam", 80, 139, GATE + 8),
        anchor("cam_guell_nw", "camera", "Natura NW cam", 44, 46, NATURA + 7),
        anchor("cam_guell_ne", "camera", "Natura NE cam", 116, 46, NATURA + 7),
        anchor("crowd_ped_a_0", "crowd", "Terrace visitors W", 60, 79, NATURA),
        anchor("crowd_ped_a_1", "crowd", "Terrace visitors E", 108, 79, NATURA),
        anchor("crowd_walker_a_0", "crowd", "Park dog walker W", 62, 125, GATE),
        anchor("crowd_walker_a_1", "crowd", "Park dog walker E", 102, 125, GATE),
        # Human Look-Up musicians
        anchor("musician_natura_w", "musician", "Natura guitarist", 64, 92, NATURA),
        anchor("musician_natura_e", "musician", "Terrace busker", 96, 88, NATURA),
        # Floating L-E-A-S-H letters from the gate across Plaça de la Natura
        anchor("letter_l", "letter", "L", 74, 121, GATE),
        anchor("letter_e", "letter", "E", 58, 95.5, NATURA),
        anchor("letter_a", "letter", "A", 72, 64, NATURA),
        anchor("letter_s", "letter", "S", 100, 95.5, NATURA),
        anchor("letter_h", "letter", "H", 84.5, 121, GATE),
        # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
        anchor("pest_natura_nw_pickpocket", "pickpocket", "Pickpocket by the Natura palms", 69, 64, NATURA),
        anchor("pest_natura_ne_pickpocket", "pickpocket", "Pickpocket on the north terrace", 109, 62, NATURA),
        anchor("pest_gate_dog", "pest_dog", "Unfriendly dog by the gate", 72, 125, GATE),
        anchor("pest_east_stairs_dog", "pest_dog", "Unfriendly dog by the east stairs", 109, 84, NATURA),
    ]
    out += new_anchors()
    far = drawn_walk(out, FAR_WALK)
    for a in far:
        a["y"] = height_at(a["x"], a["z"])
    return out + far + reverse_walk(out) + bout()


def bout() -> list[dict]:
    """El Drac (docs/specs/bosses.md): the plinth he left, the column he ends up
    on, and your human's round of the hall; the last two points lead home."""
    return [
        anchor("drac_home", "boss", "El Drac: his plinth", 80, 116.2, GATE),
        anchor("drac_column", "boss", "El Drac: his column", 80, 100.5, HALL),
        anchor("bout_dog", "spawn", "El Drac: dog start", 74.2, 105.4, HALL),
        anchor("bout_human", "spawn", "El Drac: human start", 72.2, 104.3, HALL),
        *[anchor(f"bout_{n}", "poi", f"El Drac: round the columns {n}", x, z, HALL)
          for n, (x, z) in enumerate(DRAC_ROUND)],
    ]


def height_at(x: float, z: float) -> float:
    """The ground at a corner of a walk: never on the steps themselves."""
    if z <= VIA_Z[0] or (z < VIA_Z[1] and VIADUCT[0] <= x <= VIADUCT[1]):
        return TOP
    if z > 108 or (z >= 62 and not SQUARE[0] <= x <= SQUARE[1]):
        return GATE
    if z >= 100:
        return HALL
    if z >= 42 and SQUARE[0] <= x <= SQUARE[1]:
        return NATURA
    return GARDEN


def build() -> dict:
    parcels = [
        block("guell_house_w", (59, 71), (131.5, 141), GATE, 2, "#c9a774", "-z", "+z", "+x", "-x"),
        block("guell_house_e", (89, 101), (131.5, 141), GATE, 2, "#b8935f", "-z", "+z", "+x", "-x"),
        block("guell_casa_gaudi", (128, 140), (22, 32), GARDEN, 3, "#d99a86", "+z", "-x"),
        block("guell_casa_trias", (-6, 14), (-50, -36), TOP, 3, "#d8c39a", "+z", "+x", "-x"),
        block("guell_larrard", (172, 192), (74, 90), GATE, 3, "#e0c49c", "-x", "+z", "-z"),
        *[block(f"guell_olot_{n}", (x, x + 30.25), (152, FAR_S), GATE, 2 + n % 3, color, "-z")
          for n, (x, color) in enumerate(zip([FAR_W + 30.25 * k for k in range(8)],
                                             ["#d8bd8c", "#e2cdb0", "#c9a774", "#dcb8a0"] * 2), 1)],
    ]
    return layout("park_guell", "Park Güell", "park_guell", (FAR_W, FAR_E), (FAR_N, FAR_S), {
        "surfaces": surfaces() + new_surfaces(), "parcels": parcels, "barriers": barriers(), "props": props() + new_props(), "anchors": anchors(),
    })


def main() -> None:
    assert RISE * STEPS[1] > 3.9  # room to stand under the plaza
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
