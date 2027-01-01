"""Generates data/layouts/gracia_loop.json (backlog 29, decision 9).

Five-plaza loop of Vila de Gràcia in TownMapV2 format:
  Plaça de la Vila, Plaça del Sol, Plaça del Diamant,
  Plaça de la Virreina, Plaça de la Revolució,
joined by narrow streets at real width (8-10 m), squeezed to 240 x 330 m,
with an open south front for the diorama overview (docs/WORLD_MAP.md).
"""

from pathlib import Path

from bends import carry, shape
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "gracia_loop.json"

Y = 0.15  # plaza / sidewalk paving elevation (m)


def plaza_furniture(prefix: str, cx: float, cz: float, w: float, h: float) -> list[dict]:
    """Places lampposts, trees, benches, bins and a flower bed around a plaza."""
    hw, hh = w * 0.5 - 4.0, h * 0.5 - 4.0
    props = [
        {"id": f"{prefix}_lamp_c", "kind": "lamppost", "x": cx, "z": cz, "y": Y, "height": 6.0},
        {"id": f"{prefix}_lamp_nw", "kind": "lamppost", "x": cx - hw, "z": cz - hh, "y": Y},
        {"id": f"{prefix}_lamp_ne", "kind": "lamppost", "x": cx + hw, "z": cz - hh, "y": Y},
        {"id": f"{prefix}_lamp_sw", "kind": "lamppost", "x": cx - hw, "z": cz + hh, "y": Y},
        {"id": f"{prefix}_lamp_se", "kind": "lamppost", "x": cx + hw, "z": cz + hh, "y": Y},
        {"id": f"{prefix}_tree_n1", "kind": "tree", "x": cx - hw * 0.5, "z": cz - hh, "y": Y},
        {"id": f"{prefix}_tree_n2", "kind": "tree", "x": cx + hw * 0.5, "z": cz - hh, "y": Y},
        {"id": f"{prefix}_tree_s1", "kind": "tree", "x": cx - hw * 0.5, "z": cz + hh, "y": Y},
        {"id": f"{prefix}_tree_s2", "kind": "tree", "x": cx + hw * 0.5, "z": cz + hh, "y": Y},
        {"id": f"{prefix}_bench_1", "kind": "bench", "x": cx - hw * 0.5, "z": cz - hh + 3.5, "y": Y},
        {"id": f"{prefix}_bench_2", "kind": "bench", "x": cx + hw * 0.5, "z": cz + hh - 3.5, "y": Y},
        {"id": f"{prefix}_bin_1", "kind": "bin", "x": cx - hw + 1.0, "z": cz - 5.0, "y": Y},
        {"id": f"{prefix}_bed_1", "kind": "flower_bed", "x": cx + hw - 3.0, "z": cz - 4.0, "y": Y},
    ]
    return props


def rug(sid: str, x: tuple[float, float], z: tuple[float, float]) -> dict:
    """A piece of a square paved its own way (data/styles/gracia.json says how)."""
    return {"id": sid, "kind": "paving", "x0": x[0], "x1": x[1], "z0": z[0], "z1": z[1], "elevation": Y}


RUGS = [
    rug("vila_catifa", (57, 73), (258, 274)),
    rug("sol_catifa", (157, 173), (259, 275)),
    rug("diamant_sorra", (188.5, 202), (143, 156)),
    rug("diamant_jocs", (153, 165), (174, 190)),
    rug("virreina_terra", (97, 113), (45.5, 58.5)),
    rug("rev_jocs", (39, 55), (172, 188)),
    rug("rev_sorra", (67, 83), (143.5, 156.5)),
    # beside the Plaça del Sol, where the ground was missing
    rug("sol_costat", (195, 205), (240, 295)),
]

