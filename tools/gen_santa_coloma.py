"""Generates data/layouts/santa_coloma.json, the tenth barri
(docs/specs/santa-coloma.md).

Santa Coloma de Gramenet as a hill climbed by its stairs, in TownMapV2 format
(150 x 214 m), after PoLR 1's walk 47. From the river up, each level on its
own ground:
  - the park along the Besòs
  - a street of houses
  - the Fondo market
  - the Plaça del Rellotge under its glazed clock tower
  - a garden and the lookout, 9.6 m over the river
Three stairs climb it side by side as far as the square, one goes on up.
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import swim
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "santa_coloma.json"

RISE = 0.16  # m a step, under the 0.2 m a body steps up (sim/collide.gd)
TREAD = 0.6
STEPS = (28, 31, 34, 13, 13)
PARK = 0.15  # the ground of each level
STREET = round(PARK + RISE * STEPS[0], 2)
FONDO = round(STREET + RISE * STEPS[1], 2)
SQUARE = round(FONDO + RISE * STEPS[2], 2)
GARDEN = round(SQUARE + RISE * STEPS[3], 2)
LOOKOUT = round(GARDEN + RISE * STEPS[4], 2)
RIVER = -0.95
BED = -1.2  # what the town's edges stand on
PARAPET = 0.9
WEST, EAST = 8, 142
MAIN, LANE_W, LANE_E = (68, 80), (24, 31), (118, 125)
TOP_STAIR = (70, 78)
TOWN = (40, 108)  # the square, the garden and the lookout, west and east
MID = 74
# where each level begins and ends, north then south
LOOKOUT_Z, GARDEN_Z, SQUARE_Z = (10, 36), (36, 50), (50, 78)
FONDO_Z, STREET_Z, PARK_Z = (100, 118), (138, 150), (168, 196)

FAR_WALK = [
    (74, 178), (121.5, 173), (121.5, 144), (121.5, 109), (121.5, 72),
    (74, 72), (27.5, 72), (27.5, 109), (27.5, 144), (27.5, 180),
]


def ground(gid: str, x: tuple, z: tuple, y: float) -> dict:
    return {"id": gid, "kind": "paving", "x0": x[0], "x1": x[1], "z0": round(z[0], 2), "z1": round(z[1], 2),
            "elevation": y}


def stairs(sid: str, x: tuple, bottom: float, top: float, y: float, steps: int) -> list[dict]:
    """Up from `y` at z `bottom` to a landing that ends at z `top`."""
    flight = {"steps": steps, "rise": RISE, "tread": TREAD}
    return [{**ground(sid, x, (top, bottom), y), "stairs": flight}]


def prop(pid: str, kind: str, x: float, z: float, y: float, **more: object) -> dict:
    return {"id": pid, "kind": kind, "x": x, "z": z, "y": y, **more}


def anchor(aid: str, kind: str, label: str, x: float, z: float, y: float) -> dict:
    return {"id": aid, "kind": kind, "label": label, "x": x, "z": z, "y": y}


def wall(wid: str, low: float, high: float, *points: tuple[float, float], kind: str = "retaining_wall") -> dict:
    return {"id": wid, "kind": kind, "points": [list(p) for p in points], "baseY": low,
            "height": round(high - low, 2)}


def block(pid: str, x: tuple, z: tuple, y: float, floors: int, color: str, *faces: str) -> dict:
    return {"id": pid, "x0": x[0], "x1": x[1], "z0": z[0], "z1": z[1], "baseY": y, "floors": floors, "color": color,
            "faces": list(faces)}


bases: list[dict] = []  # filled as the rows are laid


def row(rid: str, z: tuple, split: float, low: float, high: float, floors: list[tuple[int, int]]) -> list[dict]:
    """Houses between two levels, back to back: some look down, some up."""
    colors = ["#c98f6b", "#ddc49c", "#b97a5e", "#d9b48c", "#cfa27a", "#e2cfae", "#c4855f", "#d6b592"]
    out = []
    columns = [((WEST, LANE_W[0]), ["+x"]), ((LANE_W[1], MAIN[0]), ["-x", "+x"]),
               ((MAIN[1], LANE_E[0]), ["-x", "+x"]), ((LANE_E[1], EAST), ["-x"])]
    for n, (x, sides) in enumerate(columns):
        down, up = floors[n]
        out.append(block(f"{rid}_s{n}", x, (split, z[1]), low, down, colors[(n * 2 + len(rid)) % 8], "+z", *sides))
        for m, side in enumerate(sides):  # the stone it stands on, beside the stairs
            edge = x[0] + 0.2 if side == "-x" else x[1] - 0.2
            bases.append(wall(f"{rid}_base{n}{m}", low, high, (edge, z[0] + 0.3), (edge, split)))
        out.append(block(f"{rid}_n{n}", x, (z[0], split), high, up, colors[(n * 2 + 1) % 8], "-z", *sides))
    return out


def loop(prefix: str, label: str, points: list[tuple[float, float]], y: float) -> list[dict]:
    return [anchor(f"{prefix}_{n}", "hazard", label, x, z, y) for n, (x, z) in enumerate(points + points[:1])]


def level_of(x: float, z: float) -> float:
    """The ground at a corner of a walk: never on the steps themselves."""
    if z >= PARK_Z[0]:
        return PARK
    if z >= STREET_Z[0]:
        return STREET
    if z >= FONDO_Z[0]:
        return FONDO
    if z >= SQUARE_Z[0]:
        return SQUARE
    return GARDEN if z >= GARDEN_Z[0] else LOOKOUT


def surfaces() -> list[dict]:
    full = (WEST, EAST)
    # as far as the middle of the walls that hold them
    west, east = (TOWN[0], TOP_STAIR[0] - 0.25), (TOP_STAIR[1] + 0.25, TOWN[1])
    foot = GARDEN_Z[1] - TREAD * (STEPS[3] - 1)  # where the garden's landing begins
    top = GARDEN_Z[0] - TREAD * (STEPS[4] - 1)
    out = [
        # laid into the big ones: a playground painted by the fountain and on the
        # lookout, the lookout's planted corner, a rug of tiles where it opens
        ground("sc_jocs_placa", (84, 100), (50, 58), SQUARE),
        ground("sc_jocs_mirador", (92, 107), (11.6, 22), LOOKOUT),
        ground("sc_mirador_terra", (41, 66), (13, 23), LOOKOUT),
        ground("sc_mirador_catifa", (70, 90), (21, top), LOOKOUT),
        ground("sc_parc_nord", full, (168, 176), PARK),
        ground("sc_parc_cami", full, (176, 185), PARK),
        ground("sc_parc_sud", full, (185, 196), PARK),
        ground("sc_carrer", full, STREET_Z, STREET),
        ground("sc_fondo", full, FONDO_Z, FONDO),
        ground("sc_placa", TOWN, SQUARE_Z, SQUARE),
        ground("sc_wing_w", (WEST, TOWN[0]), (66, 78), SQUARE),
        ground("sc_wing_e", (TOWN[1], EAST), (66, 78), SQUARE),
        ground("sc_jardi_w", west, (36, 49.75), GARDEN),
        ground("sc_jardi_e", east, (36, 49.75), GARDEN),
        ground("sc_mirador_w", west, (top, 35.75), LOOKOUT),
        ground("sc_mirador_e", east, (top, 35.75), LOOKOUT),
        ground("sc_mirador", TOWN, (LOOKOUT_Z[0], top), LOOKOUT),
        ground("sea_water_besos", (WEST, EAST), (196, 208), RIVER),
        ground("sc_far_bank", (WEST, EAST), (208, 212), PARK),
    ]
    for lane, x in [("w", LANE_W), ("m", MAIN), ("e", LANE_E)]:
        out += stairs(f"sc_stair_{lane}a", x, PARK_Z[0], STREET_Z[1], PARK, STEPS[0])
        out += stairs(f"sc_stair_{lane}b", x, STREET_Z[0], FONDO_Z[1], STREET, STEPS[1])
        out += stairs(f"sc_stair_{lane}c", x, FONDO_Z[0], SQUARE_Z[1], FONDO, STEPS[2])
    out += stairs("sc_stair_d", TOP_STAIR, GARDEN_Z[1], GARDEN_Z[0], SQUARE, STEPS[3])
    # the lookout itself is the last step
    out += stairs("sc_stair_e", TOP_STAIR, GARDEN_Z[0], top, GARDEN, STEPS[4] - 1)
    assert foot > GARDEN_Z[0] + 4  # room to stand between the two
    return out


def walls() -> list[dict]:
    a, b = TOP_STAIR
    foot = GARDEN_Z[1] - TREAD * (STEPS[3] - 1)
    top = GARDEN_Z[0] - TREAD * (STEPS[4] - 1)
    out = []
    for side, near, far in [("w", a, TOWN[0]), ("e", b, TOWN[1])]:
        off = -0.25 if side == "w" else 0.25
        out += [
            wall(f"garden_wall_{side}", SQUARE, GARDEN + PARAPET, (far, 49.75), (near, 49.75)),
            wall(f"garden_side_{side}", SQUARE, GARDEN + PARAPET, (near + off, 49.5), (near + off, foot + 0.2)),
            wall(f"lookout_wall_{side}", GARDEN, LOOKOUT + PARAPET, (far, 35.75), (near, 35.75)),
            wall(f"lookout_side_{side}", GARDEN, LOOKOUT + PARAPET, (near + off, 35.5), (near + off, top + 0.2)),
        ]
    # beds and hedges, clear of every walk's line
    p, q, k = PARK, SQUARE, LOOKOUT
    for n, (kind, y, x0, z0, x1, z1) in enumerate([
        ("hedge", p, 36, 169.2, 46, 169.2), ("border", p, 50, 169.2, 62, 169.2), ("border", p, 84, 169.2, 98, 169.2),
        ("hedge", p, 102, 169.2, 114, 169.2), ("border", p, 20, 193.6, 36, 193.6), ("hedge", p, 46, 193.6, 60, 193.6),
        ("border", p, 70, 193.6, 80, 193.6), ("hedge", p, 90, 193.6, 106, 193.6), ("border", p, 116, 193.6, 130, 193.6),
        ("border", q, 44, 60, 44, 66), ("border", q, 104.6, 60, 104.6, 68),
        ("hedge", k, 42, 22.2, 56, 22.2), ("border", k, 42, 20.6, 56, 20.6), ("border", k, 60, 14.6, 60, 20),
        ("border", k, 74, 14.4, 86, 14.4),
    ], 1):
        high = 0.8 if kind == "hedge" else 0.45
        out.append(wall(f"sc_green_{n}", y, y + high, (x0, z0), (x1, z1), kind=kind))
    # the town's own edges: a wall down to the river's level under each
    for side, x in [("w", WEST - 0.25), ("e", EAST + 0.25)]:
        out += [
            wall(f"edge_{side}_street", BED, STREET + PARAPET, (x, STREET_Z[0]), (x, STREET_Z[1])),
            wall(f"edge_{side}_fondo", BED, FONDO + PARAPET, (x, FONDO_Z[0]), (x, FONDO_Z[1])),
            wall(f"edge_{side}_wing", BED, SQUARE + PARAPET, (x, 66), (x, 78)),
            wall(f"edge_{side}_a", BED, STREET, (x, STREET_Z[1]), (x, PARK_Z[0])),
            wall(f"edge_{side}_b", BED, FONDO, (x, FONDO_Z[1]), (x, STREET_Z[0])),
            wall(f"edge_{side}_c", BED, SQUARE, (x, SQUARE_Z[1]), (x, FONDO_Z[0])),
            wall(f"edge_{side}_top", BED, SQUARE, (x, 2), (x, 66)),
            wall(f"edge_{side}_park", BED, PARK + 0.55, (x, PARK_Z[0]), (x, 212)),
        ]
    out.append(wall("river_far", BED, PARK - 0.02, (WEST, 207.8), (75, 207.8), (EAST, 207.8)))
    out.append(wall("edge_south", BED, PARK + 0.55, (WEST, 212.25), (EAST, 212.25)))
    out.append(wall("edge_north", BED, LOOKOUT, (WEST, 1.75), (EAST, 1.75)))
    return out


def parcels() -> list[dict]:
    wing = (2, 66)
    return [
        *row("sc_riu", (150, 168), 159, PARK, STREET, [(6, 5), (5, 5), (6, 6), (5, 5)]),
        *row("sc_mig", (118, 138), 128, STREET, FONDO, [(6, 6), (6, 5), (5, 6), (6, 5)]),
        *row("sc_alt", (78, 100), 89, FONDO, SQUARE, [(6, 5), (6, 4), (6, 4), (6, 5)]),
        block("sc_placa_w", (WEST, TOWN[0]), wing, SQUARE, 6, "#d0a47c", "+x", "+z"),
        block("sc_placa_e", (TOWN[1], EAST), wing, SQUARE, 6, "#c18c68", "-x", "+z"),
        block("sc_dalt_w", (TOWN[0], 70), (2, 10), LOOKOUT, 4, "#e0cba8", "+z"),
        block("sc_dalt_e", (70, TOWN[1]), (2, 10), LOOKOUT, 5, "#cf9f79", "+z"),
    ]


def props() -> list[dict]:
    p, s, f, q, g, k = PARK, STREET, FONDO, SQUARE, GARDEN, LOOKOUT
    stalls = [("spices", 69.4, 106), ("fruit", 79, 112.6), ("bakery", 61, 104.4), ("tea", 88, 105), ("fruit", 53, 112),
              ("spices", 97, 112.6), ("bakery", 106, 104.4), ("tea", 44, 104.4)]
    poles = [(67.2, 139.2, s), (81, 116.8, f), (32.4, 116.8, f), (117, 139.2, s), (82, 76.8, q)]
    trees = [(16, 172), (34, 171.6), (48, 172), (92, 171.6), (108, 172), (134, 172), (14, 187), (40, 188), (66, 187.4),
             (84, 188), (112, 187.4), (136, 188)]
    lamps = [("riu1", 30, 186, p), ("riu2", 60, 177, p), ("riu3", 104, 186, p), ("riu4", 130, 177, p),
             ("carrer1", 48, 139.4, s), ("carrer2", 84, 139.4, s), ("carrer3", 112, 148.8, s), ("carrer4", 20, 148.8, s),
             ("fondo1", 35, 109, f), ("fondo2", 68.2, 116.6, f), ("fondo3", 112, 109, f), ("fondo4", 134, 101.4, f),
             ("placa1", 45, 74, q), ("placa2", 86, 56, q), ("placa3", 103, 74, q), ("placa4", 18, 76.8, q),
             ("placa5", 132, 76.8, q), ("jardi1", 68, 40, g), ("mirador1", 60, 26, k), ("mirador2", 90, 26, k)]
    return [
        *[prop(f"stall_{n}", "spice_stall", x, z, f, variant=v) for n, (v, x, z) in enumerate(stalls)],
        *[prop(f"barber_{n}", "barber_pole", x, z, y) for n, (x, z, y) in enumerate(poles)],
        *[prop(f"sc_tree_{n}", "tree", x, z, p) for n, (x, z) in enumerate(trees)],
        *[prop(f"sc_lamp_{n}", "lamppost", x, z, y) for n, x, z, y in lamps],
        # the domino tables, each within a slam of somebody's way
        prop("domino_scala", "domino_table", 71.9, 147, s),
        prop("domino_placa", "domino_table", 71.9, 64, q),
        prop("domino_wing", "domino_table", 98, 74.1, q),
        prop("domino_ponent", "domino_table", 49.4, 74.1, q),
        prop("domino_carrer", "domino_table", 25.4, 142, s),
        # the park
        prop("sc_parc_bed1", "flower_bed", 54, 173, p),
        prop("sc_parc_bed2", "flower_bed", 86, 173.4, p),
        prop("sc_parc_bench1", "bench", 44, 186.6, p),
        prop("sc_parc_bench2", "bench", 90, 186.6, p),
        prop("sc_parc_bin", "bin", 63, 174.6, p),
        prop("sc_parc_kiosk", "kiosk", 100, 174, p),
        # the street
        prop("sc_box", "container", 98, 139.4, s),
        prop("sc_carrer_bin", "bin", 82, 148.8, s),
        prop("sc_carrer_bench", "bench", 56, 148.8, s),
        prop("sc_hydrant", "hydrant", 66.8, 148.8, s),
        *[prop(f"sc_bollard_{n}", "bollard", x, 149, s) for n, x in enumerate([70.4, 77.6])],
        # the market
        prop("sc_fondo_bin", "bin", 84, 101.4, f),
        prop("sc_ft1", "cafe_table", 58, 114.6, f),
        prop("sc_fc1", "cafe_chair", 59.4, 114.6, f),
        prop("sc_ft2", "cafe_table", 92, 101.8, f),
        prop("sc_fc2", "cafe_chair", 93.4, 101.8, f),
        # the square
        prop("clock_tower", "clock_tower", 60, 62, q),
        prop("sc_fountain", "fountain", 92, 64, q),
        *[prop(f"sc_plane_{n}", "tree", x, z, q) for n, (x, z) in enumerate([(48, 56), (48, 68), (66, 54), (82, 70), (102, 56)])],
        prop("sc_placa_bench1", "bench", 56, 52, q),
        prop("sc_placa_bench2", "bench", 88, 52, q),
        prop("sc_placa_bin", "bin", 68, 76.6, q),
        prop("sc_pt1", "cafe_table", 52, 74, q),
        prop("sc_pc1", "cafe_chair", 53.4, 74, q),
        prop("sc_pt2", "cafe_table", 57, 75, q),
        prop("sc_pc2", "cafe_chair", 57, 73.6, q),
        # the garden and the lookout
        prop("sc_jardi_bed1", "flower_bed", 64, 38.6, g),
        prop("sc_jardi_bed2", "flower_bed", 84, 38.6, g),
        prop("sc_jardi_bed3", "flower_bed", 54, 44, g),
        prop("sc_jardi_bed4", "flower_bed", 94, 44, g),
        *[prop(f"sc_olive_{n}", "tree", x, z, y) for n, (x, z, y) in enumerate(
            [(48, 41, g), (60, 45, g), (88, 45, g), (100, 41, g), (50, 16, k), (98, 16, k), (52, 31, k), (96, 31, k)])],
        prop("mirador_finder", "viewfinder", 91, 34.4, k),
        prop("sc_mirador_bench1", "bench", 64, 33.4, k),
        prop("sc_mirador_bench2", "bench", 82.6, 33.4, k),
        prop("sc_mirador_bin", "bin", 66, 12, k),
        *[prop(f"sc_mt{n}", "cafe_table", x, 17.4, k) for n, x in enumerate((76, 80, 84))],
        *[prop(f"sc_mc{n}", "cafe_chair", x, 17.4, k) for n, x in enumerate((77.2, 81.2, 85.2))],
        *[prop(f"sc_mp{n}", "parasol", x, 16.2, k) for n, x in enumerate((78, 82))],
        *[prop(f"sc_pine_{n}", "tree", x, z, k, variant="pine") for n, (x, z) in enumerate([(46, 18), (56, 17.6)])],
        # what people have left about
        prop("sc_cup1", "cup", 58.1, 114.6, f + 0.75),
        prop("sc_bottle1", "bottle", 52.1, 74, q + 0.75),
        prop("sc_box1", "cardboard_box", 63.4, 105, f),
        prop("sc_box2", "cardboard_box", 90, 106, f),
        prop("sc_pot1", "flower_pot", 82, 118.6 - 1.2, f),
    ]


def anchors() -> list[dict]:
    p, s, f, q, k = PARK, STREET, FONDO, SQUARE, LOOKOUT
    route = [("The foot of the stairs", 74, 172), ("The street", 74, 144), ("The market", 74, 109),
             ("The square", 74, 72), ("The garden", 74, 39.4), ("The lookout", 74, 24),
             ("Over the edge", 88, 24), ("The view", 88, 31.4)]
    laps = [(20, 190.4), (124, 190.4), (126, 191.4), (124, 192.4), (20, 192.4), (18, 191.4)]
    out = [
        anchor("spawn_dog", "start", "Start dog", 65, 180, p),
        anchor("spawn_human", "start", "Start human", 67, 180, p),
        *[anchor(f"route_{n}", "route", label, x, z, level_of(x, z)) for n, (label, x, z) in enumerate(route)],
        *loop("hazard_bike_a", "Cyclist", laps, p),
        anchor("hazard_scooter_0", "hazard", "Scooter", 86, 147, s),
        anchor("hazard_scooter_1", "hazard", "Scooter", 112, 147, s),
        anchor("flock_parc", "flock", "River pigeons", 80, 180, p),
        anchor("flock_fondo", "flock", "Market pigeons", 84, 109, f),
        anchor("flock_placa", "flock", "Square pigeons", 66, 69, q),
        # names
        anchor("place_parc", "place", "Parc Fluvial del Besòs", 74, 180, p),
        anchor("place_fondo", "place", "Mercat del Fondo", 74, 108, f),
        anchor("place_rellotge", "place", "Plaça del Rellotge", 74, 66, q),
        anchor("place_mirador", "place", "Mirador del Fondo", 74, 20, k),
        # hidden finds (docs/specs/llista.md)
        anchor("find_clock", "poi", "Under the garden wall", 67, 53.4, q),
        anchor("find_river", "poi", "With your back to the stairs", 79.6, 176.6, p),
        anchor("find_top", "poi", "Past the viewfinder", 93.6, 33, k),
        # surveillance cameras
        anchor("cam_sc_parc", "camera", "River cam", 64, 169, p + 8),
        anchor("cam_sc_fondo", "camera", "Market cam", 82, 101, f + 8),
        anchor("cam_sc_placa", "camera", "Square cam", 42, 52, q + 8),
        anchor("cam_sc_mirador", "camera", "Lookout cam", 60, 12, k + 7),
        # who is about
        anchor("crowd_ped_a_0", "crowd", "Market W", 36, 108.4, f),
        anchor("crowd_ped_a_1", "crowd", "Market E", 112, 108.4, f),
        anchor("crowd_ped_b_0", "crowd", "Street W", 36, 142, s),
        anchor("crowd_ped_b_1", "crowd", "Street E", 82, 142, s),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, river W", 14, 183.4, p),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, river E", 52, 183.4, p),
    ]
    far = drawn_walk(out, FAR_WALK)
    for corner in far:
        corner["y"] = level_of(corner["x"], corner["z"])
    return out + far + reverse_walk(out)


def build() -> dict:
    bases.clear()
    bounds = {"x0": 0, "x1": 150, "z0": 0, "z1": 214}
    return {
        "manifest": {
            "version": 2, "units": "meters", "worldBounds": bounds, "seaLevel": RIVER, "style": "santa_coloma",
            "groundY": 0, "tracks": [], "districtRefs": [],
        },
        # the bank goes down into the Besòs, which is nowhere deep: her human wades
        "swim": {**swim((WEST, EAST), [(WEST + 0.5, EAST - 0.5)], PARK_Z[1], PARK, RIVER, 11.6),
                 "shelf": 4.5, "bend": 0.2, "deepest": 0.7},
        "districts": [
            {
                "id": "santa_coloma", "label": "Santa Coloma", "bounds": bounds, "surfaces": surfaces(), "roads": [],
                "parcels": parcels(), "barriers": walls() + bases, "crossings": [], "props": props(), "anchors": anchors(),
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
