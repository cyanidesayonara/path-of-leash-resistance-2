"""Generates data/layouts/eixample.json (M5 Season 1: fourth playable barri).

Dreta de l'Eixample Superilla in TownMapV2 format (254 x 150 m, open south):
  - Iconic Eixample blocks with stepped xamfrà (chamfered corner) setbacks
    framing the pedestrianized Superilla Consell de Cent x Enric Granados plaza
  - Wide tree-lined Panot boulevards, timber superilla benches & planters,
    corner modernista cafe terraces, and a live south Carrer d'Aragó avenue
  - The Passeig de Gràcia east of it: hexagon tiles, bench-lampposts, the
    house of bones and the stepped gable on one side, the stone quarry over
    the way (docs/specs/eixample.md)
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "eixample.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (90, 118),
    (150, 116),
    (174, 114),
    (174, 20),
    (175, 76),
    (112, 79),
    (96, 73),
    (92, 64),
    (90, 20),
    (86, 59),
    (86, 96),
    (88, 100),
]

# The Passeig de Gràcia: its west pavement, its carriageway, its east one.
WEST, STREET, EAST, FAR = 168, 184, 200, 214
NORTH = 12

Y = 0.15  # Panot sidewalk & superilla plaza elevation (m)


# The superilla's beds, where the cars were: x0, x1, z of each, two borders deep.
BEDS = [
    (14, 27, 69.0), (31, 38, 69.0), (133, 145, 83.5), (149, 164, 83.5),
    (14, 27, 83.5), (31, 45, 83.5), (149, 164, 69.0), (133, 138, 69.0),
    (56, 62, 48.0), (57, 65, 103.5), (116, 124, 103.5), (74, 80, 70.0), (100, 106, 70.0), (74, 80, 82.0), (100, 106, 82.0),
]
# And Granados', up its two sides: x, z0, z1.
RUNS = [(79.0, 14, 28), (101.0, 14, 28), (79.0, 36, 44), (101.0, 36, 43)]


def beds() -> list[dict]:
    ends = [((x0, z + side), (x1, z + side)) for x0, x1, z in BEDS for side in (-0.9, 0.9)] + [((x, z0), (x, z1)) for x, z0, z1 in RUNS]
    return [
        {"id": f"superilla_bed_{n}", "kind": "border", "points": [list(a), list(b)], "baseY": Y, "height": 0.45}
        for n, (a, b) in enumerate(ends)
    ]


# Cars (docs/specs/street-life.md): down the Passeig and round into Aragó, up from it, and
# straight along it; and who is parked at the curbs, clear of the crossing.
CURB_ROWS = {185.25: (16, 21.2, 31.6, 36.8, 42, 52.4, 99, 104.2, 114.6), 198.75: (16, 26.4, 31.6, 42, 47.2, 57.6, 93.8, 104.2, 109.4)}
TAXI_RANK = ((185.25, 99), (185.25, 104.2), (198.75, 93.8))


def corner(a: tuple, mid: tuple, b: tuple, r: float = 5.0) -> list[tuple]:
    """From `a` round `mid` to `b`, a bend of four short pieces."""
    def off(p: tuple) -> tuple:
        d = ((p[0] - mid[0]) ** 2 + (p[1] - mid[1]) ** 2) ** 0.5
        return mid[0] + (p[0] - mid[0]) / d * r, mid[1] + (p[1] - mid[1]) / d * r
    p, q = off(a), off(b)
    bend = [tuple((1 - t) ** 2 * p[k] + 2 * t * (1 - t) * mid[k] + t * t * q[k] for k in (0, 1)) for t in (0, 0.25, 0.5, 0.75, 1)]
    return [a, *bend, b]


def cars() -> list[dict]:
    lane = 133.9
    lines = {
        "down": corner((188.3, NORTH), (188.3, lane), (242, lane)),
        "up_a": corner((12, lane), (195.9, lane), (195.9, NORTH), 3.0),
        "up_b": corner((12, lane), (193.1, lane), (193.1, NORTH), 3.0),
        "past": [(12, lane), (242, lane)],
    }
    return [
        {"id": f"car_{name}_{n}", "kind": "car", "label": f"Cars: {name}", "x": round(x, 2), "z": round(z, 2), "y": 0.0}
        for name, line in lines.items() for n, (x, z) in enumerate(line)
    ]


def parked() -> list[dict]:
    return [
        {"id": f"parked_{'taxi' if (x, z) in TAXI_RANK else 'car'}_{int(x)}_{n}", "kind": "parked_car",
         "x": x, "z": z, "y": 0.0, "yaw": 90 if x < 192 else -90}
        for x, row in CURB_ROWS.items() for n, z in enumerate(row)
    ]


def build() -> dict:
    surfaces = [
        # two sand gardens either side of the lamp, laid over the granite
        {"id": "superilla_sand_w", "kind": "paving", "x0": 71, "x1": 83, "z0": 63, "z1": 89, "elevation": Y},
        {"id": "superilla_sand_e", "kind": "paving", "x0": 97, "x1": 109, "z0": 63, "z1": 89, "elevation": Y},
        # Pedestrianized Superilla intersection + wide Eixample boulevards
        # the four sides of the crossing, painted with games
        {"id": "superilla_games_w", "kind": "paving", "x0": 55, "x1": 67, "z0": 60, "z1": 92, "elevation": Y},
        {"id": "superilla_games_e", "kind": "paving", "x0": 113, "x1": 125, "z0": 60, "z1": 92, "elevation": Y},
        {"id": "superilla_games_n", "kind": "paving", "x0": 72, "x1": 108, "z0": 46, "z1": 58, "elevation": Y},
        {"id": "superilla_games_s", "kind": "paving", "x0": 72, "x1": 108, "z0": 94, "z1": 106, "elevation": Y},
        {"id": "superilla_core", "kind": "paving", "x0": 54, "x1": 126, "z0": 44, "z1": 108, "elevation": Y},
        {"id": "consell_de_cent", "kind": "paving", "x0": 12, "x1": 168, "z0": 62, "z1": 90, "elevation": Y},
        {"id": "enric_granados", "kind": "paving", "x0": 72, "x1": 108, "z0": 12, "z1": 126, "elevation": Y},
        {"id": "arago_promenade", "kind": "paving", "x0": 12, "x1": WEST, "z0": 108, "z1": 126, "elevation": Y},
        {"id": "passeig_west", "kind": "paving", "x0": WEST, "x1": STREET, "z0": NORTH, "z1": 126, "elevation": Y},
        {"id": "passeig_east", "kind": "paving", "x0": EAST, "x1": 242, "z0": NORTH, "z1": 126, "elevation": Y},
    ]

    roads = [
        {
            "id": "carrer_arago",
            "name": "Carrer d'Aragó",
            "points": [[12, 132], [242, 132]],
            "carriagewayWidth": 8,
            "sidewalkLeft": 0,
            "sidewalkRight": 4,
            "curbHeight": Y,
        },
        {
            "id": "passeig_de_gracia",
            "name": "Passeig de Gràcia",
            "points": [[192, NORTH], [192, 127]],
            "carriagewayWidth": 16,
            "sidewalkLeft": 0,
            "sidewalkRight": 0,
            "curbHeight": Y,
        },
    ]

    # Four Eixample blocks with xamfrà corner setbacks facing the Superilla;
    # south blocks sit north of z=108 so the diorama front stays open.
    parcels = [
        # NW Eixample block (stepped xamfrà setback at SE corner)
        {"id": "eix_nw_main", "x0": 12, "x1": 54, "z0": 12, "z1": 62, "floors": 5, "color": "#e2c59f", "faces": ["+x", "+z"]},
        {"id": "eix_nw_wing", "x0": 54, "x1": 72, "z0": 12, "z1": 44, "floors": 5, "color": "#e7d3b3", "faces": ["+x", "+z"]},
        # NE Eixample block (stepped xamfrà setback at SW corner)
        {"id": "eix_ne_main", "x0": 126, "x1": 154, "z0": 12, "z1": 62, "floors": 5, "color": "#d9b48f", "faces": ["-x", "+z"]},
        {"id": "eix_passeig_n", "x0": 154, "x1": WEST, "z0": 12, "z1": 33, "floors": 5, "color": "#dcc7a4", "faces": ["+x"]},
        # The block of discord: each architect against the next
        {"id": "pg_batllo_e", "x0": 154, "x1": WEST, "z0": 33, "z1": 47, "floors": 5.8, "color": "#c9b391", "faces": ["+x"]},
        {"id": "pg_amatller_e", "x0": 154, "x1": WEST, "z0": 47, "z1": 62, "floors": 4.6, "color": "#dcc3a0", "faces": ["+x"]},
        # Over the way: the stone quarry on its corner, homes either side
        {"id": "eix_east_n", "x0": FAR, "x1": 242, "z0": 12, "z1": 50, "floors": 5, "color": "#d5bd97", "faces": ["-x", "+z"]},
        {"id": "pg_pedrera_w", "x0": FAR, "x1": 242, "z0": 56, "z1": 104, "floors": 6, "color": "#d5cab4", "faces": ["-x"]},
        {"id": "eix_ne_wing", "x0": 108, "x1": 126, "z0": 12, "z1": 44, "floors": 5, "color": "#dfc39c", "faces": ["-x", "+z"]},
        # SW & SE side blocks framing Consell de Cent
        {"id": "eix_sw_block", "x0": 12, "x1": 54, "z0": 90, "z1": 108, "floors": 4, "color": "#dcc29c", "faces": ["+x", "-z", "+z"]},
        {"id": "eix_se_block", "x0": 126, "x1": 168, "z0": 90, "z1": 108, "floors": 4, "color": "#cfa67e", "faces": ["-x", "-z", "+z"]},
    ]

    props = [
        # Central Superilla plaza: modernista lamp, planters, benches & kiosk
        {"id": "superilla_lamp_c", "kind": "lamppost", "x": 90, "z": 76, "y": Y, "height": 6.0},
        {"id": "superilla_kiosk", "kind": "kiosk", "x": 68, "z": 54, "y": Y},
        {"id": "superilla_planter_nw", "kind": "flower_bed", "x": 76, "z": 66, "y": Y},
        {"id": "superilla_planter_ne", "kind": "flower_bed", "x": 104, "z": 66, "y": Y},
        {"id": "superilla_planter_sw", "kind": "flower_bed", "x": 76, "z": 86, "y": Y},
        {"id": "superilla_planter_se", "kind": "flower_bed", "x": 104, "z": 86, "y": Y},
        {"id": "superilla_bench_n", "kind": "bench", "x": 90, "z": 58, "y": Y},
        {"id": "superilla_bench_s", "kind": "bench", "x": 90, "z": 94, "y": Y},
        # Enric Granados boulevard plane trees
        {"id": "granados_tree_nw", "kind": "tree", "x": 76, "z": 32, "y": Y, "height": 7.0},
        {"id": "granados_tree_ne", "kind": "tree", "x": 104, "z": 32, "y": Y, "height": 7.0},
        {"id": "granados_tree_sw", "kind": "tree", "x": 76, "z": 104, "y": Y, "height": 7.0},
        {"id": "granados_tree_se", "kind": "tree", "x": 104, "z": 104, "y": Y, "height": 7.0},
        # Consell de Cent boulevard trees & lamps
        {"id": "consell_tree_w1", "kind": "tree", "x": 30, "z": 68, "y": Y, "height": 7.0},
        {"id": "consell_tree_w2", "kind": "tree", "x": 30, "z": 84, "y": Y, "height": 7.0},
        {"id": "consell_tree_e1", "kind": "tree", "x": 150, "z": 68, "y": Y, "height": 7.0},
        {"id": "consell_tree_e2", "kind": "tree", "x": 150, "z": 84, "y": Y, "height": 7.0},
        {"id": "consell_lamp_w", "kind": "lamppost", "x": 48, "z": 76, "y": Y},
        {"id": "consell_lamp_e", "kind": "lamppost", "x": 132, "z": 76, "y": Y},
        # Young trees in the superilla's beds, more planes up Granados
        *[{"id": f"bed_tree_{n}", "kind": "tree", "x": x, "z": z, "y": Y, "height": 5.6} for n, (x, z) in enumerate([
            (20, 69), (35, 69), (20, 83.5), (40, 83.5), (139, 83.5), (156, 83.5), (156, 69), (61, 103.5), (120, 103.5), (59, 48),
            (75, 70), (105, 70), (75, 82), (105, 82),
        ])],
        *[{"id": f"granados_tree_{n}", "kind": "tree", "x": x, "z": z, "y": Y, "height": 7.0} for n, (x, z) in enumerate([
            (75, 18), (105, 18), (75, 45), (105, 45), (75, 120), (105, 120), (30, 120), (52, 120), (126, 121), (148, 121),
        ])],
        # Terraces on Granados and at the two southern corners
        *[prop for n, (x, z) in enumerate([
            (82.5, 18), (82.5, 23), (97.5, 18), (97.5, 23), (82.5, 40), (97.5, 40), (58, 98), (63, 98), (117, 99), (122, 99),
        ]) for prop in (
            {"id": f"terrace_t{n}", "kind": "cafe_table", "x": x, "z": z, "y": Y},
            {"id": f"terrace_c{n}a", "kind": "cafe_chair", "x": x, "z": z + 1.2, "y": Y, "yaw": 180},
            {"id": f"terrace_c{n}b", "kind": "cafe_chair", "x": x, "z": z - 1.2, "y": Y},
        )],
        # Benches along the beds
        *[{"id": f"bed_bench_{n}", "kind": "bench", "x": x, "z": z, "y": Y, "yaw": yaw} for n, (x, z, yaw) in enumerate([
            (20, 71.6, 0), (41.5, 81, 180), (139, 81, 180), (156, 71.6, 0), (81.2, 32, 90), (98.8, 32, -90),
        ])],
        # The chess players' corner
        {"id": "chess_t1", "kind": "cafe_table", "x": 101.6, "z": 100.2, "y": Y},
        {"id": "chess_c1", "kind": "cafe_chair", "x": 101.6, "z": 101.4, "y": Y, "yaw": 180},
        {"id": "chess_c2", "kind": "cafe_chair", "x": 101.6, "z": 99.0, "y": Y},
        {"id": "eix_bikes", "kind": "bike_dock", "x": 140, "z": 110.0, "y": Y},
        {"id": "eix_glass", "kind": "container", "variant": "vidre", "x": 36, "z": 110.0, "y": Y},
        {"id": "eix_paper", "kind": "container", "variant": "paper", "x": 37.9, "z": 110.0, "y": Y},
        # Xamfra NE terrace cafe
        {"id": "xamfra_t1", "kind": "cafe_table", "x": 114, "z": 52, "y": Y},
        {"id": "xamfra_t2", "kind": "cafe_table", "x": 120, "z": 52, "y": Y},
        {"id": "xamfra_t3", "kind": "cafe_table", "x": 114, "z": 58, "y": Y},
        {"id": "xamfra_c1", "kind": "cafe_chair", "x": 114, "z": 53.3, "y": Y},
        {"id": "xamfra_c2", "kind": "cafe_chair", "x": 120, "z": 53.3, "y": Y},
        # Bollards & bins along Aragó kerb
        {"id": "arago_bollard_1", "kind": "bollard", "x": 78, "z": 125, "y": Y},
        {"id": "arago_bollard_2", "kind": "bollard", "x": 90, "z": 125, "y": Y},
        {"id": "arago_bollard_3", "kind": "bollard", "x": 102, "z": 125, "y": Y},
        {"id": "eix_bin_1", "kind": "bin", "x": 62, "z": 96, "y": Y},
        # The Passeig de Gràcia: planes along both kerbs, benches of broken
        # tiles with a lamppost growing out of each pair
        *[{"id": f"passeig_tree_{side}{n}", "kind": "tree", "x": x, "z": z, "y": Y, "height": 5.0}
          for side, x in (("w", STREET - 1.6), ("e", EAST + 1.6)) for n, z in enumerate((18, 32, 48.5, 66, 86, 104, 119))],
        *[prop for side, x in (("e", STREET - 2.0), ("w", EAST + 2.0)) for n, z in enumerate((25, 57, 95)) for prop in (
            {"id": f"passeig_lamp_{n}_{side}", "kind": "lamppost", "variant": "passeig", "x": x, "z": z, "y": Y, "height": 5.5},
            {"id": f"passeig_bench_{n}n_{side}", "kind": "bench", "variant": "passeig", "x": x, "z": z - 1.6, "y": Y, "yaw": 90},
            {"id": f"passeig_bench_{n}s_{side}", "kind": "bench", "variant": "passeig", "x": x, "z": z + 1.6, "y": Y, "yaw": 90},
        )],
        {"id": "passeig_bin", "kind": "bin", "x": 181.8, "z": 78, "y": Y},
        {"id": "passeig_bed", "kind": "flower_bed", "x": 172.5, "z": 96, "y": Y},
        {"id": "discord_t1", "kind": "cafe_table", "x": 171.2, "z": 24, "y": Y},
        {"id": "discord_t2", "kind": "cafe_table", "x": 171.2, "z": 28, "y": Y},
        {"id": "discord_c1", "kind": "cafe_chair", "x": 171.2, "z": 25.3, "y": Y},
        {"id": "discord_c2", "kind": "cafe_chair", "x": 171.2, "z": 29.3, "y": Y},
        # Loose cafe props
        {"id": "xamfra_cup_1", "kind": "cup", "x": 114.1, "z": 52.0, "y": Y + 0.75},
        {"id": "xamfra_bot_1", "kind": "bottle", "x": 120.1, "z": 52.0, "y": Y + 0.75},
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 82, "z": 96, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 84, "z": 96, "y": Y},
        # Clear octagonal superilla loop
        {"id": "route_0", "kind": "route", "label": "Superilla west", "x": 64, "z": 80, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Consell west", "x": 40, "z": 76, "y": Y},
        {"id": "route_2", "kind": "route", "label": "Xamfra NW", "x": 64, "z": 62, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Enric Granados north", "x": 90, "z": 36, "y": Y},
        {"id": "route_4", "kind": "route", "label": "Xamfra NE", "x": 112, "z": 62, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Consell east", "x": 140, "z": 76, "y": Y},
        {"id": "route_6", "kind": "route", "label": "Superilla south", "x": 112, "z": 96, "y": Y},
        {"id": "route_7", "kind": "route", "label": "Return south", "x": 84, "z": 96, "y": Y},
        # Pigeon flocks (clear line of sight between perches)
        {"id": "pigeon_0", "kind": "flock", "label": "Superilla north pigeons", "x": 84, "z": 66, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "Superilla south pigeons", "x": 84, "z": 86, "y": Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Granados pigeons", "x": 86, "z": 48, "y": Y},
        # Place labels
        {"id": "place_superilla", "kind": "place", "label": "Superilla Consell de Cent", "x": 90, "z": 76, "y": Y},
        {"id": "place_granados", "kind": "place", "label": "Carrer d'Enric Granados", "x": 90, "z": 32, "y": Y},
        {"id": "place_consell", "kind": "place", "label": "Carrer del Consell de Cent", "x": 40, "z": 76, "y": Y},
        {"id": "place_arago", "kind": "place", "label": "Carrer d'Aragó", "x": 90, "z": 120, "y": Y},
        {"id": "place_passeig", "kind": "place", "label": "Passeig de Gràcia", "x": 175, "z": 76, "y": Y},
        {"id": "place_discordia", "kind": "place", "label": "Illa de la Discòrdia", "x": 174, "z": 44, "y": Y},
        {"id": "pigeon_3", "kind": "flock", "label": "Passeig pigeons", "x": 175, "z": 88, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_chess", "kind": "poi", "label": "Superilla chess tables", "x": 100, "z": 99, "y": Y},
        {"id": "find_xamfra", "kind": "poi", "label": "West end of Consell de Cent", "x": 36, "z": 72, "y": Y},
        {"id": "find_courtyard", "kind": "poi", "label": "Block garden gate", "x": 104, "z": 46, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_sup_nw", "kind": "camera", "label": "Superilla NW cam", "x": 58, "z": 48, "y": 9.5},
        {"id": "cam_sup_se", "kind": "camera", "label": "Superilla SE cam", "x": 122, "z": 102, "y": 9.5},
        {"id": "cam_granados", "kind": "camera", "label": "Enric Granados cam", "x": 90, "z": 22, "y": 9.0},
        {"id": "cam_arago", "kind": "camera", "label": "Aragó cam", "x": 90, "z": 122, "y": 9.0},
        # Live Aragó traffic hazards
        {"id": "hazard_scooter_0", "kind": "hazard", "label": "Aragó scooter W", "x": 20, "z": 130.5, "y": 0.0},
        {"id": "hazard_scooter_1", "kind": "hazard", "label": "Aragó scooter E", "x": 160, "z": 130.5, "y": 0.0},
        {"id": "hazard_bike_0", "kind": "hazard", "label": "Aragó bike W", "x": 20, "z": 128.8, "y": 0.0},
        {"id": "hazard_bike_1", "kind": "hazard", "label": "Aragó bike E", "x": 160, "z": 128.8, "y": 0.0},
        # Superilla pedestrians & NPC dog walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Superilla walkers W", "x": 52, "z": 80, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Superilla walkers E", "x": 128, "z": 80, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Granados dog walker N", "x": 86, "z": 28, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Granados dog walker S", "x": 86, "z": 52, "y": Y},
        # Human Look-Up musicians
        {"id": "musician_superilla", "kind": "musician", "label": "Superilla busker", "x": 70.0, "z": 74.0, "y": Y},
        {"id": "musician_xamfra", "kind": "musician", "label": "Xamfrà violinist", "x": 106.0, "z": 66.0, "y": Y},
        # Floating L-E-A-S-H letters along the Superilla loop
        {"id": "letter_l", "kind": "letter", "label": "L", "x": 64.0, "z": 80.0, "y": Y},
        {"id": "letter_e", "kind": "letter", "label": "E", "x": 40.0, "z": 76.0, "y": Y},
        {"id": "letter_a", "kind": "letter", "label": "A", "x": 64.0, "z": 62.0, "y": Y},
        {"id": "letter_s", "kind": "letter", "label": "S", "x": 112.0, "z": 62.0, "y": Y},
        {"id": "letter_h", "kind": "letter", "label": "H", "x": 112.0, "z": 96.0, "y": Y},
        # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
        {"id": "pest_consell_w_pickpocket", "kind": "pickpocket", "label": "Pickpocket on Consell de Cent west", "x": 38.0, "z": 80.0, "y": Y},
        {"id": "pest_consell_e_pickpocket", "kind": "pickpocket", "label": "Pickpocket on Consell de Cent east", "x": 136.0, "z": 74.0, "y": Y},
        {"id": "pest_superilla_w_dog", "kind": "pest_dog", "label": "Unfriendly dog in the Superilla west", "x": 68.0, "z": 82.0, "y": Y},
        {"id": "pest_xamfra_ne_dog", "kind": "pest_dog", "label": "Unfriendly dog by Xamfrà NE", "x": 110.0, "z": 66.0, "y": Y},
    ]

    anchors += cars()
    props += parked()
    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 254, "z0": 0, "z1": 150},
            "seaLevel": -2,
            "style": "eixample",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "eixample",
                "label": "Dreta de l'Eixample (Superilla)",
                "bounds": {"x0": 0, "x1": 254, "z0": 0, "z1": 150},
                "surfaces": surfaces,
                "roads": roads,
                "parcels": parcels,
                "barriers": beds(),
                "crossings": [],
                "props": props,
                "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