# The bars' tables, under the houses and off everybody's way: x and z
TERRACES = {
    "vila": [(39, 262), (39, 266), (39, 270), (91, 250), (91, 254), (91, 258), (91, 281), (91, 285), (91, 289)],
    "sol": [(139.4, 246), (139.4, 250), (139.4, 254), (200, 262), (200, 266), (200, 270), (200, 274)],
    "diamant": [(201, 172), (201, 176), (201, 180), (201, 184)],
    "virreina": [(93.6, 50), (93.6, 54), (93.6, 58), (146.4, 50), (146.4, 54), (146.4, 58), (146.4, 62)],
    "rev": [(38.8, 144), (38.8, 148), (38.8, 152), (86, 176), (86, 180), (86, 184)],
}

# Flower beds and hedges: kind, from, to
GREENS = [
    ("border", (38.4, 276), (38.4, 288)), ("border", (76, 248.4), (86, 248.4)), ("hedge", (42, 248.4), (52, 248.4)),
    ("border", (150, 243.4), (162, 243.4)), ("border", (177, 243.4), (189, 243.4)), ("hedge", (202, 246), (202, 256)),
    ("border", (152.8, 145), (152.8, 158)), ("hedge", (188.5, 142), (202, 142)), ("border", (202.6, 158), (202.6, 167)),
    ("border", (98, 43), (113, 43)), ("border", (127, 43), (142, 43)), ("hedge", (97, 60), (102, 60)),
    ("border", (44, 143), (58, 143)), ("hedge", (67, 142.4), (83, 142.4)), ("border", (38.4, 160), (38.4, 169)),
    ("border", (40, 301), (54, 301)), ("border", (72, 301), (86, 301)), ("border", (140, 301), (154, 301)),
    ("border", (166, 301), (180, 301)),
]
TREES = [(103, 48.6), (100, 54.6), (200, 150), (43, 176), (52, 185), (74, 146.4), (162, 178), (200, 290), (200, 246)]


def dressing() -> tuple[list[dict], list[dict]]:
    """What makes the five squares five: their terraces, beds and trees."""
    greens = [
        {"id": f"gracia_green_{n}", "kind": kind, "points": [list(a), list(b)], "baseY": Y,
         "height": 0.8 if kind == "hedge" else 0.45}
        for n, (kind, a, b) in enumerate(GREENS, 1)
    ]
    props = []
    for square, spots in TERRACES.items():
        for n, (x, z) in enumerate(spots, 1):
            props.append({"id": f"{square}_bar_table_{n}", "kind": "cafe_table", "x": x, "z": z, "y": Y})
            props.append({"id": f"{square}_bar_chair_{n}", "kind": "cafe_chair", "x": x, "z": z + 0.7, "y": Y})
            if n % 2:
                props.append({"id": f"{square}_bar_parasol_{n}", "kind": "parasol", "x": x + 0.9, "z": z + 2.0, "y": Y})
    props += [{"id": f"gracia_tree_{n}", "kind": "tree", "x": x, "z": z, "y": Y} for n, (x, z) in enumerate(TREES, 1)]
    return greens, props


