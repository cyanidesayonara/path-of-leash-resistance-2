"""Generates data/layouts/barceloneta.json (M5 Season 1: second playable barri).

Barceloneta in TownMapV2 format (242 x 285 m, open to the sea in the south and
to the harbor in the west; docs/specs/barceloneta.md). First the beach, the
promenade and the square, where they were before it grew (decision 55):
  - Tight fisherfolk apartment blocks north of Passeig Marítim (Carrer de Sant
    Carles and Carrer de l'Almirall Cervera opening onto Plaça de la Barceloneta)
  - Panot-paved Passeig Marítim seafront promenade with palms, lamps, benches
  - Golden Platja de la Barceloneta beach sand with xiringuito terrace & beach
    volleyball net (overhead bar snag)
  - Turquoise Mediterranean sea band along the open south diorama plinth
Then what grew round it:
  - Passeig de Joan de Borbó down the harbor side, boats moored along it, the
    fishermen's dock with its clock tower, the cable car's tower at the end
  - the fishermen's grid north of the square: long thin blocks, thin streets
  - the market on its own square, and on the beach the cubes and the fish
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_parts import anchor, block, ground, prop, row, swim, wall
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "barceloneta.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
# It turns at the dock's mouth, not out on the dock: a human pulled past the
# corner would push at the quay's rail to get there.
FAR_WALK = [
    (-28, 79), (-28, -34), (-33, -48), (-27, -34), (-17, -32), (0, -32), (90, -32), (100, -32),
    (90, -12), (90, 40), (87, 45), (80, 62), (80, 79),
]

WEST, EAST = -62, 180
NORTH, SOUTH = -100, 185
SHORE = 119  # z, where the flat sand ends; the sea is 9 m on
SWIM = [(-55, 178)]  # x, the sea open to swimmers, from the breakwater on
QUAY = (-36, -12)  # x, Passeig de Joan de Borbó
DOCK = (-62, -38)  # z, the fishermen's dock, out into the harbor
ROWS = ((-72, -36), (-28, 2))  # z, the two rows of thin blocks
THIN = ((15, 28), (34, 47), (53, 66), (72, 85))  # x, the thin blocks
FONT = ((95, 150), (-60, -14))  # the market's square

Y = 0.15  # promenade & plaza paving elevation (m)
SAND_Y = 0.08  # beach sand slightly below promenade kerb
SEA_Y = -1.3  # the Mediterranean, deep enough to swim in
PORT_Y = 0.03  # the harbor, up to its quays
BED = -2.2


def beds() -> list[dict]:
    """Flowers and hedges, clear of every walk's line."""
    rows = [
        ("border", 68, 31, 80, 31), ("border", 97, 31, 111.6, 31), ("border", 111.6, 33, 111.6, 42), ("hedge", 68.4, 34, 68.4, 42),
        ("border", 32, 74.4, 48, 74.4), ("border", 58, 74.4, 70, 74.4), ("border", 134, 74.4, 150, 74.4),
        ("border", 14, 74.4, 24, 74.4), ("border", 158, 74.4, 167, 74.4),
    ]
    return [
        {"id": f"barc_green_{n}", "kind": kind, "points": [[x0, z0], [x1, z1]], "baseY": Y,
         "height": 0.8 if kind == "hedge" else 0.45}
        for n, (kind, x0, z0, x1, z1) in enumerate(rows, 1)
    ]


def terraces() -> list[dict]:
    """The bars' tables under the houses on the seafront, and palms and parasols."""
    out = []
    for n, x in enumerate((20, 24, 34, 38, 46, 58, 122, 126, 144, 148, 160)):
        out.append({"id": f"barc_table_{n}", "kind": "cafe_table", "x": x, "z": 69, "y": Y})
        out.append({"id": f"barc_chair_{n}", "kind": "cafe_chair", "x": x + 0.7, "z": 69.1, "y": Y})
        if n % 2 == 0:
            out.append({"id": f"barc_parasol_{n}", "kind": "parasol", "x": x + 2, "z": 70, "y": Y})
    for n, (x, z) in enumerate([(100, 36), (74, 41.4), (109, 41), (70, 62), (16, 87), (160, 87), (118, 87.6), (52, 87.6)]):
        out.append({"id": f"barc_palm_{n}", "kind": "tree", "x": x, "z": z, "y": Y})
    for n, (x, z) in enumerate([(26, 106), (34, 99.6), (76, 100.6), (84, 113), (104, 117), (146, 102), (156, 108), (150, 116)]):
        out.append({"id": f"barc_shade_{n}", "kind": "parasol", "x": x, "z": z, "y": SAND_Y})
    out += [{"id": f"barc_shower_{n}", "kind": "beach_shower", "x": x, "z": 93.6, "y": SAND_Y} for n, x in enumerate((72, 110))]
    return out


