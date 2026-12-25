"""Generates data/layouts/tibidabo.json, the eighth barri (docs/specs/tibidabo.md).

The top of Tibidabo in TownMapV2 format (170 x 140 m, open to the south),
after PoLR 1's walk 21. North to south:
  - the funfair's halls and the funicular's top station
  - the summit terrace: the carousel under its garlands, the sweet stalls,
    the juggler on his unicycle
  - the road, where cyclists turn round at the top
  - the pine garden, and the mirador's balustrade over the city
The funicular climbs the east side behind its fence.
"""

import math
from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "tibidabo.json"

# The third walk's corners (backlog 61): the road and the pines.
FAR_WALK = [
    (62, 104),
    (26, 108),
    (14, 96),
    (24, 74),
    (32, 70),
    (86, 70),
    (108, 70),
    (119, 67),
    (134, 56),
    (136, 85),
    (134, 94),
    (92, 104),
    (89, 113),
    (82, 124),
]

Y = 0.15  # paving above the road (m), the road's own curb
ROAD_Z = 86
WEST, EAST, NORTH, SOUTH = 6, 156, 10, 136  # the paved top of the mountain
TRACK_X = 150
RIM = 1.2  # the balustrade stands this far in from the edge

CAROUSEL = (62, 56)
RIDE = (98, 50, 8, 16)  # the unicycle's loop: middle, half width, half depth
RIDE_POINTS = 14


def ground(gid: str, x0: float, x1: float, z0: float, z1: float) -> dict:
    return {"id": gid, "kind": "paving", "x0": x0, "x1": x1, "z0": z0, "z1": z1, "elevation": Y}


def prop(pid: str, kind: str, x: float, z: float, **more: object) -> dict:
    return {"id": pid, "kind": kind, "x": x, "z": z, "y": Y, **more}


def anchor(aid: str, kind: str, label: str, x: float, z: float, y: float = Y) -> dict:
    return {"id": aid, "kind": kind, "label": label, "x": x, "z": z, "y": y}


def rail(rid: str, kind: str, height: float, *points: tuple[float, float]) -> dict:
    return {"id": rid, "kind": kind, "points": [list(p) for p in points], "baseY": Y, "height": height}


def loop(prefix: str, label: str, points: list[tuple[float, float]], y: float) -> list[dict]:
    """A ride that ends where it began, so whoever rides it waits there in sight."""
    return [anchor(f"{prefix}_{n}", "hazard", label, round(x, 2), round(z, 2), y)
            for n, (x, z) in enumerate(points + points[:1])]


