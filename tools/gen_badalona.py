"""Generates data/layouts/badalona.json, the ninth barri (docs/specs/badalona.md).

Badalona from its town square to the end of its pier, in TownMapV2 format
(190 x 206 m, open to the south), after PoLR 1's walks 4 and 27. North to
south:
  - the Plaça de la Vila, and Carrer del Mar down from it, hung with pennants
    and a traca from balcony to balcony
  - the Rambla under its palms
  - the coast line on its bank, over two underpasses
  - the promenade, the beach with the Dimoni on it, and the Pont del Petroli
    out over the sea
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from bends import carry, shape
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "badalona.json"

Y = 0.15  # paving (m)
SAND_Y = 0.08
SEA_Y = -1.3
WEST, EAST = 8, 182
MAR = (88, 100)  # Carrer del Mar, west and east walls
LANE_W, LANE_E = (38, 46), (140, 148)
SQUARE = (62, 126, 22, 44)
CROSS = (44, 53)  # the street across, under the square
RAMBLA = (80, 102)
BANK = (102, 110)
PROM = (110, 123)
SHORE = 143  # the rope at the end of the dry sand
PIER = (150, 156)
HEAD = (145, 161, 186, 198)  # the pier's end
DECK_Y = 3.6  # the bridges over the underpasses
RAIL_Y = 4.3
UNDER_W, UNDER_E = (36, 48), (87, 101)

FAR_WALK = [
    (104, 48.5),
    (144, 48.5),
    (144, 91),
    (94, 91),
    (94, 117),
    (92, 129.4),
    (70, 129.4),
    (42, 129),
    (42, 116),
    (42, 91),
    (42, 48.5),
    (94, 48.5),
    (94, 38),
]


def ground(gid: str, x0: float, x1: float, z0: float, z1: float, y: float = Y, **more: object) -> dict:
    return {"id": gid, "kind": "paving", "x0": x0, "x1": x1, "z0": z0, "z1": z1, "elevation": y, **more}


def prop(pid: str, kind: str, x: float, z: float, y: float = Y, **more: object) -> dict:
    return {"id": pid, "kind": kind, "x": x, "z": z, "y": y, **more}


def anchor(aid: str, kind: str, label: str, x: float, z: float, y: float = Y) -> dict:
    return {"id": aid, "kind": kind, "label": label, "x": x, "z": z, "y": y}


def rail(rid: str, kind: str, height: float, *points: tuple[float, float], y: float = Y) -> dict:
    return {"id": rid, "kind": kind, "points": [list(p) for p in points], "baseY": y, "height": height}


def block(pid: str, x0: float, x1: float, z0: float, z1: float, floors: int, color: str, *faces: str) -> dict:
    return {"id": pid, "x0": x0, "x1": x1, "z0": z0, "z1": z1, "floors": floors, "color": color, "faces": list(faces)}


def loop(prefix: str, label: str, points: list[tuple[float, float]], y: float) -> list[dict]:
    return [anchor(f"{prefix}_{n}", "hazard", label, x, z, y) for n, (x, z) in enumerate(points + points[:1])]


def build() -> dict:
    mid = sum(MAR) / 2
    bank_z = sum(BANK) / 2
    surfaces = [
        ground("bad_placa", *SQUARE),
        ground("bad_mar", *MAR, CROSS[1], RAMBLA[0]),
        ground("bad_cross", WEST, EAST, *CROSS, bend=("s", 1.4)),
        ground("bad_lane_w", *LANE_W, CROSS[1], RAMBLA[0]),
        ground("bad_lane_e", *LANE_E, CROSS[1], RAMBLA[0]),
        ground("bad_rambla", WEST, EAST, *RAMBLA),
        ground("bad_under", WEST, EAST, *BANK),
        ground("bad_passeig", WEST, EAST, *PROM),
        ground("beach_sand_w", WEST, PIER[0], PROM[1], SHORE, SAND_Y),
        ground("beach_sand_e", PIER[1], EAST, PROM[1], SHORE, SAND_Y),
        ground("bad_pont", *PIER, PROM[1], HEAD[2]),
        ground("bad_pont_head", *HEAD),
        ground("sea_water_med", 0, 190, SHORE, 206, SEA_Y),
    ]
    parcels = [
        # round the square: the town hall on its north side
        block("bad_town_hall", 76, 112, 10, 22, 3, "#e2d3b4", "+z", "+x", "-x"),
        block("bad_nw", 10, 62, 10, 44, 3, "#d8bd98", "+x", "+z"),
        block("bad_ne", 126, 180, 10, 44, 3, "#d3ab8a", "-x", "+z"),
        block("bad_n1", 62, 76, 10, 22, 3, "#e0c6a2", "+z"),
        block("bad_n2", 112, 126, 10, 22, 3, "#dcb892", "+z"),
        # down to the Rambla
        block("bad_w1", 10, LANE_W[0], CROSS[1], RAMBLA[0], 2, "#dcc3a0", "+z", "-z", "+x"),
        block("bad_w2", LANE_W[1], MAR[0], CROSS[1], RAMBLA[0], 3, "#e3cba6", "+z", "-z", "+x", "-x"),
        block("bad_e1", MAR[1], LANE_E[0], CROSS[1], RAMBLA[0], 3, "#d9b18c", "+z", "-z", "+x", "-x"),
        block("bad_e2", LANE_E[1], 180, CROSS[1], RAMBLA[0], 2, "#e0c29c", "+z", "-z", "-x"),
        # the train comes out of one and goes into the other
        block("bad_station", WEST, 26, 100.5, 111.5, 3, "#d6c4a6", "+z", "-z", "+x"),
        block("bad_works", 162, EAST, 99.5, 112.5, 3, "#b9785a", "+z", "-z", "-x"),
    ]
    barriers = [
        rail("bank_w", "rail_bank", RAIL_Y - Y, (26, bank_z), (UNDER_W[0], bank_z)),
        rail("bank_m", "rail_bank", RAIL_Y - Y, (UNDER_W[1], bank_z), (UNDER_E[0], bank_z)),
        rail("bank_e", "rail_bank", RAIL_Y - Y, (UNDER_E[1], bank_z), (162, bank_z)),
        rail("deck_w", "rail_deck", RAIL_Y - DECK_Y, (UNDER_W[0], bank_z), (UNDER_W[1], bank_z), y=DECK_Y),
        rail("deck_e", "rail_deck", RAIL_Y - DECK_Y, (UNDER_E[0], bank_z), (UNDER_E[1], bank_z), y=DECK_Y),
        rail("shore_rope_w", "rope_rail", 0.6, (WEST, SHORE - 0.4), (56, SHORE - 0.4), (104, SHORE - 0.4),
             (PIER[0], SHORE - 0.4), y=SAND_Y),
        rail("shore_rope_e", "rope_rail", 0.6, (PIER[1], SHORE - 0.4), (EAST, SHORE - 0.4), y=SAND_Y),
        rail("pont_rail_w", "pier_rail", 1.05, (142, 123.1), (PIER[0], 123.1), (PIER[0], 150), (PIER[0], 168), (PIER[0], HEAD[2]),
             (HEAD[0], HEAD[2]), (HEAD[0], HEAD[3]), (HEAD[1], HEAD[3])),
        rail("pont_rail_e", "pier_rail", 1.05, (164, 123.1), (PIER[1], 123.1), (PIER[1], 150), (PIER[1], 168), (PIER[1], HEAD[2]),
             (HEAD[1], HEAD[2]), (HEAD[1], HEAD[3])),
        rail("volley_net", "garland", 0.1, (66, 133), (78, 133), y=round(SAND_Y + 2.2, 2)),
        # the town's own edges
        rail("edge_w", "guardrail", 0.9, (WEST, 44), (WEST, 100.5)),
        rail("edge_w2", "guardrail", 0.9, (WEST, 111.5), (WEST, SHORE)),
        rail("edge_e", "guardrail", 0.9, (EAST, 44), (EAST, 99.5)),
        rail("edge_e2", "guardrail", 0.9, (EAST, 112.5), (EAST, SHORE)),
    ]
    pennants = [57, 61, 69, 73, 77]
    props = [
        # the square
        prop("bad_fountain", "fountain", 88.5, 34.5),
        prop("bad_plaza_lamp_w", "lamppost", 68, 27),
        prop("bad_plaza_lamp_e", "lamppost", 120, 27),
        prop("bad_plaza_lamp_m", "lamppost", 100, 40.5),
        prop("bad_plaza_bench1", "bench", 84, 24.4),
        prop("bad_plaza_bench2", "bench", 104, 24.4),
        prop("bad_plaza_bed1", "flower_bed", 66, 40),
        prop("bad_plaza_bed2", "flower_bed", 122, 40),
        prop("bad_plaza_tree1", "tree", 70, 41),
        prop("bad_plaza_tree2", "tree", 84, 41),
        prop("bad_plaza_tree3", "tree", 118, 40.6),
        prop("bad_t1", "cafe_table", 114, 30),
        prop("bad_t2", "cafe_table", 119, 32.5),
        prop("bad_t3", "cafe_table", 114, 35),
        prop("bad_c1", "cafe_chair", 114, 31.4),
        prop("bad_c2", "cafe_chair", 119, 33.9),
        prop("bad_c3", "cafe_chair", 115.4, 35),
        prop("bad_bin_plaza", "bin", 88, 41.8),
        # Carrer del Mar: pennants for the fiesta, wall to wall
        *[prop(f"dimoni_flags_{n}", "garland", MAR[0], z, to=[MAR[1], z], height=6.6) for n, z in enumerate(pennants)],
        prop("bad_mar_lamp1", "lamppost", 89.2, 57.5),
        prop("bad_mar_lamp2", "lamppost", 98.8, 74),
        prop("bad_mar_bin", "bin", 98.9, 60),
        prop("bad_mar_b1", "bollard", 90, 54),
        prop("bad_mar_b2", "bollard", 98, 54),
        prop("bad_mar_b3", "bollard", 90, 79),
        prop("bad_mar_b4", "bollard", 98, 79),
        prop("bad_cross_lamp1", "lamppost", 66, 52),
        prop("bad_cross_lamp2", "lamppost", 124, 51.4),
        prop("bad_cross_box", "container", 24, 51.6),
        # the Rambla
        *[prop(f"bad_palm_n{n}", "tree", x, 84) for n, x in enumerate([18, 30, 54, 66, 86, 101, 122, 134, 154, 168])],
        *[prop(f"bad_palm_s{n}", "tree", x, 98) for n, x in enumerate([32, 54, 66, 78, 110, 122, 134, 154, 168])],
        *[prop(f"bad_rambla_lamp{n}", "lamppost", x, z) for n, (x, z) in enumerate([(60, 84), (72, 98), (116, 98), (136, 87), (160, 91)])],
        prop("churro_cart", "kiosk", 88.2, 89),
        prop("bad_furgoneta", "fur-goneta", 110, 84.5),
        prop("bad_rambla_kiosk", "kiosk", 118, 87),
        prop("bad_rambla_bench1", "bench", 60, 87),
        prop("bad_rambla_bench2", "bench", 60, 95),
        prop("bad_rambla_bench3", "bench", 126, 95),
        prop("bad_rambla_bench4", "bench", 26, 95),
        prop("bad_rambla_bed1", "flower_bed", 48, 86),
        prop("bad_rambla_bed2", "flower_bed", 66, 95),
        prop("bad_rambla_bed3", "flower_bed", 101.4, 95.6),
        prop("bad_rambla_bed4", "flower_bed", 160, 87),
        prop("bad_rt1", "cafe_table", 124, 88),
        prop("bad_rt2", "cafe_table", 129, 88.6),
        prop("bad_rc1", "cafe_chair", 124, 89.4),
        prop("bad_rc2", "cafe_chair", 130.4, 88.6),
        prop("bad_hydrant", "hydrant", 104, 82),
        # the promenade
        *[prop(f"bad_prom_lamp{n}", "lamppost", x, 121.6, variant="mast", height=8.0) for n, x in enumerate([24, 60, 104, 138, 172])],
        prop("bad_prom_bench1", "bench", 58, 122),
        prop("bad_prom_bench2", "bench", 74, 122),
        prop("bad_prom_bench3", "bench", 128, 122.2),
        prop("bad_prom_bin", "bin", 80, 121.4),
        prop("bad_dock", "bike_dock", 114, 112),
        *[prop(f"bad_prom_palm{n}", "tree", x, 111.6) for n, x in enumerate([13, 21, 29, 107, 122, 134, 146])],
        *[prop(f"bad_ping{n}", "ping_pong", x, 113.4) for n, x in enumerate([17, 25, 128, 140])],
        prop("bad_prom_bench4", "bench", 34, 122),
        prop("bad_prom_bench5", "bench", 116, 122.2),
        # the beach
        prop("dimoni", "dimoni", 118, 126.2, SAND_Y),
        prop("lifeguard", "lifeguard_tower", 86, 134.4, SAND_Y),
        prop("volley_pole_w", "lamppost", 66, 133, SAND_Y, height=2.5),
        prop("volley_pole_e", "lamppost", 78, 133, SAND_Y, height=2.5),
        prop("bad_xiringuito", "kiosk", 24, 130, SAND_Y),
        prop("bad_xt1", "cafe_table", 30, 128, SAND_Y),
        prop("bad_xt2", "cafe_table", 31, 133, SAND_Y),
        prop("bad_xc1", "cafe_chair", 30, 129.4, SAND_Y),
        prop("bad_xc2", "cafe_chair", 32.4, 133, SAND_Y),
        prop("shower_w", "beach_shower", 50, 125, SAND_Y),
        prop("shower_e", "beach_shower", 134, 123.8, SAND_Y),
        *[prop(f"parasol_{n}", "parasol", x, z, SAND_Y) for n, (x, z) in enumerate([
            (50, 136), (57, 139), (98, 138), (105, 134), (133, 137), (140, 133), (164, 130), (171, 136), (176, 129), (15, 137),
        ])],
        prop("dig_w", "flower_bed", 79, 126.4, SAND_Y),
        prop("dig_e", "flower_bed", 131, 130, SAND_Y),
        # the pier
        *[prop(f"pont_lamp{n}", "lamppost", x, z) for n, (x, z) in enumerate([(150.5, 140), (155.5, 158), (150.5, 176)])],
        prop("bronze_dog", "bronze_dog", 153, 194),
        prop("pont_finder", "viewfinder", 156.6, 192.6),
        prop("pont_bench_w", "bench", 147, 190, yaw=90),
        prop("pont_bench_e", "bench", 159, 190, yaw=90),
        # what people have left about
        prop("bad_cup1", "cup", 114.1, 30, Y + 0.75),
        prop("bad_bottle1", "bottle", 124.1, 88, Y + 0.75),
        prop("bad_box1", "cardboard_box", 86.2, 87.4),
        prop("bad_cone1", "traffic_cone", 113.6, 123.8, SAND_Y),
        prop("bad_cone2", "traffic_cone", 122.4, 123.8, SAND_Y),
    ]
    # west of the underpass: no walk goes along it
    laps = [(60, 111.9), (86, 111.9), (88, 112.8), (86, 113.6), (60, 113.6), (58, 112.8)]
    anchors = [
        anchor("spawn_dog", "start", "Start dog", 94, 29),
        anchor("spawn_human", "start", "Start human", 96, 29),
        *[anchor(f"route_{n}", "route", label, x, z) for n, (label, x, z) in enumerate([
            ("Top of Carrer del Mar", mid, 48.5), ("Carrer del Mar", mid, 66), ("The Rambla", mid, 91),
            ("The underpass", mid, 106), ("The promenade", mid, 119.4), ("The pier's foot", 153, 119.4), ("Out over the water", 153, 160), ("The end of the pier", 153, 189.5),
        ])],
        # traffic (docs/specs/hazards.md)
        *loop("hazard_bike_a", "Cyclist", laps, Y),
        anchor("hazard_scooter_0", "hazard", "Scooter", 12, 47, Y),
        anchor("hazard_scooter_1", "hazard", "Scooter", 34, 47, Y),
        # the firecrackers and the train (docs/specs/badalona.md)
        anchor("traca_west", "traca", "Traca, west balcony", MAR[0] + 0.3, 65, 5.2),
        anchor("traca_east", "traca", "Traca, east balcony", MAR[1] - 0.3, 65, 5.2),
        anchor("train_west", "train", "The station", 17, bank_z, RAIL_Y),
        anchor("train_east", "train", "The works", 172, bank_z, RAIL_Y),
        anchor("under_train", "poi", "Under the train", mid, bank_z),
        # pigeons
        anchor("flock_placa", "flock", "Square pigeons", 106, 33),
        anchor("flock_rambla", "flock", "Rambla pigeons", 100.6, 90),
        anchor("flock_beach", "flock", "Beach pigeons", 102.6, 127, SAND_Y),
        # names
        anchor("place_vila", "place", "Plaça de la Vila", 94, 33),
        anchor("place_mar", "place", "Carrer del Mar", mid, 60),
        anchor("place_rambla", "place", "La Rambla", 82, 91),
        anchor("place_platja", "place", "Platja de Badalona", 110, 126, SAND_Y),
        anchor("place_pont", "place", "Pont del Petroli", 153, 172),
        # hidden finds (docs/specs/llista.md)
        anchor("find_bank", "poi", "Up against the railway", 101.4, 100.6),
        anchor("find_pier", "poi", "Where the rail begins", 140.6, 125, SAND_Y),
        anchor("find_head", "poi", "The pier's near corner", 147.3, 187.4),
        # surveillance cameras
        anchor("cam_bad_vila", "camera", "Square cam", 70, 24, 9.0),
        anchor("cam_bad_mar", "camera", "Carrer del Mar cam", 89, 79, 8.0),
        anchor("cam_bad_prom", "camera", "Promenade cam", 60, 112, 8.0),
        anchor("cam_bad_pont", "camera", "Pier cam", 151, 126, 9.0),
        # who is about
        anchor("crowd_ped_a_0", "crowd", "Rambla W", 16, 93),
        anchor("crowd_ped_a_1", "crowd", "Rambla E", 172, 93),
        anchor("crowd_ped_b_0", "crowd", "Promenade W", 14, 117.5),
        anchor("crowd_ped_b_1", "crowd", "Promenade E", 90, 117.5),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, beach W", 52, 124.6, SAND_Y),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, beach E", 98, 124.6, SAND_Y),
    ]
    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    bounds = {"x0": 0, "x1": 190, "z0": 0, "z1": 206}
    return {
        "manifest": {
            "version": 2, "units": "meters", "worldBounds": bounds, "seaLevel": SEA_Y, "style": "badalona",
            "groundY": 0, "tracks": [], "districtRefs": [],
        },
        "districts": [
            {
                "id": "badalona", "label": "Badalona", "bounds": bounds, "surfaces": surfaces, "roads": [],
                "parcels": parcels, "barriers": barriers, "crossings": [], "props": props, "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(carry(dress(shape(build())))) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