def new_surfaces() -> list[dict]:
    return [
        ground("passeig_borbo", QUAY, (NORTH, 66), Y),
        ground("moll_pescadors", (WEST, QUAY[0]), DOCK, Y),
        ground("sea_water_port_n", (WEST, QUAY[0]), (NORTH, DOCK[0]), PORT_Y),
        ground("sea_water_port_s", (WEST, QUAY[0]), (DOCK[1], 66), PORT_Y),
        # across: the wide street, and two of the thin ones
        ground("carrer_doria", (QUAY[1], EAST), (-84, -72), Y),
        ground("carrer_baluard", (QUAY[1], 85), (-36, -28), Y),
        ground("carrer_baluard_e", (150, EAST), (-36, -28), Y),
        ground("carrer_maquinista_w", (QUAY[1], 85), (2, 10), Y),
        ground("carrer_maquinista_e", (95, EAST), (2, 10), Y),
        # down: between the thin blocks
        ground("carrer_sevilla_n", (8, 15), (-72, -36), Y),
        ground("carrer_sevilla_m", (8, 15), (-28, 2), Y),
        ground("carrer_sevilla_s", (8, 15), (10, 44), Y),
        ground("carrer_sevilla_t", (8, 15), (54, 66), Y),
        *[ground(f"carrer_prim_{n}{m}", (a[1], b[0]), z, Y)
          for n, (a, b) in enumerate(zip(THIN, THIN[1:]), 1) for m, z in zip("ab", ROWS)],
        ground("placa_font", *FONT, Y),
        ground("carrer_font_n", (120, 126), (-72, -60), Y),
        ground("carrer_font_s", (120, 126), (-14, 2), Y),
        ground("carrer_ginebra", (150, 156), (-72, -36), Y),
        ground("carrer_ginebra_s", (150, 156), (-28, 2), Y),
        ground("carrer_andrea", (165, 171), (10, 44), Y),
        ground("carrer_andrea_s", (165, 171), (54, 66), Y),
    ]


CREAM, OCHRE, PINK, BLUE, SAND = "#e3c9a0", "#dfc39c", "#e0b196", "#c3d0d4", "#d6ab83"


def new_parcels() -> list[dict]:
    colors = (OCHRE, BLUE, PINK, CREAM, SAND)
    out = [
        # the harbor side
        block("barc_palau_mar", (QUAY[1], 8), ROWS[0], 0, 4, "#a9644a", "-x", "+x", "-z", "+z"),
        block("barc_borbo_1", (QUAY[1], 8), ROWS[1], 0, 5, OCHRE, "-x", "+x", "-z", "+z"),
        block("barc_borbo_2", (QUAY[1], 8), (10, 44), 0, 5, PINK, "-x", "+x", "-z", "+z"),
        block("barc_borbo_3", (QUAY[1], 8), (54, 66), 0, 4, BLUE, "-x", "+x", "-z", "+z"),
        block("barc_rellotge", (-52, -46), (-53, -47), 0, 4, CREAM, "-x", "+x", "-z", "+z"),
        block("barc_torre_mar", (-54, -44), (72, 82), 0, 1.6, SAND, "-x", "+x", "-z", "+z"),
        # the far side of the wide street
        block("barc_edge_n1", (QUAY[1], 40), (NORTH, -84), 0, 5, SAND, "+z", "-x"),
        block("barc_edge_n2", (40, 110), (NORTH, -84), 0, 6, CREAM, "+z"),
        block("barc_edge_n3", (110, EAST), (NORTH, -84), 0, 5, PINK, "+z"),
        # round the market's square
        block("barc_mercat", (108, 138), (-47, -25), 0, 2.4, CREAM, "-x", "+x", "-z", "+z"),
        block("barc_font_nw", (95, 120), (-72, -60), 0, 4, BLUE, "-x", "+x", "-z", "+z"),
        block("barc_font_ne", (126, 150), (-72, -60), 0, 5, OCHRE, "-x", "+x", "-z", "+z"),
        block("barc_font_sw", (95, 120), (-14, 2), 0, 4, PINK, "-x", "+x", "-z", "+z"),
        block("barc_font_se", (126, 150), (-14, 2), 0, 4, CREAM, "-x", "+x", "-z", "+z"),
        # toward the Olympic harbor
        block("barc_east_1", (156, EAST), ROWS[0], 0, 5, SAND, "-x", "-z", "+z"),
        block("barc_east_2", (156, EAST), ROWS[1], 0, 4, BLUE, "-x", "-z", "+z"),
        block("barc_east_3", (171, EAST), (10, 66), 0, 5, OCHRE, "-x", "-z", "+z"),
    ]
    for r, z in enumerate(ROWS):
        for n, x in enumerate(THIN):
            out.append(block(f"barc_quart_{r + 1}{n + 1}", x, z, 0, 4 + (n + r) % 2, colors[(n + 2 * r) % 5],
                             "-x", "+x", "-z", "+z"))
    return out


