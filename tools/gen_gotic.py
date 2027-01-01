"""Generates data/layouts/gotic.json (M5 Season 1: third playable barri;
docs/specs/gotic.md).

Barri Gòtic (242 x 260 m, open toward La Rambla). x grows toward the sea and z
toward La Rambla, so north is up and to the left:
  - Plaça Reial and its alleys, where every walk starts, and La Rambla
  - Carrer de Ferran up to Plaça Sant Jaume between its two palaces
  - Carrer del Bisbe, under its bridge, to the cathedral and its square
  - Sant Felip Neri, El Call, Plaça del Rei, Plaça del Pi
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from bends import carry, shape
from layout_json import compact
from layout_parts import anchor, block, ground, layout, prop, row, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "gotic.json"

# The third walk's corners (backlog 61): up to Sant Jaume, under the bridge to
# the cathedral, and home through El Call.
FAR_WALK = [
    (74, 70), (80, 29), (80, 4), (90, -42), (-22, -42), (-28, -70), (-26, -44), (-11, -40), (-7, -33), (-7, -27),
    (-6, -26), (-2, -15), (2, -10), (11, -10), (12, -8), (12, -2), (13, 3), (14, 4), (40, 6),
]

# The street sweeper's way (docs/specs/chases.md): the alleys only, a wall close
# on either side, never the square. It starts where the human stands.
CHASE = [(29, 29), (131, 29), (131, 97)]
CHASE_START = (29, 84)

Y = 0.15  # stone paving elevation (m)
WEST, EAST = -54, 188
NORTH, SOUTH = -120, 140

CREAM, GOLD, ROSE, SAND = "#dcc29c", "#cfa67e", "#d4a08a", "#d8c0a0"


def new_surfaces() -> list[dict]:
    """What lies round Plaça Reial's alleys: everything past x 14 to 146 and
    north of Carrer de Ferran."""
    return [
        ground("carrer_ferran_w", (-40, 14), (24, 34), Y),
        ground("carrer_ferran_e", (146, 160), (24, 34), Y),
        ground("carrer_ferran_n", (75, 85), (10, 24), Y),
        ground("placa_jaume", (62, 116), (-38, 2), Y),
        ground("carrer_call", (-32, 150), (2, 10), Y, bend=("lane", 1.7)),
        ground("carrer_bisbe", (-12, 150), (-47, -38), Y, bend=("s", 1.8)),
        ground("carrer_pietat", (20, 150), (-66, -58), Y, bend=("arc", 1.8)),
        ground("carrer_pietat_w", (20, 28), (-58, -47), Y),
        ground("pati_temple", (50, 62), (-58, -47), Y),
        ground("carrer_veguer", (74, 84), (-58, -47), Y),
        ground("carrer_ciutat", (150, 160), (-66, 24), Y, bend=("s", 2.2)),
        ground("carrer_ciutat_s", (146, 150), (10, 24), Y),
        ground("carrer_palla", (-40, -32), (-30, 24), Y, bend=("arc", -1.9)),
        ground("carrer_palla_s", (-40, -32), (34, 98), Y, bend=("drift", -1.6)),
        # the cathedral's square, and round behind it
        ground("pla_seu", (-40, -12), (-108, -30), Y),
        ground("carrer_comtes", (-12, 40), (-108, -100), Y),
        ground("carrer_comtes_e", (40, 52), (-108, -66), Y),
        ground("placa_rei", (52, 88), (-108, -80), Y),
        ground("placa_rei_s", (52, 60), (-80, -66), Y),
        ground("placa_rei_e", (78, 88), (-80, -66), Y),
        ground("muralla_jardi", (100, 150), (-86, -66), Y),
        # Sant Felip Neri and its two ways in
        ground("felip_neri", (-10, 16), (-28, -8), Y),
        ground("felip_neri_s", (10, 16), (-8, 2), Y),
        ground("felip_neri_n", (-10, -4), (-38, -28), Y),
        # Plaça del Pi
        ground("placa_pi", (-32, 6), (60, 86), Y),
        ground("placa_pi_n", (-6, 6), (34, 60), Y),
        ground("carrer_pi", (6, 14), (34, 98), Y, bend=("arc", -1.6)),
        # toward the sea
        ground("carrer_avinyo", (146, 154), (34, 98), Y, bend=("drift", 1.8)),
        ground("placa_tripi", (154, 176), (56, 78), Y),
        ground("placa_just", (160, 176), (-44, -14), Y),
    ]


def new_parcels() -> list[dict]:
    return [
        # the barri's edge toward the mountain, and along its north
        block("gotic_edge_w1", (-50, -40), (-116, -74), 0, 5, SAND, "+x"),
        block("gotic_edge_w2", (-50, -40), (-74, -30), 0, 4, GOLD, "+x"),
        block("gotic_edge_w3", (-50, -40), (-30, 34), 0, 5, CREAM, "+x"),
        block("gotic_edge_w4", (-50, -40), (34, 98), 0, 5, ROSE, "+x", "+z"),
        block("gotic_edge_n1", (-40, 52), (-116, -108), 0, 4, GOLD, "+z"),
        block("gotic_tinell", (52, 88), (-116, -108), 0, 5, SAND, "+z"),
        block("gotic_edge_n2", (88, 150), (-116, -86), 0, 4, CREAM, "-x", "+z"),
        block("gotic_muralla_w", (88, 100), (-86, -66), 0, 4, GOLD, "-x", "+x", "+z"),
        block("gotic_edge_n3", (150, 184), (-116, -66), 0, 4, ROSE, "+z"),
        # the cathedral quarter
        block("gotic_cathedral", (-12, 40), (-100, -66), 0, 7, SAND, "-x", "+x", "-z", "+z"),
        block("gotic_cloister", (-12, 20), (-66, -47), 0, 2, SAND, "-x", "+x", "+z"),
        # the temple's courtyard is between these two, open to both streets
        block("gotic_canonges", (28, 50), (-58, -47), 0, 3, SAND, "-x", "+x", "-z", "+z"),
        block("gotic_paradis", (62, 74), (-58, -47), 0, 3, GOLD, "-x", "+x", "-z", "+z"),
        block("gotic_rei_s", (60, 78), (-80, -66), 0, 4, GOLD, "-x", "+x", "-z", "+z"),
        block("gotic_llibreteria", (84, 150), (-58, -47), 0, 5, ROSE, "-x", "+x", "-z", "+z"),
        # the Roman gate, a tower either side of Carrer del Bisbe
        block("gotic_torre_1", (-19, -12), (-38, -31), 0, 4.4, SAND, "-x", "+z", "-z"),
        block("gotic_torre_2", (-19, -12), (-54, -47), 0, 4.4, SAND, "-x", "+z", "-z"),
        # round Sant Jaume
        block("gotic_generalitat", (46, 62), (-38, 2), 0, 4.4, SAND, "+x", "-z", "+z"),
        block("gotic_tarongers", (26, 46), (-38, 2), 0, 3.4, CREAM, "-z", "+z"),
        block("gotic_ajuntament", (116, 130), (-38, 2), 0, 4.4, SAND, "-x", "-z", "+z"),
        block("gotic_sant_miquel", (130, 150), (-38, 2), 0, 4, GOLD, "+x", "-z", "+z"),
        block("gotic_neri_e", (16, 26), (-38, 2), 0, 4, GOLD, "-x", "-z", "+z"),
        block("gotic_neri_n", (-4, 16), (-38, -28), 0, 4, CREAM, "+z", "-z", "-x"),
        block("gotic_neri_s", (-10, 10), (-8, 2), 0, 3, ROSE, "+z", "-z", "+x"),
        block("gotic_neri_church", (-32, -10), (-30, 2), 0, 4, SAND, "+x", "-x", "+z", "-z"),
        block("gotic_call_w", (-32, 14), (10, 24), 0, 5, CREAM, "-x", "-z", "+z"),
        # Plaça del Pi
        block("gotic_pi_church", (-32, -6), (34, 60), 0, 5.4, SAND, "+z", "-z", "+x", "-x"),
        block("gotic_pi_s", (-32, 6), (86, 98), 0, 4, ROSE, "-z", "+z", "-x", "+x"),
        # across La Rambla, the Raval's side: the market and the opera
        block("gotic_raval_1", (-50, 4), (126, 136), 0, 4, GOLD, "-z"),
        block("gotic_boqueria", (4, 30), (126, 136), 0, 3, SAND, "-z"),
        block("gotic_raval_2", (30, 84), (126, 136), 0, 5, CREAM, "-z"),
        block("gotic_liceu", (84, 110), (126, 136), 0, 4.6, GOLD, "-z"),
        block("gotic_raval_3", (110, 184), (126, 136), 0, 4, ROSE, "-z"),
        # toward the sea
        block("gotic_just_n", (160, 184), (-66, -44), 0, 4, CREAM, "-x", "+z"),
        block("gotic_just_e", (176, 184), (-44, -14), 0, 4, GOLD, "-x"),
        block("gotic_just_s", (160, 184), (-14, 34), 0, 5, ROSE, "-x", "-z"),
        block("gotic_tripi_n", (154, 184), (34, 56), 0, 5, SAND, "-x", "+z"),
        block("gotic_tripi_e", (176, 184), (56, 78), 0, 4, ROSE, "-x"),
        block("gotic_tripi_s", (154, 184), (78, 98), 0, 5, CREAM, "-x", "-z", "+z"),
    ]


def new_barriers() -> list[dict]:
    return [
        # the bridge over Carrer del Bisbe, clear of every head under it
        wall("pont_bisbe", "stone_bridge", 5.4, 9.6, (44, -47), (44, -38)),
        wall("muralla_romana", "roman_wall", Y, 5.2, (100, -85.4), (117, -85.4), (134, -85.4), (150, -85.4)),
    ]


def new_props() -> list[dict]:
    out = [
        prop("jaume_flag_w", "market_pole", 64.5, -28, Y),
        prop("neri_fountain", "fountain", 3, -18, Y),
        prop("neri_bed", "flower_bed", -7.6, -22, Y, yaw=90),
        prop("pi_pine", "tree", 0, 48, Y, variant="pine", height=9.0),
        prop("rei_steps_bench", "bench", 56, -104.6, Y),
        prop("just_fountain", "fountain", 169, -29, Y),
        prop("seu_stall_1", "spice_stall", -32, -83, Y, variant="fruit", yaw=90),
        prop("seu_stall_2", "spice_stall", -32, -76, Y, variant="bakery", yaw=90),
        prop("rambla_mosaic", "round_mosaic", 68, 106, Y),
        prop("canaletes", "rambla_fountain", -44, 110, Y),
        prop("rambla_kiosk", "kiosk", -10, 116, Y),
        prop("rambla_flowers", "spice_stall", 160, 116, Y, variant="fruit"),
        prop("tripi_bin", "bin", 174.6, 76.6, Y),
        prop("pi_bin", "bin", -30.8, 84.6, Y),
        prop("seu_bin", "bin", -38.8, -50, Y),
        prop("jaume_bin", "bin", 114.6, -36.6, Y),
    ]
    out += row("rambla_plane_w", "tree", Y, (-38, 116), (-4, 116))
    out += row("rambla_plane_e", "tree", Y, (150, 116), (176, 116))
    out += row("rambla_lamp_out", "lamppost", Y, (-24, 116), (18, 116), (138, 116), (168, 116))
    out += row("jaume_lamp", "lamppost", Y, (66, -34), (112, -34), (66, -2), (112, -2))
    out += row("bisbe_lamp", "lamppost", Y, (8, -46.4), (58, -38.6), (98, -46.4), (134, -38.6))
    # three of the temple in a row and the corner, as they were left
    out += row("temple_column", "temple_column", Y, (52.5, -55.4), (56, -55.4), (59.5, -55.4), (59.5, -51.9))
    out += row("seu_lamp", "lamppost", Y, (-38, -100), (-38, -76), (-38, -58), (-15, -56))
    out += row("seu_tree", "tree", Y, (-36, -66), (-36, -70.6), (-36, -94))
    out += row("seu_bench", "bench", Y, (-38.6, -62), (-38.6, -92), yaw=90)
    out += row("neri_tree", "tree", Y, (-5, -13), (11, -23), (11, -12.4))
    out += row("pi_table", "cafe_table", Y, (-24, 72), (-20, 75), (-25, 78))
    out += row("pi_chair", "cafe_chair", Y, (-22.8, 72.2), (-21.2, 75.4), (-23.8, 78.4))
    out += row("pi_tree", "tree", Y, (-14, 80), (-2, 80))
    out += row("pi_lamp", "lamppost", Y, (-30.6, 62), (4.4, 84.4))
    out += row("tripi_table", "cafe_table", Y, (164, 60), (168, 61.4), (172, 60))
    out += row("tripi_chair", "cafe_chair", Y, (165.2, 60.4), (169.2, 61.8), (170.8, 60.4))
    out += row("tripi_tree", "tree", Y, (164, 73), (171, 71))
    out += row("just_bench", "bench", Y, (168, -15), (168, -42.8))
    out += row("cypress_muralla", "tree", Y, *[(x, -82) for x in (106, 114, 122, 130, 138, 146)], variant="cypress")
    out += row("muralla_bed", "flower_bed", Y, (112, -74), (126, -74), (140, -74))
    out += row("muralla_bench", "bench", Y, (119, -68), (133, -68))
    out += row("rei_planter", "planter", Y, (54, -84), (86, -84))
    out += row("palla_bollard", "bollard", Y, (-38, -28), (-34, -28), (-38, 96), (-34, 96))
    return out


def new_anchors() -> list[dict]:
    return [
        anchor("place_jaume", "place", "Plaça de Sant Jaume", 89, -18, Y),
        anchor("place_temple", "place", "Temple d'August", 56, -51, Y),
        anchor("place_bisbe", "place", "Carrer del Bisbe", 44, -42.5, Y),
        anchor("place_seu", "place", "Pla de la Seu", -26, -80, Y),
        anchor("place_neri", "place", "Plaça de Sant Felip Neri", 3, -18, Y),
        anchor("place_call", "place", "El Call", 20, 6, Y),
        anchor("place_rei", "place", "Plaça del Rei", 70, -94, Y),
        anchor("place_boqueria", "place", "La Boqueria", 17, 122, Y),
        anchor("place_liceu", "place", "El Liceu", 97, 122, Y),
        anchor("place_pi", "place", "Plaça del Pi", -13, 73, Y),
        anchor("place_colom", "place", "Carrer de Colom", 29, 66, Y),
        anchor("place_escudellers", "place", "Carrer dels Escudellers", 131, 66, Y),
        anchor("place_avinyo", "place", "Carrer d'Avinyó", 150, 45, Y),
        anchor("place_palla", "place", "Carrer de la Palla", -36, -3, Y),
        anchor("place_carrer_pi", "place", "Carrer del Pi", 10, 66, Y),
        anchor("place_ciutat", "place", "Carrer de la Ciutat", 155, -5, Y),
        anchor("place_pietat", "place", "Carrer de la Pietat", 110, -62, Y),
        anchor("place_comtes", "place", "Carrer dels Comtes", 46, -90, Y),
        anchor("cam_jaume", "camera", "Plaça Sant Jaume cam", 113, 0, 9.0),
        anchor("cam_seu", "camera", "Pla de la Seu cam", -15, -104, 9.0),
        anchor("crowd_ped_b_0", "crowd", "Sant Jaume walkers north", 100, -34, Y),
        anchor("crowd_ped_b_1", "crowd", "Sant Jaume walkers south", 100, 0, Y),
        anchor("crowd_ped_c_0", "crowd", "Cathedral walkers north", -22, -104, Y),
        anchor("crowd_ped_c_1", "crowd", "Cathedral walkers south", -22, -50, Y),
    ]


def build() -> dict:
    surfaces = [
        # Plaça Reial courtyard
        {"id": "placa_reial", "kind": "paving", "x0": 46, "x1": 114, "z0": 44, "z1": 98, "elevation": Y},
        # Medieval alleys
        {"id": "carrer_ferran", "kind": "paving", "x0": 14, "x1": 146, "z0": 24, "z1": 34, "elevation": Y, "bend": ["nearly", 0.6]},
        {"id": "carrer_vidre", "kind": "paving", "x0": 75, "x1": 85, "z0": 34, "z1": 44, "elevation": Y},
        {"id": "carrer_colom", "kind": "paving", "x0": 24, "x1": 34, "z0": 34, "z1": 100, "elevation": Y, "bend": ["s", 1.9]},
        {"id": "carrer_escudellers", "kind": "paving", "x0": 126, "x1": 136, "z0": 34, "z1": 100, "elevation": Y, "bend": ["kink", -1.6]},
        # Open south La Rambla promenade edge
        {"id": "rambla_promenade", "kind": "paving", "x0": -50, "x1": 184, "z0": 98, "z1": 126, "elevation": Y},
        *new_surfaces(),
    ]

    # Medieval Gòtic blocks framing Plaça Reial; open south front (z > 98)
    parcels = [
        {"id": "gotic_n_west", "x0": 14, "x1": 75, "z0": 10, "z1": 24, "floors": 5, "color": "#d4b496", "faces": ["+z", "-z", "+x"]},
        {"id": "gotic_n_east", "x0": 85, "x1": 146, "z0": 10, "z1": 24, "floors": 5, "color": "#cfa67e", "faces": ["+z", "-z", "-x", "+x"]},
        {"id": "reial_n_west", "x0": 34, "x1": 75, "z0": 34, "z1": 44, "floors": 4, "color": "#e2c59f", "faces": ["+z", "-z", "+x", "-x"]},
        {"id": "reial_n_east", "x0": 85, "x1": 126, "z0": 34, "z1": 44, "floors": 4, "color": "#dcc29c", "faces": ["+z", "-z", "+x", "-x"]},
        {"id": "reial_west", "x0": 34, "x1": 46, "z0": 44, "z1": 98, "floors": 4, "color": "#d9b48f", "faces": ["+x", "-x", "+z"]},
        {"id": "reial_east", "x0": 114, "x1": 126, "z0": 44, "z1": 98, "floors": 4, "color": "#dfc39c", "faces": ["-x", "+x", "+z"]},
        {"id": "gotic_far_w", "x0": 14, "x1": 24, "z0": 34, "z1": 98, "floors": 5, "color": "#cfa07a", "faces": ["+x", "-x", "+z", "-z"]},
        {"id": "gotic_far_e", "x0": 136, "x1": 146, "z0": 34, "z1": 98, "floors": 5, "color": "#d6ab83", "faces": ["-x", "+x", "+z", "-z"]},
        *new_parcels(),
    ]

    props = [
        # Central Plaça Reial fountain (the basin is the solid) & twin Gaudí lampposts
        {"id": "reial_fountain", "kind": "fountain", "x": 80, "z": 71, "y": Y},
        {"id": "gaudi_lamp_w", "kind": "lamppost", "variant": "gaudi", "x": 68, "z": 71, "y": Y, "height": 5.8},
        {"id": "gaudi_lamp_e", "kind": "lamppost", "variant": "gaudi", "x": 92, "z": 71, "y": Y, "height": 5.8},
        # Plaça Reial courtyard palms
        {"id": "palm_reial_nw", "kind": "tree", "x": 58, "z": 54, "y": Y},
        {"id": "palm_reial_ne", "kind": "tree", "x": 102, "z": 54, "y": Y},
        {"id": "palm_reial_sw", "kind": "tree", "x": 58, "z": 88, "y": Y},
        {"id": "palm_reial_se", "kind": "tree", "x": 102, "z": 88, "y": Y},
        # Courtyard terrace cafes
        {"id": "reial_cafe_t1", "kind": "cafe_table", "x": 52, "z": 66, "y": Y},
        {"id": "reial_cafe_t2", "kind": "cafe_table", "x": 52, "z": 74, "y": Y},
        {"id": "reial_cafe_t3", "kind": "cafe_table", "x": 108, "z": 66, "y": Y},
        {"id": "reial_cafe_t4", "kind": "cafe_table", "x": 108, "z": 74, "y": Y},
        {"id": "reial_cafe_c1", "kind": "cafe_chair", "x": 53.3, "z": 66, "y": Y},
        {"id": "reial_cafe_c2", "kind": "cafe_chair", "x": 106.7, "z": 74, "y": Y},
        # Benches, bins, bollards & flower beds
        {"id": "reial_bench_n", "kind": "bench", "x": 72, "z": 50, "y": Y},
        {"id": "reial_bench_s", "kind": "bench", "x": 88, "z": 92, "y": Y},
        # loose earth by the palms, one with something under it (docs/specs/buried-find.md)
        *(
            {"id": f"reial_earth_{n}", "kind": "loose_earth", "variant": "key", "x": x, "z": z, "y": Y}
            for n, (x, z) in {"nw": (59.6, 55.4), "sw": (59.6, 86.6), "ne": (100.4, 55.4), "se": (100.4, 86.6)}.items()
        ),
        {"id": "reial_bed_w", "kind": "flower_bed", "x": 66, "z": 58, "y": Y},
        {"id": "reial_bed_e", "kind": "flower_bed", "x": 94, "z": 84, "y": Y},
        {"id": "reial_bin_1", "kind": "bin", "x": 50, "z": 92, "y": Y},
        # La Rambla promenade lamps, trees & bollards
        {"id": "rambla_tree_1", "kind": "tree", "x": 38, "z": 116, "y": Y},
        {"id": "rambla_tree_2", "kind": "tree", "x": 80, "z": 116, "y": Y},
        {"id": "rambla_tree_3", "kind": "tree", "x": 122, "z": 116, "y": Y},
        {"id": "rambla_lamp_1", "kind": "lamppost", "x": 58, "z": 116, "y": Y},
        {"id": "rambla_lamp_2", "kind": "lamppost", "x": 102, "z": 116, "y": Y},
        # The bollards that rise out of Carrer de Ferran, across the walk's line
        # (docs/specs/pilones.md)
        *[{"id": f"ferran_pilona_{n}", "kind": "pilona", "x": 48, "z": z, "y": Y} for n, z in enumerate((26.6, 29, 31.4), 1)],
        {"id": "rambla_bollard_1", "kind": "bollard", "x": 76, "z": 100, "y": Y},
        {"id": "rambla_bollard_2", "kind": "bollard", "x": 84, "z": 100, "y": Y},
        # Loose cafe props & Super Whirl bowling clusters within 6.5 m of Gaudí lamps
        {"id": "reial_cup_1", "kind": "cup", "x": 52.1, "z": 66.0, "y": Y + 0.75},
        {"id": "reial_bot_1", "kind": "bottle", "x": 108.1, "z": 74.0, "y": Y + 0.75},
        {"id": "reial_whirl_pot_w1", "kind": "flower_pot", "x": 62.5, "z": 68.5, "y": Y},
        {"id": "reial_whirl_pot_w2", "kind": "flower_pot", "x": 62.5, "z": 69.8, "y": Y},
        {"id": "reial_whirl_box_w", "kind": "cardboard_box", "x": 62.5, "z": 73.5, "y": Y},
        {"id": "reial_whirl_pot_e1", "kind": "flower_pot", "x": 97.5, "z": 68.5, "y": Y},
        {"id": "reial_whirl_pot_e2", "kind": "flower_pot", "x": 97.5, "z": 69.8, "y": Y},
        {"id": "reial_whirl_box_e", "kind": "cardboard_box", "x": 97.5, "z": 73.5, "y": Y},
        {"id": "vidre_lamp", "kind": "lamppost", "x": 76.4, "z": 42.5, "y": Y},
        # Overhead medieval laundry garlands spanning Carrer del Vidre
        {"id": "vidre_clothesline_1", "kind": "garland", "x": 75.5, "z": 36.5, "y": Y, "to": [84.5, 36.5], "height": 2.8},
        {"id": "vidre_clothesline_2", "kind": "garland", "x": 75.5, "z": 41.5, "y": Y, "to": [84.5, 41.5], "height": 2.8},
        # Cathedral Cloister signature leash trick: bell-rope post (sim/bell_rope.gd)
        {"id": "cloister_bell_pole", "kind": "lamppost", "x": -16.0, "z": -64.0, "y": Y, "height": 3.8},
        # Human Look-Up bakery cart on La Rambla
        {"id": "rambla_bakery", "kind": "candy_cart", "x": 72.0, "z": 115.5, "y": Y},
        *new_props(),
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 74, "z": 82, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 76, "z": 82, "y": Y},
        # Clear courtyard & alley loop
        {"id": "route_0", "kind": "route", "label": "Reial south-west", "x": 64, "z": 82, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Reial north-west", "x": 64, "z": 62, "y": Y},
        {"id": "route_2", "kind": "route", "label": "Carrer del Vidre", "x": 80, "z": 46, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Carrer de Ferran", "x": 80, "z": 29, "y": Y},
        {"id": "route_4", "kind": "route", "label": "Ferran west", "x": 29, "z": 29, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Carrer de Colom", "x": 29, "z": 106, "y": Y},
        {"id": "route_6", "kind": "route", "label": "La Rambla", "x": 96, "z": 106, "y": Y},
        {"id": "route_7", "kind": "route", "label": "Reial return", "x": 96, "z": 78, "y": Y},
        # Pigeon flocks
        {"id": "pigeon_0", "kind": "flock", "label": "Reial fountain pigeons", "x": 74, "z": 60, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "Reial south pigeons", "x": 73, "z": 88, "y": Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Rambla pigeons", "x": 68, "z": 112, "y": Y},
        # Place labels
        {"id": "place_reial", "kind": "place", "label": "Plaça Reial", "x": 80, "z": 71, "y": Y},
        {"id": "place_ferran", "kind": "place", "label": "Carrer de Ferran", "x": 80, "z": 29, "y": Y},
        {"id": "place_vidre", "kind": "place", "label": "Carrer del Vidre", "x": 80, "z": 39, "y": Y},
        {"id": "place_rambla", "kind": "place", "label": "La Rambla", "x": 80, "z": 112, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_herbalist", "kind": "poi", "label": "Herbalist on Carrer del Vidre", "x": 83, "z": 38, "y": Y},
        {"id": "find_flower_stall", "kind": "poi", "label": "Flower stall on La Rambla", "x": 60, "z": 110, "y": Y},
        {"id": "find_water_bowl", "kind": "poi", "label": "Water bowl on Carrer de Colom", "x": 31, "z": 66, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_reial_nw", "kind": "camera", "label": "Plaça Reial NW cam", "x": 50, "z": 48, "y": 9.0},
        {"id": "cam_reial_se", "kind": "camera", "label": "Plaça Reial SE cam", "x": 110, "z": 94, "y": 9.0},
        {"id": "cam_ferran", "kind": "camera", "label": "Carrer de Ferran cam", "x": 60, "z": 29, "y": 8.5},
        {"id": "cam_rambla", "kind": "camera", "label": "La Rambla cam", "x": 80, "z": 122, "y": 9.0},
        # Crowd walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Reial walkers west", "x": 62, "z": 78, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Reial walkers east", "x": 98, "z": 78, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Rambla dog walker W", "x": 36, "z": 108, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Rambla dog walker E", "x": 124, "z": 108, "y": Y},
        # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
        {"id": "pest_rambla_pickpocket", "kind": "pickpocket", "label": "Pickpocket on La Rambla", "x": 62.5, "z": 111.0, "y": Y},
        {"id": "pest_reial_pickpocket", "kind": "pickpocket", "label": "Pickpocket by Plaça Reial terrace", "x": 61.5, "z": 72.0, "y": Y},
        {"id": "pest_vidre_dog", "kind": "pest_dog", "label": "Unfriendly dog in Carrer del Vidre", "x": 82.5, "z": 42.0, "y": Y},
        {"id": "pest_neri_dog", "kind": "pest_dog", "label": "Unfriendly dog in Sant Felip Neri", "x": 7.0, "z": -14.0, "y": Y},
        # Cathedral Cloister bell-rope & busker Look-Up spots
        {"id": "bell_0", "kind": "bell", "label": "Cathedral cloister bell-rope", "x": -16.0, "z": -64.0, "y": Y},
        {"id": "musician_reial", "kind": "musician", "label": "Plaça Reial guitarist", "x": 80.0, "z": 62.0, "y": Y},
        {"id": "musician_seu", "kind": "musician", "label": "Cathedral square violinist", "x": -31.0, "z": -62.0, "y": Y},
        # Floating L-E-A-S-H letters along Reial -> Vidre -> Ferran -> Colom -> Rambla
        {"id": "letter_l", "kind": "letter", "label": "L", "x": 68.0, "z": 66.0, "y": Y},
        {"id": "letter_e", "kind": "letter", "label": "E", "x": 80.0, "z": 39.0, "y": Y},
        {"id": "letter_a", "kind": "letter", "label": "A", "x": 54.0, "z": 29.0, "y": Y},
        {"id": "letter_s", "kind": "letter", "label": "S", "x": 29.0, "z": 66.0, "y": Y},
        {"id": "letter_h", "kind": "letter", "label": "H", "x": 80.0, "z": 106.0, "y": Y},
        *new_anchors(),
    ]

    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)
    x, z = CHASE_START
    anchors += [
        {"id": "chase_human", "kind": "start", "label": "Start human, the chase", "x": x, "z": z, "y": Y},
        {"id": "chase_dog", "kind": "start", "label": "Start dog, the chase", "x": x, "z": z - 2, "y": Y},
    ]
    anchors += drawn_walk(anchors, CHASE, "chase", "Chase")

    parts = {"surfaces": surfaces, "parcels": parcels, "barriers": new_barriers(), "props": props, "anchors": anchors}
    return layout("gotic", "Barri Gòtic", "gotic", (WEST, EAST), (NORTH, SOUTH), parts)


def main() -> None:
    OUT.write_text(compact(carry(dress(shape(build())))) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