def build() -> dict:
    # Five plazas + connecting street paving slabs (all at elevation Y = 0.15)
    surfaces = [
        *RUGS,
        # Plazas
        {"id": "plaza_vila", "kind": "paving", "x0": 35, "x1": 95, "z0": 245, "z1": 300, "elevation": Y},
        {"id": "plaza_sol", "kind": "paving", "x0": 135, "x1": 195, "z0": 240, "z1": 295, "elevation": Y},
        {"id": "plaza_diamant", "kind": "paving", "x0": 150, "x1": 205, "z0": 140, "z1": 195, "elevation": Y},
        {"id": "plaza_virreina", "kind": "paving", "x0": 90, "x1": 150, "z0": 40, "z1": 95, "elevation": Y},
        {"id": "plaza_revolucio", "kind": "paving", "x0": 35, "x1": 90, "z0": 140, "z1": 195, "elevation": Y},
        # Connecting streets (real Gràcia width: 10 m)
        {"id": "carrer_virtut", "kind": "paving", "x0": 95, "x1": 135, "z0": 265, "z1": 275, "elevation": Y, "bend": ["nearly", 0.8]},
        {"id": "carrer_asturies", "kind": "paving", "x0": 165, "x1": 175, "z0": 195, "z1": 240, "elevation": Y, "bend": ["arc", 3]},
        {"id": "carrer_torrijos_s", "kind": "paving", "x0": 140, "x1": 150, "z0": 95, "z1": 165, "elevation": Y, "bend": ["s", -2.4]},
        {"id": "carrer_torrijos_e", "kind": "paving", "x0": 140, "x1": 150, "z0": 155, "z1": 165, "elevation": Y},
        {"id": "carrer_lor", "kind": "paving", "x0": 90, "x1": 100, "z0": 95, "z1": 165, "elevation": Y, "bend": ["kink", -3]},
        {"id": "carrer_verdi", "kind": "paving", "x0": 60, "x1": 70, "z0": 195, "z1": 245, "elevation": Y, "bend": ["drift", 2.6]},
        {"id": "carrer_terol", "kind": "paving", "x0": 90, "x1": 150, "z0": 162, "z1": 172, "elevation": Y, "bend": ["nearly", -0.7]},
        # Open south promenade strip (diorama front)
        {"id": "front_promenade", "kind": "paving", "x0": 15, "x1": 225, "z0": 295, "z1": 310, "elevation": Y},
    ]

    # Travessera de Gràcia along the open south front
    roads = [
        {
            "id": "travessera_gracia",
            "name": "Travessera de Gràcia",
            "points": [[15, 315], [225, 315]],
            "carriagewayWidth": 7,
            "sidewalkLeft": 1.5,
            "sidewalkRight": 3,
            "curbHeight": Y,
        }
    ]

    # City blocks framing the five plazas and streets; NO buildings in the south front band (z > 295)
    parcels = [
        # North crown behind Plaça de la Virreina (church & facades)
        {"id": "virreina_church", "x0": 95, "x1": 145, "z0": 15, "z1": 40, "floors": 5, "color": "#d8be98", "faces": ["+z"]},
        {"id": "north_w_block", "x0": 15, "x1": 90, "z0": 15, "z1": 95, "floors": 4, "color": "#cfa67e", "faces": ["+x", "+z"]},
        {"id": "north_e_block", "x0": 150, "x1": 225, "z0": 15, "z1": 95, "floors": 4, "color": "#dfc39c", "faces": ["-x", "+z"]},
        # Upper-mid blocks between Virreina and Revolució / Diamant
        {"id": "mid_nw_block", "x0": 15, "x1": 90, "z0": 95, "z1": 140, "floors": 4, "color": "#d9b48f", "faces": ["+z", "+x"]},
        {"id": "mid_center_n", "x0": 100, "x1": 140, "z0": 95, "z1": 162, "floors": 5, "color": "#e0c29b", "faces": ["+z", "-x", "+x"]},
        {"id": "mid_ne_block", "x0": 150, "x1": 225, "z0": 95, "z1": 140, "floors": 4, "color": "#cfa07a", "faces": ["+z", "-x"]},
        # Side edges flanking Revolució and Diamant
        {"id": "west_rev_block", "x0": 15, "x1": 35, "z0": 140, "z1": 295, "floors": 4, "color": "#d6ab83", "faces": ["+x"]},
        {"id": "east_dia_block", "x0": 205, "x1": 225, "z0": 140, "z1": 295, "floors": 4, "color": "#dfc097", "faces": ["-x"]},
        # Lower-mid blocks between Revolucio/Diamant and Vila/Sol
        {"id": "low_w_block", "x0": 35, "x1": 60, "z0": 195, "z1": 245, "floors": 4, "color": "#d9b48f", "faces": ["+x", "+z", "-z"]},
        {"id": "low_center_block", "x0": 70, "x1": 165, "z0": 172, "z1": 240, "floors": 5, "color": "#e3c9a0", "faces": ["-z", "+z", "-x", "+x"]},
        {"id": "low_e_block", "x0": 175, "x1": 205, "z0": 195, "z1": 240, "floors": 4, "color": "#cfa07a", "faces": ["-x", "+z", "-z"]},
        # Block between Vila and Sol (north of Carrer de la Virtut and south of it)
        {"id": "vila_sol_n", "x0": 95, "x1": 135, "z0": 240, "z1": 265, "floors": 4, "color": "#dcba92", "faces": ["+z", "-x", "+x"]},
        {"id": "vila_sol_s", "x0": 95, "x1": 135, "z0": 275, "z1": 295, "floors": 3, "color": "#d4ad86", "faces": ["-z", "+z", "-x", "+x"]},
    ]

    # Perimeter barriers around the diorama edges
    barriers = [
        {"id": "edge_south", "kind": "perimeter", "points": [[15, 321.5], [225, 321.5]], "height": 1.0},
        {"id": "edge_west", "kind": "perimeter", "points": [[15, 295], [15, 321.5]], "height": 1.0},
        {"id": "edge_east", "kind": "perimeter", "points": [[225, 295], [225, 321.5]], "height": 1.0},
    ]

    greens, dressed = dressing()
    barriers += greens
    props = dressed
    props.extend(plaza_furniture("vila", 65, 272, 48, 42))
    props.extend(plaza_furniture("sol", 165, 267, 48, 42))
    props.extend(plaza_furniture("diamant", 177, 167, 44, 42))
    props.extend(plaza_furniture("virreina", 120, 67, 48, 42))
    props.extend(plaza_furniture("rev", 62, 167, 44, 42))
    # Signature landmarks (grey box): Vila clock tower kiosk, Revolució kiosk, Sol terrace tables
    props.append({"id": "vila_clock_kiosk", "kind": "kiosk", "x": 65, "z": 266, "y": Y})
    props.append({"id": "rev_kiosk", "kind": "kiosk", "x": 58, "z": 162, "y": Y})
    for idx, tx in enumerate([178, 182, 186], start=1):
        props.append({"id": f"sol_table_{idx}", "kind": "cafe_table", "x": tx, "z": 268, "y": Y})
    # Plaça de la Vila signature leash trick: leaning chair tower (sim/chair_tower.gd) + pastry cart Look-Up spot
    # loose earth round Diamant, one patch with something under it (docs/specs/buried-find.md)
    for n, (ex, ez) in enumerate([(169.5, 151.2), (173.4, 181.4), (184.4, 183.0), (189.6, 165.8)], 1):
        props.append({"id": f"diamant_earth_{n}", "kind": "loose_earth", "variant": "ham", "x": ex, "z": ez, "y": Y})
    props.append({"id": "vila_chairs", "kind": "chair_tower", "x": 78.0, "z": 262.0, "y": Y})
    props.append({"id": "vila_bakery", "kind": "candy_cart", "x": 54.0, "z": 265.0, "y": Y})
    # Super Whirl bowling clusters within 6.5 m of Sol & Virreina central lamps
    for idx, (px, pz) in enumerate([(169.5, 263.5), (170.3, 264.2), (124.5, 63.5), (125.3, 64.2)], start=1):
        props.append({"id": f"gracia_whirl_pot_{idx}", "kind": "flower_pot", "x": px, "z": pz, "y": Y})
    for idx, (px, pz) in enumerate([(160.5, 263.5), (115.5, 63.5)], start=1):
        props.append({"id": f"gracia_whirl_box_{idx}", "kind": "cardboard_box", "x": px, "z": pz, "y": Y})
    # The dog groomer's van, where the first walk ends (docs/specs/furgoneta.md)
    props.append({"id": "gracia_furgoneta", "kind": "fur-goneta", "x": 192, "z": 277.5, "y": Y})
    # Bollards lining the south promenade kerb along Travessera de Gràcia
    for i, bx in enumerate(range(30, 215, 12), start=1):
        props.append({"id": f"front_bollard_{i}", "kind": "bollard", "x": bx, "z": 309.5, "y": Y})
    # Kerbside life on the promenade (backlog 46): a recycling row, one
    # container per stream, and a shared-bike dock; both clear of the walk
    # to Travessera at x 120
    for i, stream in enumerate(["resta", "envasos", "paper", "vidre", "organica"]):
        props.append(
            {"id": f"front_recycling_{stream}", "kind": "container", "variant": stream, "x": 196.6 + i * 1.8, "z": 304.5, "y": Y}
        )
    props.append({"id": "front_bike_dock", "kind": "bike_dock", "x": 34, "z": 304.5, "y": Y})
    # Overhead Festa de Gràcia street garlands & wrappable streamer poles spanning Carrer de la Virtut
    for i, gx in enumerate([104, 115, 126], start=1):
        props.append(
            {"id": f"festa_garland_{i}", "kind": "garland", "x": gx, "z": 265.5, "y": Y, "to": [gx, 274.5]}
        )
        pz = 266.2 if i % 2 == 1 else 273.8
        props.append({"id": f"virtut_streamer_pole_{i}", "kind": "bollard", "x": gx, "z": pz, "y": Y})

    # Full five-plaza loop route (clear of every prop!)
    # Vila -> Virtut -> Sol -> Asturies -> Diamant -> Terol/Torrijos -> Virreina -> L'Or -> Revolució -> Verdi -> Vila
    loop_pts = [
        (55, 282, "Plaça de la Vila (Cafè del Rellotge)"),
        (88, 270, "Plaça de la Vila east"),
        (142, 270, "Plaça del Sol (Bar La Terrasseta)"),
        (170, 255, "Plaça del Sol north"),
        (170, 167, "Plaça del Diamant (Vermuteria El Diamantet)"),
        (144, 167, "Carrer de Torrijos south"),
        (144, 78, "Plaça de la Virreina east"),
        (120, 78, "Plaça de la Virreina (Gelateria Virreina)"),
        (94, 78, "Carrer de l'Or north"),
        (94, 167, "Plaça de la Revolució east"),
        (65, 167, "Plaça de la Revolució (Llibreria Revolució)"),
        (65, 252, "Carrer de Verdi south"),
        (55, 282, "Back at Plaça de la Vila"),
    ]
    anchors = [
        {"id": "spawn_dog", "kind": "spawn", "label": "Dog start (Vila)", "x": 52, "z": 284, "y": Y},
        {"id": "spawn_human", "kind": "spawn", "label": "Human start (Vila)", "x": 55, "z": 282, "y": Y},
    ]
    for i, (rx, rz, label) in enumerate(loop_pts):
        anchors.append({"id": f"route_{i}", "kind": "poi", "label": label, "x": rx, "z": rz, "y": Y})

    # Two-plaza tutorial route for "The first walk" (backlog 32): Vila -> Virtut -> Sol
    first_walk_pts = [
        (60.6, 277.2, "Start in Plaça de la Vila"),
        (63.4, 275.4, "Wait by Vila's big lamp"),
        (88, 270, "Leave Vila by Carrer de la Virtut"),
        (142, 270, "Enter Plaça del Sol"),
        (153, 262, "Past Sol's pigeons"),
        (165, 276, "Cross Plaça del Sol"),
        (184, 276, "Finish by Bar La Terrasseta"),
    ]
    anchors.append({"id": "lesson_human", "kind": "spawn", "label": "The first walk: human", "x": 60.6, "z": 277.2, "y": Y})
    anchors.append({"id": "lesson_dog", "kind": "spawn", "label": "The first walk: dog", "x": 61.6, "z": 274.6, "y": Y})
    for i, (rx, rz, label) in enumerate(first_walk_pts):
        anchors.append({"id": f"first_walk_{i}", "kind": "poi", "label": label, "x": rx, "z": rz, "y": Y})
    # Pigeon flock spots (clear of solids and off the human's route)
    flock_spots = [
        ("flock_vila", "Pigeons in Plaça de la Vila", 50, 260),
        ("flock_sol", "Pigeons in Plaça del Sol", 152, 255),
        ("flock_diamant", "Pigeons in Plaça del Diamant", 185, 155),
        ("flock_virreina", "Pigeons in Plaça de la Virreina", 108, 56),
        ("flock_rev", "Pigeons in Plaça de la Revolució", 48, 178),
    ]
    for fid, label, fx, fz in flock_spots:
        anchors.append({"id": fid, "kind": "flock", "label": label, "x": fx, "z": fz, "y": Y})

    # Named plaza and street POI anchors for missions, drives and in-world labels
    pois = [
        ("plaza_vila", "Plaça de la Vila de Gràcia", 65, 278),
        ("plaza_sol", "Plaça del Sol", 165, 274),
        ("plaza_diamant", "Plaça del Diamant", 177, 174),
        ("plaza_virreina", "Plaça de la Virreina", 120, 74),
        ("plaza_revolucio", "Plaça de la Revolució", 62, 174),
        ("street_travessera", "Travessera de Gràcia", 120, 306),
        ("street_virtut", "Carrer de la Virtut", 115, 270),
        ("street_asturies", "Carrer d'Asturies", 170, 212),
        ("street_torrijos", "Carrer de Torrijos", 144, 122),
        ("street_lor", "Carrer de l'Or", 94, 122),
        ("street_verdi", "Carrer de Verdi", 65, 212),
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        ("find_shelter", "Air-raid shelter door", 174, 186),
        ("find_cat", "Cat in a window on Carrer de l'Or", 97, 130),
        ("find_cinema", "Cinema door on Carrer de Verdi", 68, 225),
    ]
    for pid, label, px, pz in pois:
        anchors.append({"id": pid, "kind": "poi", "label": label, "x": px, "z": pz, "y": Y})

    # Petanca court in Plaça de la Virreina (backlog 33: El Barri)
    anchors.append({"id": "petanca_0", "kind": "petanca", "label": "Petanca throw", "x": 106, "z": 72, "y": Y})
    anchors.append({"id": "petanca_1", "kind": "petanca", "label": "Petanca jack", "x": 116, "z": 72, "y": Y})

    # El Barri mission route (Revolució -> Carrer de l'Or -> Virreina -> Torrijos -> Diamant)
    el_barri_pts = [
        (65, 167, "Start in Plaça de la Revolució"),
        (94, 167, "Turn north onto Carrer de l'Or"),
        (94, 78, "Enter Plaça de la Virreina"),
        (120, 78, "Pass the petanca court"),
        (144, 78, "Leave by Carrer de Torrijos"),
        (144, 167, "Arrive by Plaça del Diamant"),
        (170, 167, "Finish in Plaça del Diamant"),
    ]
    for i, (rx, rz, label) in enumerate(el_barri_pts):
        anchors.append({"id": f"el_barri_{i}", "kind": "poi", "label": label, "x": rx, "z": rz, "y": Y})
    anchors.append({"id": "el_barri_start_dog", "kind": "spawn", "label": "El Barri dog start", "x": 62, "z": 169, "y": Y})
    anchors.append({"id": "el_barri_start_human", "kind": "spawn", "label": "El Barri human start", "x": 65, "z": 167, "y": Y})

    # El Gegant patrol anchors in Plaça de la Vila (backlog 35: Festa de Gràcia)
    anchors.append({"id": "gegant_0", "kind": "gegant", "label": "El Gegant west", "x": 52, "z": 274, "y": Y})
    anchors.append({"id": "gegant_1", "kind": "gegant", "label": "El Gegant east", "x": 78, "z": 274, "y": Y})
    # El Gegant as a boss (docs/specs/bosses.md): where he breaks from the
    # parade, and your human's round of the plaza's south half
    anchors.append({"id": "gegant_home", "kind": "boss", "label": "El Gegant: where he breaks loose", "x": 66, "z": 279, "y": Y})
    anchors.append({"id": "bout_dog", "kind": "spawn", "label": "El Gegant: dog start", "x": 57, "z": 279, "y": Y})
    anchors.append({"id": "bout_human", "kind": "spawn", "label": "El Gegant: human start", "x": 56, "z": 277, "y": Y})
    bout_pts = [(60, 276.5), (72, 276.5), (74, 282), (58, 282.5), (80, 276), (90, 270)]
    for i, (rx, rz) in enumerate(bout_pts):
        anchors.append({"id": f"bout_{i}", "kind": "poi", "label": f"El Gegant: round the plaza {i}", "x": rx, "z": rz, "y": Y})
    # Castellers human tower in Plaça del Diamant (catalogue #3, backlog 35)
    anchors.append({"id": "castellers_0", "kind": "castellers", "label": "Castellers in Diamant", "x": 182, "z": 160, "y": Y})
    # Festa de Gràcia route: a loop under four decorated streets, back to the giant
    festa_pts = [
        (55, 282, "Start in Plaça de la Vila"),
        (88, 270, "Enter decorated Carrer de la Virtut"),
        (142, 270, "Arrive in Plaça del Sol"),
        (170, 255, "Up the second decorated street"),
        (170, 167, "Arrive in Plaça del Diamant"),
        (144, 167, "Into the third decorated street"),
        (94, 167, "Out of it again"),
        (65, 167, "Turn for home"),
        (65, 252, "Down the fourth decorated street"),
        (58, 268, "Back to El Gegant in Plaça de la Vila"),
    ]
    for i, (rx, rz, label) in enumerate(festa_pts):
        anchors.append({"id": f"festa_{i}", "kind": "poi", "label": label, "x": rx, "z": rz, "y": Y})

    # Surveillance mounts across all five plazas and connecting streets (backlog 31)
    cam_mounts = [
        ("cam_vila_sw", "Camera over Vila south-west", 44, 290, 9.0),
        ("cam_vila_ne", "Camera over Vila north-east", 86, 254, 9.0),
        ("cam_virtut_mid", "Camera over Carrer de la Virtut", 115, 270, 9.0),
        ("cam_sol_sw", "Camera over Sol south-west", 144, 286, 9.0),
        ("cam_sol_se", "Camera over Sol south-east", 186, 286, 9.0),
        ("cam_sol_ne", "Camera over Sol north-east", 186, 250, 9.0),
        ("cam_asturies_s", "Camera over Carrer d'Asturies south", 170, 228, 9.0),
        ("cam_asturies_n", "Camera over Carrer d'Asturies north", 170, 198, 9.0),
        ("cam_diamant_sw", "Camera over Diamant south-west", 156, 185, 9.0),
        ("cam_diamant_ne", "Camera over Diamant north-east", 196, 150, 9.0),
        ("cam_torrijos_s", "Camera over Carrer de Torrijos south", 144, 150, 9.0),
        ("cam_torrijos_mid", "Camera over Carrer de Torrijos mid", 144, 122, 9.0),
        ("cam_torrijos_n", "Camera over Carrer de Torrijos north", 144, 95, 9.0),
        ("cam_virreina_se", "Camera over Virreina south-east", 141, 86, 9.0),
        ("cam_virreina_nw", "Camera over Virreina north-west", 99, 50, 9.0),
        ("cam_lor_n", "Camera over Carrer de l'Or north", 94, 95, 9.0),
        ("cam_lor_mid", "Camera over Carrer de l'Or mid", 94, 122, 9.0),
        ("cam_lor_s", "Camera over Carrer de l'Or south", 94, 150, 9.0),
        ("cam_terol_mid", "Camera over Carrer de Terol", 118, 167, 9.0),
        ("cam_rev_se", "Camera over Revolució south-east", 82, 185, 9.0),
        ("cam_rev_nw", "Camera over Revolució north-west", 44, 150, 9.0),
        ("cam_verdi_n", "Camera over Carrer de Verdi north", 65, 198, 9.0),
        ("cam_verdi_s", "Camera over Carrer de Verdi south", 65, 228, 9.0),
    ]
    for cid, label, cx, cz, cy in cam_mounts:
        anchors.append({"id": cid, "kind": "camera", "label": label, "x": cx, "z": cz, "y": cy})

    # Live traffic hazards along Travessera de Gràcia (backlog 34)
    hazards = [
        ("hazard_scooter_0", "Scooter west", 25, 313.5, 0.0),
        ("hazard_scooter_1", "Scooter east", 215, 313.5, 0.0),
        ("hazard_van_0", "Delivery van east", 215, 317.5, 0.0),
        ("hazard_van_1", "Delivery van west", 25, 317.5, 0.0),
        ("hazard_bike_0", "Bike Travessera west", 25, 311.5, 0.0),
        ("hazard_bike_1", "Bike Travessera east", 215, 311.5, 0.0),
    ]
    for hid, label, hx, hz, hy in hazards:
        anchors.append({"id": hid, "kind": "hazard", "label": label, "x": hx, "z": hz, "y": hy})

    # Live pedestrians and NPC dog walkers across the five plazas (backlog 34)
    crowd = [
        ("crowd_ped_a_0", "Vila walkers west", 48, 282),
        ("crowd_ped_a_1", "Vila walkers east", 82, 282),
        ("crowd_ped_b_0", "Sol walkers west", 148, 282),
        ("crowd_ped_b_1", "Sol walkers east", 182, 282),
        ("crowd_ped_c_0", "Diamant walkers west", 162, 169),
        ("crowd_ped_c_1", "Diamant walkers east", 192, 169),
        ("crowd_ped_d_0", "Virreina walkers west", 104, 82),
        ("crowd_ped_d_1", "Virreina walkers east", 138, 82),
        ("crowd_ped_e_0", "Revolució walkers west", 48, 169),
        ("crowd_ped_e_1", "Revolució walkers east", 78, 169),
        ("crowd_walker_a_0", "Dog walker Vila", 50, 279),
        ("crowd_walker_a_1", "Dog walker Sol", 80, 279),
        ("crowd_walker_b_0", "Dog walker Virreina west", 104, 62),
        ("crowd_walker_b_1", "Dog walker Virreina east", 136, 62),
    ]
    for cid, label, cx, cz in crowd:
        anchors.append({"id": cid, "kind": "crowd", "label": label, "x": cx, "z": cz, "y": Y})
    # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
    pests = [
        ("pest_vila_pickpocket", "pickpocket", "Pickpocket by Vila terrace", 87.0, 282.5),
        ("pest_sol_pickpocket", "pickpocket", "Pickpocket by Sol terrace", 171.5, 266.0),
        ("pest_virreina_dog", "pest_dog", "Unfriendly dog by Virreina corner", 98.5, 81.0),
        ("pest_diamant_dog", "pest_dog", "Unfriendly dog on Diamant shortcut", 173.5, 163.0),
    ]
    for pid, pkind, label, px, pz in pests:
        anchors.append({"id": pid, "kind": pkind, "label": label, "x": px, "z": pz, "y": Y})
    # Plaça de la Vila chair tower anchor & busker Look-Up spots
    anchors.append({"id": "chairs_0", "kind": "chairs", "label": "The chair tower in Vila", "x": 78.0, "z": 262.0, "y": Y})
    anchors.append({"id": "musician_sol", "kind": "musician", "label": "Plaça del Sol busker", "x": 158.0, "z": 264.0, "y": Y})
    anchors.append({"id": "musician_virreina", "kind": "musician", "label": "Plaça de la Virreina busker", "x": 114.0, "z": 64.0, "y": Y})
    # Floating L-E-A-S-H letters along the Gràcia neighborhood loop (backlog 90)
    for glyph, lx, lz in [("L", 78.0, 167.0), ("E", 94.0, 122.0), ("A", 118.0, 72.0), ("S", 144.0, 122.0), ("H", 174.0, 171.0)]:
        anchors.append({"id": f"letter_{glyph.lower()}", "kind": "letter", "label": glyph, "x": lx, "z": lz, "y": Y})
    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 240, "z0": 0, "z1": 330},
            "seaLevel": -2,
            "style": "gracia",
            "style": "gracia",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "gracia_loop",
                "label": "Vila de Gràcia (five-plaza loop)",
                "bounds": {"x0": 0, "x1": 240, "z0": 0, "z1": 330},
                "surfaces": surfaces,
                "roads": roads,
                "parcels": parcels,
                "barriers": barriers,
                "crossings": [],
                "props": props,
                "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(carry(dress(shape(build())))) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