def new_barriers() -> list[dict]:
    rail = QUAY[0] + 0.2
    return [
        wall("quay_rail_n", "pier_rail", Y, Y + 1.0, (rail, NORTH), (rail, DOCK[0])),
        wall("quay_rail_s", "pier_rail", Y, Y + 1.0, (rail, DOCK[1]), (rail, 66)),
        wall("dock_rail_n", "pier_rail", Y, Y + 1.0, (WEST, DOCK[0] + 0.2), (rail, DOCK[0] + 0.2)),
        wall("dock_rail_s", "pier_rail", Y, Y + 1.0, (WEST, DOCK[1] - 0.2), (rail, DOCK[1] - 0.2)),
        wall("dock_rail_w", "pier_rail", Y, Y + 1.0, (WEST + 0.2, DOCK[0]), (WEST + 0.2, DOCK[1])),
        wall("quay_rail_e", "pier_rail", Y, Y + 1.0, (WEST, 66.2), (rail, 66.2)),
        wall("barc_espigo", "breakwater", BED, SAND_Y + 1.1, (-58, 104), (-58, SHORE + 21)),
        wall("font_bed_n", "border", Y, Y + 0.45, (102, -57), (116, -57)),
        wall("font_bed_s", "border", Y, Y + 0.45, (130, -17.4), (144, -17.4)),
    ]


def new_props() -> list[dict]:
    out = [
        # the dock: what came in this morning, and what it came in
        prop("moll_boat_1", "beached_boat", -56, -57, Y, yaw=12),
        prop("moll_boat_2", "beached_boat", -57, -42.4, Y, yaw=-8),
        prop("moll_bench", "bench", -39.4, -57.6, Y, yaw=90),
        # the market
        prop("mercat_stall_1", "spice_stall", 97.4, -39.5, Y, variant="fruit", yaw=90),
        prop("mercat_stall_2", "spice_stall", 97.4, -46.5, Y, variant="bakery", yaw=90),
        prop("mercat_stall_3", "spice_stall", 142.4, -40, Y, variant="tea", yaw=-90),
        prop("mercat_bed", "flower_bed", 104, -21, Y),
        prop("mercat_font", "fountain", 143, -52, Y),
        prop("mercat_bin", "bin", 98, -56.6, Y),
        # on the sand
        prop("estel_ferit", "star_cubes", 4, 113, SAND_Y),
        prop("peix_daurat", "golden_fish", 166, 114, SAND_Y),
        prop("sand_boat_1", "beached_boat", -20, 100, SAND_Y, yaw=70),
        prop("sand_boat_2", "beached_boat", -14, 102, SAND_Y, yaw=82),
        prop("sand_shower", "beach_shower", -30, 93.6, SAND_Y),
        prop("sand_tower", "lifeguard_tower", -34, 113, SAND_Y),
    ]
    out += row("moll_crates", "crates", Y, (-55, -52), (-54.2, -51.2), (-42.4, -58.8), (-43.2, -59.4), (-37.5, -51.5))
    out += row("borbo_palm", "tree", Y, *[(-32, z) for z in (-92, -80, -68, -30, -18, -6, 6, 18, 30, 42, 54)])
    out += row("borbo_lamp", "lamppost", Y, *[(-17, z) for z in (-88, -62, -34, -8, 18, 40, 60)])
    out += row("borbo_bench", "bench", Y, *[(-35.25, z) for z in (-86, -74, -24, 0, 24, 48)], yaw=90)
    out += row("borbo_bollard", "bollard", Y, *[(-35.3, z) for z in (-96, -70, -22, 12, 36, 58)])
    out += row("palau_table", "cafe_table", Y, *[(-15, z) for z in (-68, -64, -57, -53, -46, -42)])
    out += row("palau_chair", "cafe_chair", Y, *[(-15.9, z) for z in (-68, -64, -57, -53, -46, -42)])
    out += row("palau_parasol", "parasol", Y, *[(-15.2, z) for z in (-66, -55, -44)])
    out += row("doria_palm", "tree", Y, *[(x, -82) for x in (20, 44, 68, 104, 128, 152, 170)])
    out += row("doria_lamp", "lamppost", Y, *[(x, -73.4) for x in (24, 60, 102, 138, 168)])
    out += row("font_tree", "tree", Y, (99, -51), (141, -21), (105, -55), (147, -46))
    out += row("font_lamp", "lamppost", Y, (104, -36), (142, -30), (122, -56))
    out += row("font_bench", "bench", Y, (112, -20.6), (118, -20.6), (112, -52), (134, -52))
    out += row("quart_lamp", "lamppost", Y, (24, -28.4), (56, -35.6), (81, -28.4), (40, 2.4), (70, 9.6), (110, 2.4), (146, 9.6))
    out += row("passeig_palm", "tree", Y, (-34, 72), (-6, 72), (174, 72), (-38, 87), (-16, 87))
    out += row("passeig_lamp", "lamppost", Y, (-34, 88), (-4, 88), (174, 88))
    boats = [-92, -84, -76, -69, -30, -23, -14, -7, 1, 9, 18, 26, 34, 43, 51, 59]
    out += [prop(f"port_boat_{n}", "sail_boat", -42.4, z, PORT_Y, yaw=90) for n, z in enumerate(boats, 1)]
    return out