def build() -> dict:
    curb = ROAD_Z - 5.3, ROAD_Z + 5.3
    surfaces = [
        ground("tib_ring", CAROUSEL[0] - 7, CAROUSEL[0] + 7, CAROUSEL[1] - 7, CAROUSEL[1] + 7),
        ground("tib_fair", 16, 82, 28, 78),
        ground("tib_stage", 82, 114, 28, 78),
        ground("tib_east", 114, 138, 28, 78),
        ground("tib_mirador", 6, 144, 120, SOUTH),
        ground("tib_track", 144, EAST, NORTH, SOUTH),
        ground("tib_yard", 138, 144, 28, 120),
        ground("tib_woods_n", WEST, 144, NORTH, curb[0]),
        ground("tib_woods_s", WEST, 144, curb[1], SOUTH),
    ]
    roads = [
        {"id": "carretera_tibidabo", "name": "Carretera del Tibidabo", "points": [[WEST, ROAD_Z], [138, ROAD_Z]],
         "carriagewayWidth": 7, "sidewalkLeft": 1.8, "sidewalkRight": 1.8, "curbHeight": Y},
    ]
    parcels = [
        {"id": "tib_hall", "x0": 18, "x1": 54, "z0": 12, "z1": 26, "floors": 2, "color": "#e3b7a0", "faces": ["+z", "+x"]},
        {"id": "tib_mirrors", "x0": 62, "x1": 90, "z0": 12, "z1": 24, "floors": 2, "color": "#a9c9c4", "faces": ["+z", "+x", "-x"]},
        {"id": "tib_station", "x0": 142, "x1": 156, "z0": 12, "z1": 25, "floors": 2, "color": "#e6d6b4", "faces": ["+z", "-x"]},
    ]
    w, n, s = WEST + RIM, NORTH + RIM, SOUTH - RIM
    barriers = [
        rail("rim_west", "balustrade", 0.95, (w, n), (w, 34), (w, 58), (w, 82), (w, 108), (w, s)),
        rail("rim_south", "balustrade", 0.95, (w, s), (34, s), (62, s), (90, s), (118, s), (144, s)),
        rail("rim_north_w", "balustrade", 0.95, (w, n), (17.5, n)),
        rail("rim_north_m", "balustrade", 0.95, (54.5, n), (61.5, n)),
        rail("rim_north_e", "balustrade", 0.95, (90.5, n), (116, n), (141.5, n)),
        rail("track_fence_w", "rail_fence", 1.1, (146.4, 25.5), (146.4, 52), (146.4, 80), (146.4, 108), (146.4, s)),
        rail("track_fence_e", "rail_fence", 1.1, (153.6, 25.5), (153.6, 80), (153.6, s)),
    ]
    cx, cz = CAROUSEL
    posts = {"nw": (cx - 9, cz - 10), "ne": (cx + 9, cz - 10), "se": (cx + 9, cz + 10), "sw": (cx - 9, cz + 10)}
    ring = {"nw": (86.5, 32), "ne": (109.5, 32), "se": (109.5, 66.4), "sw": (86.5, 66.4)}
    props = [
        # the funfair
        prop("tib_carousel", "carousel", cx, cz),
        *[prop(f"fair_post_{k}", "fair_post", x, z) for k, (x, z) in posts.items()],
        *[prop(f"garland_{a}_{b}", "garland", *posts[a], to=list(posts[b]), height=3.9)
          for a, b in (("nw", "ne"), ("ne", "se"), ("se", "sw"), ("sw", "nw"))],
        *[prop(f"stage_post_{k}", "fair_post", x, z) for k, (x, z) in ring.items()],
        *[prop(f"stage_garland_{a}_{b}", "garland", *ring[a], to=list(ring[b]), height=3.9)
          for a, b in (("nw", "ne"), ("ne", "se"), ("se", "sw"), ("sw", "nw"))],
        prop("garland_across_n", "garland", *posts["ne"], to=list(ring["nw"]), height=3.9),
        prop("garland_across_s", "garland", *posts["se"], to=list(ring["sw"]), height=3.9),
        prop("ticket_kiosk", "kiosk", 50, 75.6),
        prop("fair_gate_l", "fair_post", cx - 4, 77),
        prop("fair_gate_r", "fair_post", cx + 4, 77),
        prop("cotton_candy", "candy_cart", 79, 47),
        prop("churro_kiosk", "kiosk", 119, 57),
        prop("churro_t1", "cafe_table", 113, 61),
        prop("churro_t2", "cafe_table", 118, 64),
        prop("churro_t3", "cafe_table", 113.5, 55),
        prop("churro_t4", "cafe_table", 126, 58.5),
        prop("churro_c4", "cafe_chair", 113.5, 56.3),
        prop("churro_c1", "cafe_chair", 113, 62.3),
        prop("churro_c2", "cafe_chair", 116.7, 64),
        prop("churro_c3", "cafe_chair", 119.3, 64),
        *[prop(f"summit_pine_{k}", "tree", x, z) for k, (x, z) in enumerate([
            (21, 48), (21, 66), (33, 50), (34, 62), (121, 49), (130, 53), (131, 65),
        ])],
        # the summit's lamps, beds and benches
        prop("tib_lamp_w", "lamppost", 28, 44, height=4.8),
        prop("tib_lamp_n", "lamppost", 84, 30, height=4.8),
        prop("tib_lamp_e", "lamppost", 128, 34, height=4.8),
        prop("tib_lamp_s", "lamppost", 90, 74, height=4.8),
        prop("tib_lamp_se", "lamppost", 132, 74, height=4.8),
        prop("tib_bed_w", "flower_bed", 28, 56),
        prop("tib_bed_e", "flower_bed", 124, 46),
        prop("tib_bed_gate", "flower_bed", 74, 75.5),
        prop("tib_bed_sw", "flower_bed", 34, 76),
        prop("tib_bed_s", "flower_bed", 98, 75.8),
        prop("tib_bed_se", "flower_bed", 116, 75.8),
        prop("tib_bed_nw", "flower_bed", 28, 34),
        prop("tib_bed_ne", "flower_bed", 118, 30.5),
        prop("tib_bench_hall", "bench", 36, 30),
        prop("tib_bench_hall2", "bench", 50, 30),
        prop("tib_bench_n", "bench", 78, 29.6),
        prop("tib_bench_stage", "bench", 98, 29.6),
        prop("tib_bench_e", "bench", 112, 32),
        prop("tib_bin_fair", "bin", 84, 58),
        prop("tib_bin_road", "bin", 40, 76),
        prop("tib_hydrant", "hydrant", 130, 79.4),
        # the funicular's signal, at the fence
        prop("track_signal", "rail_signal", 145.2, 58),
        # the crossing in front of the gate
        prop("crossing_b1", "bollard", 55, 92),
        prop("crossing_b2", "bollard", 69, 92),
        # the pine garden and the woods round the summit
        *[prop(f"tib_pine_{k}", "tree", x, z) for k, (x, z) in enumerate([
            (13, 18), (11, 40), (13, 62), (30, 100), (44, 112), (52, 101), (80, 98), (84, 109), (101, 99),
            (112, 110), (126, 100), (100, 17), (112, 22), (126, 16), (134, 23), (58, 17), (16, 112), (72, 110),
            (22, 95.5), (39, 111), (39, 96), (47, 118), (60, 112), (72, 97), (81, 116), (94, 109), (106, 107),
            (113, 94), (121, 113), (133, 108), (30, 117), (12, 97), (97, 117), (64, 105),
        ])],
        prop("garden_bed_w", "flower_bed", 34, 112),
        prop("garden_bed_m", "flower_bed", 70, 103),
        prop("garden_bed_e", "flower_bed", 108, 114),
        prop("garden_bench_w", "bench", 26, 100),
        prop("garden_bench_e", "bench", 114, 102.5),
        # the mirador
        prop("viewfinder_w", "viewfinder", 34, 133.4),
        prop("viewfinder_m", "viewfinder", 78, 133.4),
        prop("viewfinder_e", "viewfinder", 120, 133.4),
        prop("mirador_bench_w", "bench", 52, 121.5),
        prop("mirador_bench_e", "bench", 104, 121.5),
        prop("mirador_lamp_w", "lamppost", 24, 121.5, height=4.8),
        prop("mirador_lamp_m", "lamppost", 78, 121.5, height=4.8),
        prop("mirador_lamp_e", "lamppost", 123, 121.5, height=4.8),
        prop("mirador_bed_w", "flower_bed", 38, 121.6),
        prop("mirador_bed_m", "flower_bed", 65, 121.6),
        prop("mirador_bed_e", "flower_bed", 118, 121.6),
        prop("mirador_bin", "bin", 90, 121.5),
        # what people have left about
        {**prop("fair_cup_1", "cup", 113.1, 61.0), "y": Y + 0.75},
        {**prop("fair_cup_2", "cup", 118.1, 64.1), "y": Y + 0.75},
        prop("fair_box_1", "cardboard_box", 121.4, 55.6),
        prop("fair_box_2", "cardboard_box", 80.8, 45.4),
        prop("road_cone_1", "traffic_cone", 138.4, 82.2),
        prop("road_cone_2", "traffic_cone", 137.2, 88.6),
        prop("mirador_bottle", "bottle", 53.6, 122.4),
    ]
    mx, mz, rx, rz = RIDE
    ride = [(mx + rx * math.sin(math.tau * k / RIDE_POINTS), mz + rz * math.cos(math.tau * k / RIDE_POINTS))
            for k in range(RIDE_POINTS)]
    # clear of the crossing and of where the third walk crosses: a walk is never sent into the lane
    laps = [(74, 84.3), (123, 84.3), (125.5, 86), (123, 87.7), (74, 87.7), (71.5, 86)]
    anchors = [
        anchor("spawn_dog", "start", "Start dog", 58, 127),
        anchor("spawn_human", "start", "Start human", 60, 127),
        # round the summit: the mirador, the gate, the carousel, the track
        *[anchor(f"route_{n}", "route", label, x, z) for n, (label, x, z) in enumerate([
            ("Mirador west", 17, 127), ("Pine garden", 22, 104), ("The crossing", 62, 96), ("The gate", 62, 73),
            ("Carousel west", 41, 66), ("The hall", 45, 40), ("The mirrors", 70, 34), ("Under the church", 106, 38),
            ("Top station", 136, 42), ("By the track", 142, 68), ("Down the yard", 141, 108),
            ("Mirador east", 126, 127), ("Mirador", 98, 127),
        ])],
        # traffic (docs/specs/hazards.md)
        *loop("hazard_unicycle", "The juggler", ride, Y),
        *loop("hazard_bike_a", "Cyclist", laps, 0.0),
        *loop("hazard_bike_b", "Cyclist", laps, 0.0),  # a pair: one pass to wait for, not two
        # the funicular (docs/specs/tibidabo.md)
        anchor("funicular_0", "funicular", "The edge", TRACK_X, SOUTH),
        anchor("funicular_1", "funicular", "Top station", TRACK_X, 31),
        anchor("watch_funicular", "poi", "Where to watch the funicular", 144.4, 70),
        # pigeons
        anchor("flock_fair", "flock", "Fairground pigeons", 78, 62),
        anchor("flock_hall", "flock", "Hall pigeons", 40, 34),
        anchor("flock_station", "flock", "Station pigeons", 128, 49),
        # names
        anchor("place_fair", "place", "El Tibigós", cx, cz + 8),
        anchor("place_mirador", "place", "Mirador del Tibidabo", 104, 131),
        anchor("place_road", "place", "Carretera del Tibidabo", 90, 92.4),
        anchor("place_station", "place", "Funicular del Tibidabo", 143, 30),
        # hidden finds (docs/specs/llista.md)
        anchor("find_church_steps", "poi", "Below the church", 106, 32.5),
        anchor("find_bikes_turn", "poi", "Where the cyclists turn", 134.5, 92.7),
        anchor("find_west_corner", "poi", "The mirador's corner", 11.5, 131.5),
        # surveillance cameras
        anchor("cam_tib_s", "camera", "Mirador cam", 78, 130, 9.0),
        anchor("cam_tib_w", "camera", "Road cam", 10, 84, 9.0),
        anchor("cam_tib_e", "camera", "Station cam", 140, 60, 9.0),
        anchor("cam_tib_n", "camera", "Fair cam", 60, 30, 9.5),
        # who is about
        anchor("crowd_ped_a_0", "crowd", "Fairgoers W", 32, 71),
        anchor("crowd_ped_a_1", "crowd", "Fairgoers E", 130, 71),
        anchor("crowd_ped_b_0", "crowd", "Mirador W", 20, 130.4),
        anchor("crowd_ped_b_1", "crowd", "Mirador E", 136, 130.4),
        anchor("crowd_walker_a_0", "crowd", "Garden dog walker W", 24, 106),
        anchor("crowd_walker_a_1", "crowd", "Garden dog walker E", 122, 105),
    ]
    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    bounds = {"x0": 0, "x1": 170, "z0": 0, "z1": 140}
    return {
        "manifest": {
            "version": 2, "units": "meters", "worldBounds": bounds, "seaLevel": -2, "style": "tibidabo",
            "groundY": 0, "tracks": [], "districtRefs": [],
        },
        "districts": [
            {
                "id": "tibidabo", "label": "El Tibidabo", "bounds": bounds, "surfaces": surfaces, "roads": roads,
                "parcels": parcels, "barriers": barriers, "crossings": [], "props": props, "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
