"""Generates data/layouts/barceloneta.json (M5 Season 1: second playable barri).

Barceloneta in TownMapV2 format (180 x 140 m, open south Mediterranean front):
  - Tight fisherfolk apartment blocks north of Passeig Marítim (Carrer de Sant
    Carles and Carrer de l'Almirall Cervera opening onto Plaça de la Barceloneta)
  - Panot-paved Passeig Marítim seafront promenade with palms, lamps, benches
  - Golden Platja de la Barceloneta beach sand with xiringuito terrace & beach
    volleyball net (overhead bar snag)
  - Turquoise Mediterranean sea band along the open south diorama plinth
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "barceloneta.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (90, 48),
    (20, 48),
    (150, 48),
    (105, 53),
    (90, 60),
    (49, 100),
    (49, 104),
    (40, 110),
    (107, 111),
    (110, 109),
    (140, 110),
    (100, 105),
    (90, 100),
]

Y = 0.15  # promenade & plaza paving elevation (m)
SAND_Y = 0.08  # beach sand slightly below promenade kerb
SEA_Y = 0.03  # Mediterranean sea above tabletop plinth (y=0)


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


def build() -> dict:
    surfaces = [
        # Laid into the square and the promenade: a painted playground, a
        # petanca pitch, and the waves the promenade is known by
        {"id": "barc_jocs", "kind": "paving", "x0": 96, "x1": 112, "z0": 55, "z1": 63.4, "elevation": Y},
        {"id": "barc_petanca", "kind": "paving", "x0": 68, "x1": 81, "z0": 44, "z1": 54, "elevation": Y},
        {"id": "barc_onades", "kind": "paving", "x0": 10, "x1": 170, "z0": 77.5, "z1": 82.5, "elevation": Y},
        # Fisherfolk plaza & alleys
        {"id": "placa_barceloneta", "kind": "paving", "x0": 65, "x1": 115, "z0": 28, "z1": 66, "elevation": Y},
        {"id": "carrer_sant_carles", "kind": "paving", "x0": 85, "x1": 95, "z0": 10, "z1": 74, "elevation": Y},
        {"id": "carrer_cervera", "kind": "paving", "x0": 15, "x1": 165, "z0": 44, "z1": 54, "elevation": Y},
        # Wide seafront promenade (Passeig Marítim)
        {"id": "passeig_maritim", "kind": "paving", "x0": 10, "x1": 170, "z0": 66, "z1": 92, "elevation": Y},
        # Golden Barceloneta beach sand
        {"id": "beach_sand_main", "kind": "paving", "x0": 10, "x1": 170, "z0": 92, "z1": 124, "elevation": SAND_Y},
        # Turquoise Mediterranean seafront
        {"id": "sea_water_med", "kind": "paving", "x0": 10, "x1": 170, "z0": 124, "z1": 138, "elevation": SEA_Y},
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

    # Beach volleyball net (overhead bar snag) + seafront guardrail along sea edge
    barriers = [
        {"id": "volley_net_1", "kind": "garland", "points": [[122, 106], [136, 106]], "baseY": round(SAND_Y + 2.2, 2), "height": 0.1},
        {"id": "sea_edge_rail", "kind": "guardrail", "points": [[10, 123.6], [170, 123.6]], "y": SAND_Y, "height": 0.45},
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
        {"id": "beach_dig_1", "kind": "flower_bed", "x": 90, "z": 108, "y": SAND_Y},
        {"id": "beach_dig_2", "kind": "flower_bed", "x": 112, "z": 112, "y": SAND_Y},
        {"id": "volley_pole_w", "kind": "lamppost", "x": 122, "z": 106, "y": SAND_Y, "height": 2.5},
        {"id": "volley_pole_e", "kind": "lamppost", "x": 136, "z": 106, "y": SAND_Y, "height": 2.5},
        # The man with the kite (docs/specs/kite.md); he faces where it comes down
        {"id": "barc_kite_man", "kind": "kite_man", "x": 112, "z": 102, "y": SAND_Y, "yaw": 45},
        # Loose beach/cafe props
        {"id": "xiri_cup_1", "kind": "cup", "x": 56.1, "z": 101.0, "y": SAND_Y + 0.75},
        {"id": "xiri_bot_1", "kind": "bottle", "x": 62.1, "z": 101.0, "y": SAND_Y + 0.75},
        {"id": "beach_cone_1", "kind": "traffic_cone", "x": 118, "z": 98, "y": SAND_Y},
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
    ]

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
            "worldBounds": {"x0": 0, "x1": 180, "z0": 0, "z1": 140},
            "seaLevel": SEA_Y,
            "style": "barceloneta",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "barceloneta",
                "label": "Barceloneta (Passeig Marítim & Beach)",
                "bounds": {"x0": 0, "x1": 180, "z0": 0, "z1": 140},
                "surfaces": surfaces,
                "roads": [],
                "parcels": parcels,
                "barriers": barriers + beds(),
                "crossings": [],
                "props": props + terraces(),
                "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