def new_anchors() -> list[dict]:
    return [
        anchor("place_borbo", "place", "Passeig de Joan de Borbó", -24, 4, Y),
        anchor("place_palau", "place", "Palau de Mar", -22, -56, Y),
        anchor("place_moll", "place", "Moll dels Pescadors", -40, -48, Y),
        anchor("place_torre", "place", "Torre de Sant Sebastià", -42, 78, Y),
        anchor("place_font", "place", "Mercat de la Barceloneta", 102, -36, Y),
        anchor("place_estel", "place", "L'Estel Ferit", 4, 108, SAND_Y),
        anchor("place_peix", "place", "El Peix", 160, 104, SAND_Y),
        anchor("cam_borbo", "camera", "Joan de Borbó cam", -14, 6, 8.5),
        anchor("cam_font", "camera", "Market cam", 104, -14.5, 8.5),
        anchor("crowd_ped_b_0", "crowd", "Harbor walkers south", -20.5, 56, Y),
        anchor("crowd_ped_b_1", "crowd", "Harbor walkers north", -20.5, -92, Y),
        anchor("crowd_ped_c_0", "crowd", "Wide street walkers west", 0, -78, Y),
        anchor("crowd_ped_c_1", "crowd", "Wide street walkers east", 172, -78, Y),
    ]


def scenes() -> tuple[list[dict], list[dict]]:
    """The small scenes (docs/specs/street-scenes.md): who and what stands there, and where they are."""
    props = [
        # the cook and his sardines, by the beach bar
        prop("scene_grill_fire", "beach_grill", 51.5, 99.6, SAND_Y),
        prop("scene_grill_cook", "somebody", 51.5, 100.7, SAND_Y),
        # the father, and the heaps round him
        prop("scene_bury_father", "sleeper", 88, 99.9, SAND_Y, yaw=90),
        prop("scene_bury_child", "somebody", 86.2, 100.5, SAND_Y, height=1.1),
        *row("scene_bury_heap", "sand_heap", SAND_Y, (87.0, 98.7), (89.1, 98.7), (90.0, 100.4)),
        # the fisherman on the dock
        prop("scene_lunch_fisherman", "somebody", -38.6, -45.2, Y, height=1.3),
        # the couple and their phone, its back to the promenade
        prop("scene_photo_tripod", "phone_tripod", 70, 98, SAND_Y),
        prop("scene_photo_one", "somebody", 69.64, 101.6, SAND_Y),
        prop("scene_photo_other", "somebody", 70.36, 101.6, SAND_Y),
    ]
    anchors = [
        anchor("scene_grill", "scene", "Sardines on the grill", 51.5, 99.6, SAND_Y),
        anchor("scene_grill_cook", "scene", "The cook", 51.5, 100.7, SAND_Y),
        anchor("scene_bury", "scene", "The father asleep", 88, 99.9, SAND_Y),
        anchor("scene_bury_child", "scene", "The child", 86.2, 100.5, SAND_Y),
        anchor("scene_lunch", "scene", "The fisherman's sandwich", -37.5, -46.4, Y),
        anchor("scene_lunch_fisherman", "scene", "The fisherman", -38.6, -45.2, Y),
        anchor("scene_photo", "scene", "The couple", 70, 101.6, SAND_Y),
        anchor("scene_photo_phone", "scene", "Their phone", 70, 98, SAND_Y),
    ]
    return props, anchors


def build() -> dict:
    surfaces = [
        # Laid into the square and the promenade: a painted playground, a
        # petanca pitch, and the waves the promenade is known by
        {"id": "barc_jocs", "kind": "paving", "x0": 96, "x1": 112, "z0": 55, "z1": 63.4, "elevation": Y},
        {"id": "barc_petanca", "kind": "paving", "x0": 68, "x1": 81, "z0": 44, "z1": 54, "elevation": Y},
        {"id": "barc_onades", "kind": "paving", "x0": -34, "x1": 178, "z0": 77.5, "z1": 82.5, "elevation": Y},
        # Fisherfolk plaza & alleys
        {"id": "placa_barceloneta", "kind": "paving", "x0": 65, "x1": 115, "z0": 28, "z1": 66, "elevation": Y},
        {"id": "carrer_sant_carles", "kind": "paving", "x0": 85, "x1": 95, "z0": -72, "z1": 74, "elevation": Y},
        {"id": "carrer_cervera", "kind": "paving", "x0": -12, "x1": 171, "z0": 44, "z1": 54, "elevation": Y},
        # Wide seafront promenade (Passeig Marítim)
        {"id": "passeig_maritim", "kind": "paving", "x0": WEST, "x1": EAST, "z0": 66, "z1": 92, "elevation": Y},
        # Golden Barceloneta beach sand
        {"id": "beach_sand_main", "kind": "paving", "x0": WEST, "x1": EAST, "z0": 92, "z1": SHORE, "elevation": SAND_Y},
        # Turquoise Mediterranean seafront
        {"id": "sea_water_med", "kind": "paving", "x0": WEST, "x1": EAST, "z0": SHORE, "z1": SOUTH, "elevation": SEA_Y},
    ]

    # Tight Barceloneta fisherfolk blocks (north half only; open south seafront)
    parcels = [
        {"id": "barc_nw_block", "x0": 15, "x1": 65, "z0": 10, "z1": 44, "floors": 4, "color": "#dfc39c", "faces": ["+x", "+z"]},
        {"id": "barc_ne_block", "x0": 115, "x1": 165, "z0": 10, "z1": 44, "floors": 4, "color": "#d6ab83", "faces": ["-x", "+z"]},
        {"id": "barc_sw_block", "x0": 15, "x1": 65, "z0": 54, "z1": 66, "floors": 3, "color": "#e3c9a0", "faces": ["+z", "+x", "-z"]},
        {"id": "barc_se_block", "x0": 115, "x1": 165, "z0": 54, "z1": 66, "floors": 3, "color": "#cfa07a", "faces": ["+z", "-x", "-z"]},
        {"id": "barc_church_n", "x0": 65, "x1": 85, "z0": 10, "z1": 28, "floors": 5, "color": "#e5d0ad", "faces": ["+z", "+x"]},
        {"id": "barc_market_n", "x0": 95, "x1": 115, "z0": 10, "z1": 28, "floors": 4, "color": "#d9b48f", "faces": ["+z", "-x"]},
    ]

    # Beach volleyball net (overhead bar snag)
    barriers = [
        {"id": "volley_net_1", "kind": "garland", "points": [[122, 106], [136, 106]], "baseY": round(SAND_Y + 2.2, 2), "height": 0.1},
    ]

    props = [
        # Plaça de la Barceloneta furniture
        {"id": "barc_plaza_lamp", "kind": "lamppost", "x": 90, "z": 46, "y": Y, "height": 5.5},
        {"id": "barc_plaza_kiosk", "kind": "kiosk", "x": 74, "z": 36, "y": Y},
        {"id": "barc_plaza_bed", "kind": "flower_bed", "x": 106, "z": 36, "y": Y},
        {"id": "barc_plaza_bench1", "kind": "bench", "x": 76, "z": 58, "y": Y},
        {"id": "barc_plaza_bench2", "kind": "bench", "x": 104, "z": 58, "y": Y},
        # Passeig Marítim palms, lamps, bollards, bins
        {"id": "palm_w1", "kind": "tree", "x": 28, "z": 72, "y": Y},
        {"id": "palm_w2", "kind": "tree", "x": 54, "z": 72, "y": Y},
        {"id": "palm_c1", "kind": "tree", "x": 74, "z": 72, "y": Y},
        {"id": "palm_c2", "kind": "tree", "x": 104, "z": 72, "y": Y},
        {"id": "palm_e1", "kind": "tree", "x": 130, "z": 72, "y": Y},
        {"id": "palm_e2", "kind": "tree", "x": 154, "z": 72, "y": Y},
        {"id": "prom_lamp_1", "kind": "lamppost", "x": 40, "z": 88, "y": Y},
        {"id": "prom_lamp_2", "kind": "lamppost", "x": 90, "z": 88, "y": Y},
        {"id": "prom_lamp_3", "kind": "lamppost", "x": 140, "z": 88, "y": Y},
        {"id": "prom_bin_1", "kind": "bin", "x": 66, "z": 88, "y": Y},
        {"id": "prom_bollard_1", "kind": "bollard", "x": 86, "z": 90.5, "y": Y},
        {"id": "prom_bollard_2", "kind": "bollard", "x": 94, "z": 90.5, "y": Y},
        # Xiringuito beach cafe terrace on the sand
        {"id": "xiringuito_bar", "kind": "kiosk", "x": 46, "z": 102, "y": SAND_Y},
        {"id": "xiringuito_t1", "kind": "cafe_table", "x": 56, "z": 101, "y": SAND_Y},
        {"id": "xiringuito_t2", "kind": "cafe_table", "x": 62, "z": 101, "y": SAND_Y},
        {"id": "xiringuito_t3", "kind": "cafe_table", "x": 56, "z": 107, "y": SAND_Y},
        {"id": "xiringuito_t4", "kind": "cafe_table", "x": 62, "z": 107, "y": SAND_Y},
        {"id": "xiringuito_c1", "kind": "cafe_chair", "x": 56, "z": 102.4, "y": SAND_Y},
        {"id": "xiringuito_c2", "kind": "cafe_chair", "x": 62, "z": 102.4, "y": SAND_Y},
        # Sand dig spots (low beach flower_bed markers) + volleyball poles
        # turned sand, one heap with something under it (docs/specs/buried-find.md)
        *(
            {"id": f"beach_earth_{n}", "kind": "loose_earth", "variant": "bottle", "x": x, "z": z, "y": SAND_Y}
            for n, (x, z) in enumerate([(72, 103.5), (93, 103.5), (108, 105.5), (124, 103)], 1)
        ),
        {"id": "beach_dig_1", "kind": "flower_bed", "x": 90, "z": 108, "y": SAND_Y},
        {"id": "beach_dig_2", "kind": "flower_bed", "x": 112, "z": 112, "y": SAND_Y},
        {"id": "volley_pole_w", "kind": "lamppost", "x": 122, "z": 106, "y": SAND_Y, "height": 2.5},
        {"id": "volley_pole_e", "kind": "lamppost", "x": 136, "z": 106, "y": SAND_Y, "height": 2.5},
        # The man with the kite (docs/specs/kite.md); he faces where it comes down
        {"id": "barc_kite_man", "kind": "kite_man", "x": 112, "z": 102, "y": SAND_Y, "yaw": 45},
        # Loose beach/cafe props & wrappable beach umbrella launch spots
        {"id": "xiri_cup_1", "kind": "cup", "x": 56.1, "z": 101.0, "y": SAND_Y + 0.75},
        {"id": "xiri_bot_1", "kind": "bottle", "x": 62.1, "z": 101.0, "y": SAND_Y + 0.75},
        {"id": "xiringuito_parasol", "kind": "parasol", "x": 59, "z": 99.5, "y": SAND_Y},
        {"id": "beach_parasol_c", "kind": "parasol", "x": 82.0, "z": 102.0, "y": SAND_Y},
        {"id": "beach_parasol_e", "kind": "parasol", "x": 116.0, "z": 108.0, "y": SAND_Y},
        {"id": "beach_cone_1", "kind": "traffic_cone", "x": 118, "z": 98, "y": SAND_Y},
        {"id": "beach_cone_2", "kind": "traffic_cone", "x": 77.5, "z": 104.5, "y": SAND_Y},
        {"id": "beach_cone_3", "kind": "traffic_cone", "x": 78.5, "z": 105.2, "y": SAND_Y},
        {"id": "beach_box_1", "kind": "cardboard_box", "x": 64.0, "z": 103.5, "y": SAND_Y},
        {"id": "beach_box_2", "kind": "cardboard_box", "x": 86.5, "z": 104.0, "y": SAND_Y},
        # Human Look-Up churro & ice-cream cart on Passeig Marítim
        {"id": "barc_churro_cart", "kind": "candy_cart", "x": 52.0, "z": 73.5, "y": Y},
    ]

    anchors = [
        # Default start on Passeig Marítim facing the sea & xiringuito
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 76, "z": 80, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 78, "z": 80, "y": Y},
        # Human route: Passeig Marítim -> beach edge -> Plaça de la Barceloneta -> loop
        {"id": "route_0", "kind": "route", "label": "Passeig west", "x": 42, "z": 80, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Xiringuito edge", "x": 42, "z": 96, "y": SAND_Y},
        {"id": "route_2", "kind": "route", "label": "Beach center", "x": 96, "z": 96, "y": SAND_Y},
        {"id": "route_3", "kind": "route", "label": "Volley side", "x": 138, "z": 96, "y": SAND_Y},
        {"id": "route_4", "kind": "route", "label": "Passeig east", "x": 138, "z": 80, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Plaça south", "x": 84, "z": 62, "y": Y},
        {"id": "route_6", "kind": "route", "label": "Plaça north", "x": 84, "z": 36, "y": Y},
        {"id": "route_7", "kind": "route", "label": "Return Passeig", "x": 84, "z": 80, "y": Y},
        # Pigeon perches on promenade & beach
        {"id": "pigeon_0", "kind": "flock", "label": "Promenade pigeons", "x": 66, "z": 86, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "Beach pigeons", "x": 100, "z": 104, "y": SAND_Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Plaza pigeons", "x": 90, "z": 52, "y": Y},
        # Passeig Marítim signature leash trick: boardwalk skater jump (sim/skater_sim.gd)
        {"id": "skate_from", "kind": "skate", "label": "Boardwalk skater west", "x": 46.0, "z": 76.0, "y": Y},
        {"id": "skate_to", "kind": "skate", "label": "Boardwalk skater east", "x": 126.0, "z": 76.0, "y": Y},
        # Human Look-Up seafront busker
        {"id": "musician_passeig", "kind": "musician", "label": "Passeig seafront busker", "x": 96.0, "z": 73.5, "y": Y},
        # Floating L-E-A-S-H letters along Passeig Marítim, parasols, volley net, and Plaça
        {"id": "letter_l", "kind": "letter", "label": "L", "x": 58.0, "z": 80.0, "y": Y},
        {"id": "letter_e", "kind": "letter", "label": "E", "x": 59.0, "z": 96.5, "y": SAND_Y},
        {"id": "letter_a", "kind": "letter", "label": "A", "x": 82.0, "z": 98.5, "y": SAND_Y},
        {"id": "letter_s", "kind": "letter", "label": "S", "x": 129.0, "z": 102.0, "y": SAND_Y},
        {"id": "letter_h", "kind": "letter", "label": "H", "x": 88.0, "z": 56.0, "y": Y},
        {"id": "beach_swim", "kind": "poi", "label": "Swim off Platja de la Barceloneta", "x": 96.0, "z": 123.0, "y": -0.35},
        # The kite: its flyer, its place over the water, where it dives, where it is hauled
        {"id": "kite_flyer", "kind": "kite", "label": "The kite flyer", "x": 112, "z": 102, "y": SAND_Y},
        {"id": "kite_home", "kind": "kite", "label": "The kite in the sky", "x": 101, "z": 118, "y": 11},
        {"id": "kite_land", "kind": "kite", "label": "Where the kite dives", "x": 106, "z": 96, "y": SAND_Y},
        {"id": "kite_haul", "kind": "kite", "label": "Where the kite is hauled", "x": 109.3, "z": 99.9, "y": SAND_Y},
        # Place labels (3D signs + top-center banner)
        {"id": "place_placa_barc", "kind": "place", "label": "Plaça de la Barceloneta", "x": 90, "z": 46, "y": Y},
        {"id": "place_passeig", "kind": "place", "label": "Passeig Marítim", "x": 90, "z": 79, "y": Y},
        {"id": "place_platja", "kind": "place", "label": "Platja de la Barceloneta", "x": 90, "z": 110, "y": SAND_Y},
        {"id": "place_xiringuito", "kind": "place", "label": "Xiringuito del Mar", "x": 54, "z": 104, "y": SAND_Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_church_door", "kind": "poi", "label": "Sant Miquel del Port", "x": 82, "z": 31, "y": Y},
        {"id": "find_market", "kind": "poi", "label": "Market side door", "x": 88, "z": 33, "y": Y},
        {"id": "find_flipflop", "kind": "poi", "label": "Lost flip-flop", "x": 120, "z": 100, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_prom_w", "kind": "camera", "label": "Passeig west cam", "x": 38, "z": 76, "y": 8.5},
        {"id": "cam_prom_c", "kind": "camera", "label": "Passeig center cam", "x": 90, "z": 76, "y": 9.0},
        {"id": "cam_prom_e", "kind": "camera", "label": "Passeig east cam", "x": 142, "z": 76, "y": 8.5},
        {"id": "cam_plaza", "kind": "camera", "label": "Plaça Barceloneta cam", "x": 90, "z": 32, "y": 9.0},
        # Beachfront crowd walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Promenade walkers west", "x": 30, "z": 84, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Promenade walkers east", "x": 150, "z": 84, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Beach dog walker west", "x": 70, "z": 114, "y": SAND_Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Beach dog walker east", "x": 118, "z": 114, "y": SAND_Y},
        # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
        {"id": "pest_xiringuito_pickpocket", "kind": "pickpocket", "label": "Pickpocket by the beach bar", "x": 64.5, "z": 99.5, "y": SAND_Y},
        {"id": "pest_passeig_pickpocket", "kind": "pickpocket", "label": "Pickpocket on Passeig Marítim", "x": 134.5, "z": 85.0, "y": Y},
        {"id": "pest_barc_plaza_dog", "kind": "pest_dog", "label": "Unfriendly dog in Plaça de la Barceloneta", "x": 89.5, "z": 51.0, "y": Y},
        {"id": "pest_borbo_dog", "kind": "pest_dog", "label": "Unfriendly dog on Passeig de Joan de Borbó", "x": -23.0, "z": 18.0, "y": Y},
    ]

    for more, to in zip(scenes(), (props, anchors)):
        to += more
    anchors += new_anchors()
    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)
    # after the walks are drawn: La Gavina's bout (docs/specs/bosses.md)
    anchors += [
        {"id": "gull_home", "kind": "boss", "label": "La Gavina: where she stands", "x": 129, "z": 109, "y": SAND_Y},
        {"id": "gull_sea", "kind": "boss", "label": "La Gavina: the water line", "x": 129, "z": 122.5, "y": SAND_Y},
        {"id": "bout_dog", "kind": "start", "label": "Start dog, the gull", "x": 127, "z": 99, "y": SAND_Y},
        {"id": "bout_human", "kind": "start", "label": "Start human, the gull", "x": 126, "z": 98, "y": SAND_Y},
        {"id": "bout_0", "kind": "route", "label": "The gull: round the net", "x": 133, "z": 99, "y": SAND_Y},
        {"id": "bout_1", "kind": "route", "label": "The gull: round the net", "x": 134, "z": 112, "y": SAND_Y},
        {"id": "bout_2", "kind": "route", "label": "The gull: round the net", "x": 124, "z": 112, "y": SAND_Y},
        {"id": "bout_3", "kind": "route", "label": "The gull: round the net", "x": 125, "z": 99, "y": SAND_Y},
        {"id": "bout_4", "kind": "route", "label": "The gull: off the sand", "x": 138, "z": 96, "y": SAND_Y},
        {"id": "bout_5", "kind": "route", "label": "The gull: home", "x": 138, "z": 80, "y": Y},
    ]

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": WEST, "x1": EAST, "z0": NORTH, "z1": SOUTH},
            "seaLevel": SEA_Y,
            "style": "barceloneta",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "swim": swim((WEST, EAST), SWIM, SHORE, SAND_Y, SEA_Y),
        "districts": [
            {
                "id": "barceloneta",
                "label": "Barceloneta (Passeig Marítim & Beach)",
                "bounds": {"x0": WEST, "x1": EAST, "z0": NORTH, "z1": SOUTH},
                "surfaces": surfaces + new_surfaces(),
                "roads": [],
                "parcels": parcels + new_parcels(),
                "barriers": barriers + beds() + new_barriers(),
                "crossings": [],
                "props": props + terraces() + new_props(),
                "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
