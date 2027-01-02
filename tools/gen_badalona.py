"""Generates data/layouts/badalona.json, the ninth barri (docs/specs/badalona.md).

Badalona from its town square to the end of its pier and along the shore to its
port, in TownMapV2 format (310 x 251 m, open to the south), after PoLR 1's walks 4
and 27 and the portfolio walk's seafront. North to south:
  - the Plaça de la Vila, and Carrer del Mar down from it over two side streets,
    hung with pennants and a traca from balcony to balcony
  - the Rambla under its palms
  - the coast line at street level between its walls, with three underpasses down
    under it and a footbridge over it
  - the promenade, the beach with the Dimoni on it on his night, and the sea,
    open to swimmers as far as a line of floats
and along the promenade, going west as the coast does towards Barcelona: the
underpass from Carrer del Mar, the beach bars, the fabrica with the Pont
del Petroli in front of it, out over the sea, a block of restaurants, the red footbridge, the port.
"""

import math
from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from bends import carry, shape
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "badalona.json"

Y = 0.15  # paving (m)
SAND_Y = 0.08
DIMONI = (70, 126.2)
SEA_Y = -1.3
WEST, EAST = -84, 180
SHORE_E = 214  # the promenade and the sand go on past the station
FENCE_Z = 124.2
DOGS = (186, 212)  # x, the dogs' beach, fenced
GATE = 130.4  # z, the middle of the way in to it, on its west side
POOLS = (158, 181)  # x, the swimming complex, between the promenade and the sea
LANE = 183.5  # x, down between the two
TOWN = 6  # the west end of the streets behind the Rambla
MAR = (88, 100)  # Carrer del Mar, west and east walls
LANE_W, LANE_E = (40, 48), (142, 150)
SQUARE = (62, 126, -23, -1)
CROSS = (-1, 8)  # the street across, under the square
SIDES = ((25, 30.5), (47.5, 53))  # z, the streets across Carrer del Mar (Santtu, 2026-12-27)
UPPER, MIDDLE, LOWER = (8, 25), (30.5, 47.5), (53, 80)  # z, the blocks between them
FABRICA = (-34, -26)  # x, the last street to the west
FRONT = 10  # m, how deep the houses that face Carrer del Mar are
FAR_W = -82  # the west end of the streets
ALLEY = (4, 8)  # x, a passage through the longest blocks
PEP = (-60, -34, 8, 47.5)  # Plaça Pep Ventura; the first side street comes out on it
GARDEN = 29.6  # z, where its garden begins
PLAY = (PEP[0], -53, 36.4, PEP[3])  # the soft blue floor in it
COURT = (FAR_W, PEP[0], 8, 25)  # the basketball court beside it
POMPEU = (110, 142, 30.5, 47.5)  # Plaça de Pompeu Fabra, behind Carrer del Mar
METRO = (124.5, 127.5, 32.6, 34.16, 39.2)  # the way down: its x, its floor and its steps
PARK = (178, 214, -35, 90)  # Can Solei
WALK_W, WALK_E = (178, 185), (207, 211)  # x, its long paths
RAMBLA = (80, 102)
STATION = (114, 138)  # x, between two underpasses, an open square before it
BANK = (102, 110)
PROM = (110, 123)
SHORE = 143  # the end of the flat sand
SWIM_FAR = 166  # the swim line, a dozen strokes past the waterline
PIER = (11.5, 18.5)  # in front of the fabrica, as it is
OUT_X = 15  # its middle
HEAD = (9, 21, 186, 198)  # the pier's end
SWIM = ((-48, HEAD[0]), (HEAD[1], 212.5))  # the sea open to swimmers, either side of the pier
RAMP = {"steps": 40, "rise": 0.05, "tread": 0.5}  # up onto it, PontPetroli.GRADE; halves add up exactly, so no joint has a gap
FUNNEL = (6.5, 5.0, 4.0, 3.5)  # half its width every 4 m from the foot (PontPetroli.FUNNEL)
DECK_Y = round(Y + 40 * 0.05, 3)  # the pier, high over the water
RAIL_Y = 0.55
LINE_TOP = 1.4  # the walls along the line
UNDER_P, UNDER_W, UNDER_E = (-15, -7), (90, 98), (142, 150)  # the pier's, the street's, the east beach's
DIPS = {"p": UNDER_P, "w": UNDER_W, "e": UNDER_E}
DOWN = {"steps": 14, "rise": 0.19, "tread": 0.36}
PIT_Y = round(Y - 14 * 0.19, 3)  # the floor under the line
FLIGHT = 14 * 0.36  # how far each underpass's steps reach out into the street
LINE_W = WEST - 6  # as far west as the port's garden; from there the pale city has it (PaleRails)
PORT = (-84, -50)  # the quay, where the sand ends
MOLE = (-84, -78, 184)  # the breakwater to walk out on, and how far
BRIDGE = (-54.6, -50.4)  # the red footbridge over the line
BRIDGE_Y = 4.9  # over the trains' roofs
STEPS = {"steps": 25, "rise": round((BRIDGE_Y - Y) / 25, 6), "tread": 0.36, "up": "w"}
FOOT = -41.4  # x, where both its flights start
FLIGHTS = ((97.6, 101.5), (110.5, 114.4))  # z, the Rambla's and the promenade's
SHADES = [(56.4, True), (60, True), (63.6, False), (-36, True), (-32.4, True), (-28.8, False), (161.8, True), (165.4, False)]  # x, and which carry canvas on to the next
GREEN = (-84, BRIDGE[0] - 0.25, 88, 101.7)  # the dogs' green at the end of the Rambla, by the red bridge
GREEN_GATE = (-67, -63.6)  # x, the way in to it, from the street
STRIP = (110.4, 117.4)  # z, what stands between the line and the promenade

BARS = [(37.6, 47.6), (51.4, 59.4), (63.2, 71.2), (75, 82.6)]  # x, with room for a palm between them

FAR_WALK = [
    (84, 3.5),
    (44, 3.5),
    (44, 91),
    (94, 91),
    (94, 117),
    (96, 129.4),
    (118, 129.4),
    (146, 129),
    (146, 116),
    (146, 91),
    (146, 3.5),
    (94, 3.5),
    (94, -7),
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


def onlookers() -> list[dict]:
    """Who has come down to the sand for the Cremada: two arcs round the
    Dimoni, open to the east, where the walk ends."""
    out = []
    for ring, (radius, first, last, count) in enumerate(((9.0, -82, 84, 13), (11.0, -76, 80, 13))):
        for n in range(count):
            turn = math.radians(first + (last - first) * n / (count - 1) + 4 * math.sin(n * 2.7 + ring))
            far = radius + 0.7 * math.sin(n * 4.1 + ring)
            x, z = DIMONI[0] - far * math.cos(turn), DIMONI[1] + far * math.sin(turn)
            if abs(z - PROM[1]) < 0.95 or z < 118.4:
                continue  # the promenade's edge and its benches; the bars' tables
            face = math.atan2(DIMONI[0] - x, DIMONI[1] - z)
            row = anchor(f"watch_{ring}{n:02d}", "watch", "Come to see him burn", round(x, 2), round(z, 2),
                         SAND_Y if z > PROM[1] else Y)
            out.append(row | {"yaw": round(math.degrees(face)) % 360})
    return out


def round_flight(gid: str, z0: float, z1: float, flight: tuple[float, float]) -> list[dict]:
    """A street from end to end but for where the red bridge's flight stands: ground
    under stairs is ground somebody could be under them on."""
    north = gid == "bad_rambla"
    holes = [(BRIDGE[0] - 0.25, FOOT, flight[0] - 0.25 if north else flight[1] + 0.25)]
    holes += [(a, b, z1 - FLIGHT if north else z0 + FLIGHT) for a, b in DIPS.values()]
    holes += [GREEN[:3]] if north else []
    out, x = [], WEST
    for x0, x1, z in sorted(holes):
        out += [ground(gid, x, x0, z0, z1)] if x0 > x else []
        out.append(ground(gid, x0, x1, *((z0, z) if north else (z, z1))))
        x = x1
    out.append(ground(gid, x, EAST if north else SHORE_E, z0, z1))
    for n, piece in enumerate(reversed(out)):  # the east end keeps the name
        piece["id"] = f"{gid}_{n}" if n else gid
    return out[::-1]


def underpasses() -> tuple[list[dict], list[dict]]:
    """Down one flight, under the line and up another: their floors and steps, and
    the walls down both sides, which stand up over the street as a parapet."""
    floors, walls = [], []
    for name, (x0, x1) in DIPS.items():
        north, south = (BANK[0] - FLIGHT, BANK[0]), (BANK[1], BANK[1] + FLIGHT)
        floors += [
            ground(f"bad_sota_{name}", x0, x1, *BANK, PIT_Y),
            ground(f"bad_escales_{name}_n", x0, x1, *north, PIT_Y, stairs={**DOWN, "up": "n"}),
            ground(f"bad_escales_{name}_s", x0, x1, *south, PIT_Y, stairs={**DOWN, "up": "s"}),
        ]
        for side, x in (("w", x0 - 0.25), ("e", x1 + 0.25)):
            # a parapet by the steps; under the line the wall ends below the rails
            for part, (a, b), top in (("n", north, Y + 0.95), ("m", BANK, Y), ("s", south, Y + 0.95)):
                walls.append(rail(f"sota_{name}_{side}{part}", "retaining_wall", round(top - PIT_Y, 2), (x, a), (x, b), y=PIT_Y))
    return floors, walls


def footbridge() -> list[dict]:
    """The walls of the red bridge's two flights, stepping up with them, and the
    railings between: nobody gets in under it or off the side of it."""
    out = []
    low, high = Y, BRIDGE_Y + 0.95
    for (z0, z1), side, sea in zip(FLIGHTS, "ns", (False, True)):
        far, near = (z1 + 0.25, z0 - 0.25) if sea else (z0 - 0.25, z1 + 0.25)  # away from the line, and by it
        end = BRIDGE[0] - 0.25
        out.append(rail(f"vermell_end_{side}", "retaining_wall", high - low, (end, z0 - 0.25), (end, z1 + 0.25)))
        out.append(rail(f"vermell_top_{side}", "retaining_wall", high - low, (end, far), (BRIDGE[1], far)))
        for n in range(5):
            x0, x1 = (BRIDGE[1] + (FOOT - BRIDGE[1]) * k / 5 for k in (n, n + 1))
            top = BRIDGE_Y - (BRIDGE_Y - Y) * n / 5 + 0.6
            for way, z in (("far", far), ("near", near)):
                out.append(rail(f"vermell_{way}_{side}{n}", "retaining_wall", round(top - low, 2), (round(x0, 3), z), (round(x1, 3), z)))
    for n, x in enumerate(BRIDGE):
        a, b = FLIGHTS[0][1] + (0.25 if n else 0), FLIGHTS[1][0] - (0.25 if n else 0)
        out.append(rail(f"vermell_rail_{n}", "bridge_rail", 1.15, (x, a), (x, b), y=BRIDGE_Y))
    return out


def ramp_half(z: float) -> float:
    """Half the width of the pier's ramp at z: a funnel at its foot (PontPetroli.half_at)."""
    n = min((z - PROM[1]) / 4, len(FUNNEL) - 1.0)
    k = min(int(n), len(FUNNEL) - 2)
    return FUNNEL[k] + (FUNNEL[k + 1] - FUNNEL[k]) * (n - k)


def ramp() -> list[dict]:
    """The planks up to the pier, a slab at a time, each as wide as its wider end."""
    return [ground(f"bad_pont_rampa_{n + 1}", *(OUT_X + side * round(ramp_half(PROM[1] + n * RAMP["tread"]), 4) for side in (-1, 1)),
                   PROM[1] + n * RAMP["tread"], PROM[1] + (n + 1) * RAMP["tread"], round(Y + (n + 1) * RAMP["rise"], 3))
            for n in range(RAMP["steps"])]


def ramp_sides() -> list[dict]:
    """The walls up both sides of the pier's ramp with its rail on them, a length at
    a time as it climbs, and the one that closes it off by the water. No rail
    beside its foot: one there held a human on the sand, the dog on its other side."""
    out = []
    lengths, grade = 5, RAMP["rise"] / RAMP["tread"]
    for name, side in (("w", -1), ("e", 1)):
        for n in range(lengths):
            a, b = (PROM[1] + (SHORE - PROM[1]) * k / lengths for k in (n, n + 1))
            top = Y + (b - PROM[1]) * grade + 1.05
            ends = [(OUT_X + side * ramp_half(z), z) for z in (a, b)]
            out.append(rail(f"pont_rampa_{name}{n}", "ramp_wall", round(top - SAND_Y, 3), *ends, y=SAND_Y))
    out.append(rail("pont_front", "retaining_wall", 1.2, (PIER[0], SHORE - 0.25), (PIER[1], SHORE - 0.25), y=SAND_Y))
    return out


def side_streets() -> list[dict]:
    """The two streets across the town, each a piece from one crossing to the next:
    from its west end to the park. The upper one comes out on Plaça Pep Ventura."""
    runs = [("v", FABRICA[0], ALLEY[0]), ("w", ALLEY[0], LANE_W[0]), ("m", LANE_W[1], MAR[0]), ("n", MAR[1], LANE_E[0]), ("e", LANE_E[1], PARK[0])]
    out = [ground(f"bad_side_{side}_{n}", a, b, *z) for n, z in enumerate(SIDES) for side, a, b in runs]
    return [*out, ground("bad_side_f_0", FAR_W, PEP[0], *SIDES[0]), ground("bad_side_f_1", FAR_W, FABRICA[0], *SIDES[1])]


def between_the_side_streets() -> list[dict]:
    """The blocks up Carrer del Mar: houses that face it, and behind them houses that
    face the side streets, but for the square of Pompeu Fabra."""
    out = []
    for row, z, floors in (("u", UPPER, 3), ("m", MIDDLE, 3)):
        out += [
            block(f"bad_mar_w{row}", MAR[0] - FRONT, MAR[0], *z, floors, "#d9b18c", "+x", "+z", "-z"),
            block(f"bad_mar_e{row}", MAR[1], MAR[1] + FRONT, *z, floors, "#e3cba6", "-x", "+x", "+z", "-z"),
            block(f"bad_w2{row}", LANE_W[1], MAR[0] - FRONT, *z, floors, "#dcb892", "+z", "-z", "-x"),
            block(f"bad_f1{row}", FABRICA[1], ALLEY[0], *z, floors, "#e3cba6", "+z", "-z", "-x", "+x"),
            block(f"bad_w1{row}", ALLEY[1], LANE_W[0], *z, 2, "#e0c29c", "+z", "-z", "+x", "-x"),
            block(f"bad_e2{row}", LANE_E[1], PARK[0], *z, 2, "#dcc3a0", "+z", "-z", "-x", "+x"),
        ]
    return [*out, block("bad_e1u", MAR[1] + FRONT, LANE_E[0], *UPPER, 3, "#d8bd98", "+z", "-z", "+x")]


def pompeu_ground() -> list[dict]:
    """The square round the way down to the metro: 14 steps to a floor before a gate."""
    a, b, far, floor, near = METRO
    x0, x1, z0, z1 = POMPEU
    return [
        ground("bad_pompeu", x0, x1, near, z1),  # one piece, with room for its name
        ground("bad_pompeu_1", x0, a, z0, near), ground("bad_pompeu_2", b, x1, z0, near),
        ground("bad_pompeu_3", a, b, z0, far),
        ground("metro_pit_floor", a, b, far, floor, PIT_Y),
        ground("metro_pit_steps", a, b, floor, near, PIT_Y, stairs={**DOWN, "up": "s"}),
    ]


def park_ground() -> list[dict]:
    """Can Solei: a path of sand down each side, one across where each street comes in,
    and lawns between them. The middle one is a square round the clock tower."""
    x0, x1, z0, z1 = PARK
    across = [CROSS, *SIDES, (LOWER[1], z1)]
    out = [ground("park_walk_w", *WALK_W, z0, z1), ground("park_walk_e", *WALK_E, z0, z1), ground("park_edge", WALK_E[1], x1, z0, z1)]
    inside = (WALK_W[1], WALK_E[0])
    out += [ground(f"park_path_{n}", *inside, *z) for n, z in enumerate(across)]
    ends = [z0, *(z for pair in across for z in pair)]
    names = ["park_pines", "park_lawn", "park_square", "park_shore"]
    return out + [ground(name, *inside, a, b) for name, a, b in zip(names, ends[::2], ends[1::2])]


def loop(prefix: str, label: str, points: list[tuple[float, float]], y: float) -> list[dict]:
    return [anchor(f"{prefix}_{n}", "hazard", label, x, z, y) for n, (x, z) in enumerate(points + points[:1])]


def build() -> dict:
    mid = sum(MAR) / 2
    bank_z = sum(BANK) / 2
    dips, dip_walls = underpasses()
    line = [LINE_W, *UNDER_P, *UNDER_W, *UNDER_E, SHORE_E]
    surfaces = [
        ground("bad_placa", *SQUARE),
        ground("bad_mar", *MAR, CROSS[1], RAMBLA[0]),
        ground("bad_cross_w", FAR_W, FABRICA[1], *CROSS),
        ground("bad_cross", FABRICA[1], PARK[0], *CROSS, bend=("s", 1.4)),
        *side_streets(),
        ground("bad_pep", *PEP[:3], GARDEN),
        ground("bad_pep_kerb", *PEP[:2], GARDEN, GARDEN + 0.3),
        ground("bad_pep_garden", *PEP[:2], GARDEN + 0.3, PLAY[2]),
        ground("bad_pep_garden_1", PLAY[1], PEP[1], *PLAY[2:]),
        ground("bad_pep_play", *PLAY),
        ground("bad_court", *COURT),
        *pompeu_ground(),
        ground("bad_alley_0", *ALLEY, *UPPER),
        ground("bad_alley_1", *ALLEY, *MIDDLE),
        ground("bad_alley_2", *ALLEY, *LOWER),
        *park_ground(),
        ground("bad_lane_w", *LANE_W, CROSS[1], RAMBLA[0]),
        ground("bad_lane_e", *LANE_E, CROSS[1], RAMBLA[0]),
        *round_flight("bad_rambla", *RAMBLA, FLIGHTS[0]),
        ground("dogs_green", *GREEN[:3], RAMBLA[1]),
        *[ground(f"bad_under_{n}", a, b, *BANK) for n, (a, b) in enumerate(zip([LINE_W, *line[2:7:2]], [*line[1:7:2], SHORE_E]))],
        *dips,
        *round_flight("bad_passeig", *PROM, FLIGHTS[1]),
        ground("beach_sand_w", PORT[1], PIER[0], PROM[1], SHORE, SAND_Y),
        ground("beach_sand_e", PIER[1], SHORE_E, PROM[1], SHORE, SAND_Y),
        ground("bad_pont", *PIER, SHORE, HEAD[2], DECK_Y),
        ground("bad_pont_head", *HEAD, DECK_Y),
        *ramp(),
        ground("bad_moll", *PORT, PROM[1], SHORE),
        ground("bad_jardi", WEST - 6, WEST, PROM[0], SHORE),  # past the port's fence
        ground("bad_mole", MOLE[0], MOLE[1], SHORE, MOLE[2]),
        ground("bad_pont_port", -63, -60, SHORE, 168),
        ground("bad_fabrica_st", *FABRICA, CROSS[1], RAMBLA[0]),
        ground("bad_vermell", *BRIDGE, FLIGHTS[0][0], FLIGHTS[1][1], BRIDGE_Y, deck=True),
        *[ground(f"bad_vermell_{side}", BRIDGE[1], FOOT, *z, stairs=STEPS) for side, z in zip("ns", FLIGHTS)],
        ground("sea_water_med", -90, 190, SHORE, 206, SEA_Y),
    ]
    parcels = [
        # round the square: the town hall on its north side
        block("bad_town_hall", 83.5, 104.5, -35, -23, 5, "#e8dcc0", "+z"),
        block("bad_nw", TOWN, 62, -35, -1, 3, "#d3ab8a", "+x", "+z"),
        block("bad_ne", 126, 178, -35, -23, 3, "#d8bd98", "-x"),
        block("bad_mercat", 126, 150, -23, -1, 3, "#b5714b", "-x", "+z"),
        block("bad_ne2", 150, 178, -23, -1, 3, "#dcc3a0", "+z"),
        block("bad_n1", 62, 83.5, -35, -23, 3, "#dcb892", "+z"),
        block("bad_n2", 104.5, 126, -35, -23, 3, "#e0c6a2", "+z"),
        # down to the Rambla
        block("bad_w1", ALLEY[1], LANE_W[0], *LOWER, 2, "#e0c29c", "+z", "-z", "+x", "-x"),
        block("bad_w2", LANE_W[1], MAR[0], *LOWER, 3, "#d9b18c", "+z", "-z", "+x", "-x"),
        block("bad_e1", MAR[1], LANE_E[0], *LOWER, 3, "#e3cba6", "+z", "-z", "+x", "-x"),
        block("bad_e2", LANE_E[1], 178, *LOWER, 2, "#dcc3a0", "+z", "-z", "-x"),
        *between_the_side_streets(),
        # along the Rambla to the west
        block("bad_f1", FABRICA[1], ALLEY[0], *LOWER, 4, "#e3cba6", "+z", "-z", "-x", "+x"),
        block("bad_f2", FAR_W, FABRICA[0], *LOWER, 3, "#dcb892", "+z", "-z", "+x"),
        block("bad_f3", FAR_W, PEP[0], *MIDDLE, 3, "#d3ab8a", "+z", "-z", "+x"),
        block("bad_f5", FAR_W, FABRICA[0], -21, CROSS[0], 3, "#dcc3a0", "+z"),
        block("bad_f6", FABRICA[0], TOWN, -21, CROSS[0], 3, "#d8bd98", "+z"),
        # between the line and the promenade (world/seafront_town.gd)
        block("bad_works", -3, 34, *STRIP, 3, "#e6dcc6", "+z", "-z", "+x", "-x"),
        *[block(f"bad_bar_{n}", *x, STRIP[0], 115.4, 1, "#e9e4d8", "+z") for n, x in enumerate(BARS, 1)],
        block("bad_menjar", -30, -19, *STRIP, 4, "#e0c29c", "+z", "+x", "-x"),
        block("bad_hotel", -83, -62, 113, 123, 9, "#eef0ee", "+z", "+x"),
        block("bad_station", *STATION, 91, BANK[0] - 0.1, 3, "#d6c4a6", "+z", "-z", "+x", "-x"),  # on the town's side of the line
        block("bad_piscina", *POOLS, 124.4, 130.4, 2, "#f2f1ea", "+z", "-z", "+x", "-x"),
        block("bad_e3", EAST, SHORE_E, 90, BANK[0] - 0.1, 4, "#dcb892", "+z", "-z", "+x", "-x"),
    ]
    barriers = [
        *[rail(f"bank_{n}", "rail_bank", LINE_TOP - Y, (a, bank_z), (b, bank_z)) for n, (a, b) in enumerate(zip(line[::2], line[1::2]))],
        *[rail(f"deck_{n}", "rail_deck", LINE_TOP, (a, bank_z), (b, bank_z), y=0) for n, (a, b) in enumerate(DIPS.values())],
        *dip_walls,
        *footbridge(),
        # only where nobody may swim: by the port, under the pier and at the east end
        *[rail(f"shore_rope_{n}", "rope_rail", 0.6, (a, SHORE - 0.4), (b, SHORE - 0.4), y=SAND_Y)
          for n, (a, b) in enumerate([(PORT[1], SWIM[0][0]), (SWIM[0][1], PIER[0]), (PIER[1], SWIM[1][0]), (SWIM[1][1], SHORE_E)])],
        *ramp_sides(),
        rail("pont_rail_w", "pier_rail", 1.05, (PIER[0], SHORE), (PIER[0], 156), (PIER[0], 171), (PIER[0], HEAD[2]),
             (HEAD[0], HEAD[2]), (HEAD[0], HEAD[3]), (HEAD[1], HEAD[3]), y=DECK_Y),
        rail("pont_rail_e", "pier_rail", 1.05, (PIER[1], SHORE), (PIER[1], 156), (PIER[1], 171), (PIER[1], HEAD[2]),
             (HEAD[1], HEAD[2]), (HEAD[1], HEAD[3]), y=DECK_Y),
        rail("volley_net", "garland", 0.1, (110, 133), (122, 133), y=round(SAND_Y + 2.2, 2)),
        # the town's own edges
        rail("edge_w", "guardrail", 0.9, (WEST, RAMBLA[0]), (WEST, BANK[0])),
        rail("edge_w2", "guardrail", 0.9, (WEST, PROM[1]), (WEST, SHORE)),
        rail("port_hedge", "hedge", 1.5, (WEST - 1, PROM[0] + 1.5), (WEST - 1, 126), (WEST - 1, 134), (WEST - 1, SHORE - 2)),
        # the port: rocks under the quay and down both sides of the breakwater
        *[rail(f"port_rocks_{n}", "breakwater", high, *points, y=-1.7) for n, (high, points) in enumerate([
            (1.75, [(MOLE[1], SHORE + 1.8), (-64, SHORE + 1.8)]), (1.75, [(-59, SHORE + 1.8), (PORT[1] + 1, SHORE + 1.8)]),
            (2.6, [(MOLE[1] + 1.8, SHORE), (MOLE[1] + 1.8, MOLE[2] + 1)]), (2.6, [(MOLE[0] - 1.8, SHORE), (MOLE[0] - 1.8, MOLE[2] + 1)]),
            (2.6, [(MOLE[0], MOLE[2] + 1.8), (MOLE[1], MOLE[2] + 1.8)])])],
        rail("quay_rail_w", "pier_rail", 1.05, (MOLE[1], SHORE), (-63, SHORE), (-63, 168), (-60, 168), (-60, SHORE), (PORT[1], SHORE)),
        rail("mole_rail", "pier_rail", 1.05, (MOLE[0], SHORE), (MOLE[0], MOLE[2]), (MOLE[1], MOLE[2]), (MOLE[1], SHORE)),
        *[rail(f"edge_w_{n}", "guardrail", 0.9, (FAR_W, a), (FAR_W, b)) for n, (a, b) in enumerate([(CROSS[0], SIDES[0][1]), SIDES[1]])],
        # the park's own: a hedge along its far side, lawns with one toward the streets
        rail("park_hedge_e", "hedge", 1.5, (PARK[1] - 0.5, PARK[2]), (PARK[1] - 0.5, PARK[3])),
        rail("park_hedge_n", "hedge", 1.5, (PARK[0], PARK[2] + 0.5), (PARK[1] - 1, PARK[2] + 0.5)),
        *[rail(f"park_hedge_{n}", "hedge", 0.7, (WALK_W[1] + 0.5, a + 1), (WALK_W[1] + 0.5, b - 1)) for n, (a, b) in enumerate([(-26, -4), (11, 22), (56, 66), (70, 78)])],
        *[rail(f"metro_wall_{n}", "retaining_wall", round(Y + 0.95 - PIT_Y, 2), a, b, y=PIT_Y) for n, (a, b) in enumerate([
            ((METRO[0] - 0.25, METRO[2] - 0.5), (METRO[0] - 0.25, METRO[4])), ((METRO[1] + 0.25, METRO[2] - 0.5), (METRO[1] + 0.25, METRO[4])),
            ((METRO[0], METRO[2] - 0.25), (METRO[1], METRO[2] - 0.25))])],
        # the dogs' green: fenced round, one way in
        rail("green_fence_w", "paling", 1.15, (GREEN_GATE[0], GREEN[2]), (GREEN[0] + 0.4, GREEN[2]), (GREEN[0] + 0.4, GREEN[3])),
        rail("green_fence_e", "paling", 1.15, (GREEN_GATE[1], GREEN[2]), (GREEN[1] - 0.4, GREEN[2]), (GREEN[1] - 0.4, GREEN[3])),
        rail("green_fence_s", "paling", 1.15, (GREEN[0] + 0.4, GREEN[3]), (GREEN[1] - 0.4, GREEN[3])),
        # the basketball court, open to the square
        rail("court_fence_n", "iron_rail", 1.4, (COURT[0], COURT[2]), (COURT[1], COURT[2])),
        rail("court_fence_s", "iron_rail", 1.4, (COURT[0], COURT[3]), (COURT[1] - 4, COURT[3])),
        rail("edge_e2", "guardrail", 0.9, (SHORE_E, BANK[1]), (SHORE_E, PROM[1])),
        # a groyne closes the beach, down over the sand and out into the sea
        rail("east_rocks_0", "breakwater", 1.9, (SHORE_E + 0.8, PROM[1]), (SHORE_E + 0.8, 133), y=-0.4),
        rail("east_rocks_1", "breakwater", 1.6, (SHORE_E + 0.8, 133), (SHORE_E + 0.8, SHORE), y=-0.4),
        rail("east_rocks_2", "breakwater", 2.6, (SHORE_E + 0.8, SHORE), (SHORE_E + 0.8, 172), y=-1.7),
        # the dogs' beach, past the pools: they run loose in there, and one goes in from the
        # west (Santtu, 2026-12-27)
        rail("dogs_fence_n", "paling", 1.15, (DOGS[0], GATE - 3), (DOGS[0], FENCE_Z), (DOGS[1], FENCE_Z), (DOGS[1], SHORE - 0.6), y=SAND_Y),
        rail("dogs_fence_w", "paling", 1.15, (DOGS[0], GATE + 3), (DOGS[0], SHORE - 0.6), y=SAND_Y),
    ]
    pennants = [12, 17, 22, 34, 57, 61, 65, 70, 76]
    props = [
        # the square
        prop("bad_fountain", "fountain", 99.5, -10.5),
        prop("bad_plaza_lamp_e", "lamppost", 118.4, -17),
        prop("bad_plaza_lamp_w", "lamppost", 68, -18),
        prop("bad_plaza_lamp_m", "lamppost", 88, -4.5),
        prop("bad_plaza_bench1", "bench", 108, -20.6),
        prop("bad_plaza_bench2", "bench", 80, -20.6),
        prop("bad_plaza_bed1", "flower_bed", 111, -4),
        *[prop(f"bad_stall_{n}", "spice_stall", 122.4, z, variant=sells, yaw=-90) for n, (z, sells) in enumerate([(-19, "fruit"), (-13.6, "bakery"), (-5, "tea")])],
        prop("bad_crates_m", "crates", 124.9, -9.4),
        *[prop(f"bad_hall_cypress{n}", "tree", x, -21.6, variant="cypress") for n, x in enumerate([86.8, 101.2])],
        prop("bad_plaza_bed2", "flower_bed", 66, -5),
        prop("bad_plaza_tree1", "tree", 118, -4),
        prop("bad_plaza_tree2", "tree", 104, -4),
        prop("bad_plaza_tree3", "tree", 70, -4.4),
        prop("bad_t1", "cafe_table", 74, -15),
        prop("bad_t2", "cafe_table", 69, -12.5),
        prop("bad_t3", "cafe_table", 74, -10),
        prop("bad_c1", "cafe_chair", 74, -13.6),
        prop("bad_c2", "cafe_chair", 69, -11.1),
        prop("bad_c3", "cafe_chair", 72.6, -10),
        prop("bad_bin_plaza", "bin", 100, -3.2),
        # Carrer del Mar: pennants for the fiesta, wall to wall
        *[prop(f"dimoni_flags_{n}", "garland", MAR[0], z, to=[MAR[1], z], height=6.6, festival="cremada") for n, z in enumerate(pennants)],
        *[prop(f"bad_mar_lamp{n}", "lamppost", x, z) for n, (x, z) in enumerate([(99.4, 57.5), (88.6, 74), (99.4, 20), (88.6, 36), (99.4, 45.6)], 1)],
        prop("bad_mar_bin", "bin", 89.1, 60),
        prop("bad_mar_bin2", "bin", 98.9, 33),
        prop("bad_mar_b1", "bollard", 98.9, 9),
        prop("bad_mar_b2", "bollard", 89.1, 9),
        *[prop(f"bad_side_b{n}", "bollard", x, sum(z) / 2) for n, (x, z) in enumerate([(x, z) for z in SIDES for x in (87, 101)])],
        *[prop(f"bad_side_lamp{n}", "lamppost", x, z) for n, (x, z) in enumerate([(66, 26), (122, 29.6), (22, 26), (66, 52.2), (122, 52.2), (164, 26), (22, 52.2), (-10, 26), (-10, 52.2), (-50, 48.4), (-70, 52.2)])],
        prop("bad_mar_b3", "bollard", 98, 79),
        prop("bad_mar_b4", "bollard", 89.4, 79),
        prop("bad_cross_lamp1", "lamppost", 122, 7),
        prop("bad_cross_lamp2", "lamppost", 64, 6.4),
        prop("bad_cross_box", "container", 164, 6.6),
        # the Rambla
        *[prop(f"bad_palm_n{n}", "tree", x, 84) for n, x in enumerate([170, 158, 134, 122, 102, 87, 66, 54, 34, 20])],
        *[prop(f"bad_palm_nn{n}", "tree", x, 84) for n, x in enumerate([112, 27, 12, -3, -17, -32, -61, -75])],
        *[prop(f"bad_palm_s{n}", "tree", x, 98) for n, x in enumerate([152, 164, 176, 110, 78, 66, 54, 34, 20])],
        *[prop(f"bad_palm_ss{n}", "tree", x, 98) for n, x in enumerate([158, 104, 84.4, 60, 27, 14, 1, -32, -64, -73, 170])],
        *[prop(f"bad_rambla_lamp{n}", "lamppost", x, z) for n, (x, z) in enumerate([(128, 84), (160, 91.4), (72, 97), (51, 87), (28, 91)])],
        prop("churro_cart", "kiosk", 99.8, 89),
        prop("bad_furgoneta", "fur-goneta", 78, 84.5),
        prop("bad_rambla_kiosk", "kiosk", 70, 87),
        prop("bad_rambla_bench1", "bench", 131.6, 86.6),
        prop("bad_rambla_bench2", "bench", 167, 94.6),
        prop("bad_rambla_bench3", "bench", 62, 95),
        prop("bad_rambla_bench4", "bench", 150, 95),
        prop("bad_rambla_bed1", "flower_bed", 140.6, 86),
        prop("bad_rambla_bed2", "flower_bed", 172, 91),
        prop("bad_rambla_bed3", "flower_bed", 86.6, 95.6),
        prop("bad_rambla_bed4", "flower_bed", 28, 87),
        # its terraces, under canvas between boxes of green
        *[prop(f"bad_shade_{n}", "terrace_box", x, 87.2, **({"variant": "shade"} if roof else {})) for n, (x, roof) in enumerate(SHADES)],
        *[prop(f"bad_rt{n}", "cafe_table", x, z) for n, (x, z) in enumerate([(58.2, 86.9), (61.9, 87.4), (-34.2, 86.9), (-30.6, 87.4), (163.6, 86.9)], 1)],
        *[prop(f"bad_rc{n}", "cafe_chair", x, z) for n, (x, z) in enumerate([(58.95, 86.9), (61.15, 87.4), (-33.45, 86.9), (-31.35, 87.4), (164.35, 86.9)], 1)],
        # Badalona's own: its benefactor among flowers, and two boys at leapfrog by the line
        prop("roca", "benefactor", 118, 85.6, yaw=-90),
        prop("nens", "leapfrog", 75.4, 100.6, yaw=90),
        *[prop(f"bad_arch_{n}", "arch_post", x, 78.6, **({"variant": "arch"} if n == 0 else {})) for n, x in enumerate([88.7, 99.3])],
        prop("bad_hydrant", "hydrant", 84, 82),
        # Plaça Pep Ventura: bare concrete where they dance, and a garden
        prop("pep_bed", "round_bed", -46, 38.6),
        *[prop(f"pep_tree_{n}", "tree", x, z, variant="plane") for n, (x, z) in enumerate([
            (-51.4, 32.4), (-40.6, 32.4), (-51.4, 45), (-40.6, 45), (-57, 10.4), (-37, 10.4), (-37, 21)])],
        *[prop(f"pep_bench_{n}", "bench", x, z) for n, (x, z) in enumerate([(-52, 9.4), (-42, 9.4), (-46, 32), (-46, 45.6)])],
        prop("pep_tower", "play_tower", -57.2, 41.6),
        prop("pep_rider_0", "spring_rider", -54.4, 39),
        prop("pep_rider_1", "spring_rider", -54.6, 43.6, yaw=40),
        prop("pep_kiosk", "kiosk", -57.4, 32.4),
        *[prop(f"pep_table_{n}", "cafe_table", -36.4, z) for n, z in enumerate([32.6, 36, 39.4])],
        *[prop(f"pep_chair_{n}", "cafe_chair", -36.4, z) for n, z in enumerate([33.9, 37.3, 40.7])],
        *[prop(f"pep_lamp_{n}", "lamppost", x, z) for n, (x, z) in enumerate([(-59, 27.4), (-35.2, 25)])],
        prop("hoop_0", "hoop", COURT[0] + 2, 16.5, variant="east"),
        prop("hoop_1", "hoop", COURT[1] - 2, 16.5, variant="west"),
        prop("court_bench", "bench", -71, 23.6),
        prop("court_bin", "bin", -65, 23.8),
        # Plaça de Pompeu Fabra, with the way down to the metro
        prop("metro_gate", "metro_gate", 126, METRO[2] + 0.14, PIT_Y),
        prop("metro_sign", "metro_sign", 128.4, METRO[4] + 0.2),
        *[prop(f"pompeu_tree_{n}", "tree", x, z) for n, (x, z) in enumerate([(115, 33.4), (115, 44.6), (137, 33.4), (137, 44.6)])],
        *[prop(f"pompeu_bed_{n}", "flower_bed", x, 36) for n, x in enumerate([119.4, 133])],
        *[prop(f"pompeu_bench_{n}", "bench", x, z) for n, (x, z) in enumerate([(120.4, 32), (131.6, 32), (114.8, 40.4), (136, 46)])],
        prop("pompeu_lamp", "lamppost", 141, 45.4),
        prop("pompeu_bin", "bin", 112.6, 40.4),
        # Can Solei
        prop("park_clock", "park_clock", 196, 39),
        prop("park_pond", "park_pond", 196, 66.4),
        *[prop(f"park_palm_{n}", "tree", x, z, variant="palm") for n, (x, z) in enumerate([(188.6, 33.6), (204, 33.6), (188.6, 44.4), (204, 44.4), (187.4, 57), (204.6, 57)])],
        *[prop(f"park_pine_{n}", "tree", x, z, variant="pine") for n, (x, z) in enumerate([
            (189, -29), (197, -31), (204, -26), (192, -20), (201, -17), (188.6, -10), (197, -8), (204, -5), (212, -20), (212, 14), (189, 12), (203, 20)])],
        *[prop(f"park_oak_{n}", "tree", x, z, variant="oak") for n, (x, z) in enumerate([(196, 14), (188.4, 80), (204.4, 80), (212, 40), (212, 60), (212, 78)])],
        *[prop(f"park_bed_{n}", "flower_bed", x, z) for n, (x, z) in enumerate([(191, 35), (201, 35), (191, 43), (201, 43)])],
        *[prop(f"park_bench_{n}", "bench", x, z) for n, (x, z) in enumerate([(196, 32), (196, 46), (191, 82.6), (201, 82.6), (192.4, 22.4), (200, 9.6)])],
        *[prop(f"park_table_{n}", "picnic_table", x, z) for n, (x, z) in enumerate([(193, -14), (200, -24), (191, 18)])],
        *[prop(f"park_lamp_{n}", "lamppost", x, z) for n, (x, z) in enumerate([(184, 10), (184, 40), (184, 62), (184, -14), (207.8, 24), (207.8, 54)])],
        prop("park_bin", "bin", 184.2, 34),
        prop("park_dig", "flower_bed", 202, 13),
        # the promenade
        *[prop(f"bad_prom_lamp{n}", "lamppost", x, 121.6, variant="mast", height=8.0) for n, x in enumerate([164, 128, 84, 50, 7])],
        prop("bad_prom_bench1", "bench", 130, 122),
        prop("bad_prom_bench2", "bench", 114, 122),
        prop("bad_prom_bench3", "bench", 60, 122.2),
        prop("bad_prom_bin", "bin", 108, 121.4),
        prop("bad_dock", "bike_dock", 86.2, 111.6),
        *[prop(f"bad_prom_palm{n}", "tree", x, 111.6) for n, x in enumerate([175, 167, 159, 49.5, 61.3, 73.1, -5.4])],
        *[prop(f"bad_ping{n}", "ping_pong", x, 113.4) for n, x in enumerate([171, 163, 155])],
        prop("bad_prom_bench4", "bench", 154, 122),
        prop("bad_prom_bench5", "bench", 72, 122.2),
        # the beach
        prop("dimoni", "dimoni", *DIMONI, SAND_Y, festival="cremada"),  # only on his night
        prop("lifeguard", "lifeguard_tower", 102, 134.4, SAND_Y),
        prop("volley_pole_e", "lamppost", 122, 133, SAND_Y, height=2.5),
        prop("volley_pole_w", "lamppost", 110, 133, SAND_Y, height=2.5),
        prop("bad_xiringuito", "kiosk", 152, 135.4, SAND_Y),
        prop("bad_xt1", "cafe_table", 152, 128, SAND_Y),
        prop("bad_xt2", "cafe_table", 155.4, 131, SAND_Y),
        prop("bad_xc1", "cafe_chair", 152, 129.4, SAND_Y),
        prop("bad_xc2", "cafe_chair", 154, 131, SAND_Y),
        prop("shower_e", "beach_shower", 138, 125, SAND_Y),
        prop("shower_w", "beach_shower", 54, 123.8, SAND_Y),
        *[prop(f"parasol_{n}", "parasol", x, z, SAND_Y) for n, (x, z) in enumerate([
            (138, 136), (131, 139), (90, 138), (83, 134), (55, 137), (48, 133), (-7, 130), (-12, 137), (2, 136), (154.6, 139.6),
        ])],
        prop("dig_e", "flower_bed", 109, 126.4, SAND_Y),
        prop("dig_w", "flower_bed", 57, 130, SAND_Y),
        prop("pool_deck", "pool_deck", sum(POOLS) / 2, 135.8, SAND_Y),
        # the dogs' green, with a few things to jump and weave through
        prop("green_sign", "dog_sign", GREEN_GATE[1] + 0.6, GREEN[2] - 0.6, variant="green"),
        prop("green_hydrant", "hydrant", -60, 90.4),
        *[prop(f"green_jump_{n}", "agility_bar", x, 95.4, yaw=90) for n, x in enumerate([-79.6, -76])],
        *[prop(f"green_weave_{n}", "weave_pole", -81 + n * 1.1, 99.6) for n in range(6)],
        prop("green_table", "agility_table", -69, 95),
        prop("green_dig", "flower_bed", -60.4, 99.6),
        prop("green_bin", "bin", -62.8, 87),
        # the dogs' beach
        prop("dogs_sign", "dog_sign", DOGS[0] + 0.8, FENCE_Z + 0.7, SAND_Y),
        prop("dogs_hydrant", "hydrant", 206, 129, SAND_Y),
        prop("dogs_shower", "beach_shower", 198.6, 135.2, SAND_Y),
        prop("dogs_log", "forest_log", 189.4, 138, SAND_Y, yaw=70),
        prop("dogs_dig", "flower_bed", 205, 137, SAND_Y),
        prop("dogs_bench", "bench", 209.6, 125.8, SAND_Y),
        prop("dogs_bin", "bin", 188.8, 121.6),
        prop("dogs_lamp", "lamppost", 197, 121.6, variant="mast", height=8.0),
        *[prop(f"dogs_palm{n}", "tree", x, 113) for n, x in enumerate([186, 196, 206])],
        # the pier
        *[prop(f"pont_lamp{n}", "lamppost", x, z, DECK_Y) for n, (x, z) in enumerate([(PIER[1] - 0.5, 150), (PIER[0] + 0.5, 163), (PIER[1] - 0.5, 176)])],
        prop("mono", "monkey", PIER[1] - 1.1, 145.4, DECK_Y, yaw=180),
        prop("bronze_dog", "bronze_dog", OUT_X, 194, DECK_Y),
        prop("pont_finder", "viewfinder", OUT_X - 3.6, 192.6, DECK_Y),
        prop("pont_bench_e", "bench", HEAD[1] - 2, 190, DECK_Y, yaw=90),
        prop("pont_bench_w", "bench", HEAD[0] + 2, 190, DECK_Y, yaw=90),
        prop("pont_bench_m", "bench", PIER[0] + 0.8, 168, DECK_Y, yaw=90),
        # the Rambla on to the west
        *[prop(f"bad_palm_f{n}", "tree", x, 84) for n, x in enumerate([4, -10, -24, -40, -54, -68])],
        *[prop(f"bad_palm_g{n}", "tree", x, 97.4) for n, x in enumerate([8, -8, -24, -56])],
        *[prop(f"bad_rambla_lamp{n}", "lamppost", x, z) for n, (x, z) in enumerate([(12, 86), (-17, 97.6), (-47, 85), (-74, 91)], 5)],
        prop("bad_rambla_bench5", "bench", 0, 86),
        prop("bad_rambla_bench6", "bench", -16, 86),
        prop("bad_rambla_bench7", "bench", -62, 95),
        prop("bad_rambla_bed5", "flower_bed", -4, 86.2),
        prop("bad_rambla_bed6", "flower_bed", -58.6, 95),
        prop("bad_rambla_bin2", "bin", -20, 85.4),
        # the promenade on to the west, and the tables outside the bars
        *[prop(f"bad_prom_lamp{n}", "lamppost", x, 121.6, variant="mast", height=8.0) for n, x in enumerate([44, 24, -28], 5)],
        *[prop(f"bad_bt{n}", "cafe_table", x, 116.9) for n, x in enumerate([39.4, 42.8, 46, 53.2, 57.2, 65, 69, 76.8, 80.6])],
        *[prop(f"bad_bc{n}", "cafe_chair", x, 116.9) for n, x in enumerate([40.7, 44.1, 54.5, 55.9, 66.3, 67.7, 78.1, 79.3])],
        *[prop(f"bad_mt{n}", "cafe_table", x, 117.2) for n, x in enumerate([-26.6, -23.6, -20.6])],
        prop("bad_mc0", "cafe_chair", -25.3, 117.2),
        prop("bad_mc1", "cafe_chair", -19.3, 117.2),
        prop("bad_bar_board", "menu_board", 48.6, 116.4),
        prop("bad_bar_board2", "menu_board", 72.2, 116.4),
        prop("bad_prom_bench6", "bench", 1, 122),
        prop("bad_prom_bench7", "bench", -34, 122),
        prop("bad_prom_bin2", "bin", 27.4, 121.6),
        # beach bars on the sand
        prop("xiringuito_e", "xiringuito", 40, 132.6, SAND_Y),
        prop("xiringuito_w", "xiringuito", -34, 133, SAND_Y),
        *[prop(f"bad_xt{n}", "cafe_table", x, z, SAND_Y) for n, (x, z) in enumerate([(35, 129), (46, 129.6), (-39, 129.6), (-29, 129)], 3)],
        *[prop(f"bad_xc{n}", "cafe_chair", x, z, SAND_Y) for n, (x, z) in enumerate([(36.3, 129), (47.3, 129.6), (-30.3, 129)], 3)],
        prop("shower_p", "beach_shower", 0, 125, SAND_Y),
        *[prop(f"parasol_{n}", "parasol", x, z, SAND_Y) for n, (x, z) in enumerate([
            (30, 137), (24, 130), (-19, 131), (6, 131), (52, 138), (-24, 138), (-43, 137),
        ], 10)],
        # boats pulled up on the sand by the port
        prop("bad_boat_1", "beached_boat", -46, 127.6, SAND_Y, yaw=70),
        prop("bad_boat_2", "beached_boat", -45.4, 131.6, SAND_Y, yaw=80),
        # the port
        *[prop(f"port_boat_{n}", "sail_boat", x, z, SEA_Y) for n, (x, z) in enumerate([
            (x, z) for z in (150, 154.6, 159.2, 163.8) for x in (-67.6, -55.4)], 1)],
        *[prop(f"port_bollard_{n}", "bollard", x, 141.8) for n, x in enumerate([-74, -68, -55])],
        *[prop(f"port_garden_{n}", "tree", WEST - 3.6 - n % 2, 113.4 + n * 5.4) for n in range(6)],
        prop("port_name", "port_letters", -81.6, 129.4, yaw=90),
        *[prop(f"port_pot_{n}", "potted_palm", x, 124.6) for n, x in enumerate([-78.4, -74.6, -70.8, -67, -63.2])],
        *[prop(f"port_palm_{n}", "tree", x, z, height=3.6) for n, (x, z) in enumerate(
            [(x, z) for z in (127.6, 130.8) for x in (-70.8, -67, -63.2)])],
        prop("port_bed_1", "flower_bed", -72.7, 129.2),
        prop("port_bed_2", "flower_bed", -65.1, 129.2),
        prop("port_boat_dry", "beached_boat", -76, 138.2, yaw=4),
        prop("port_lamp_1", "lamppost", -70, 138.6),
        prop("port_lamp_2", "lamppost", -53, 137),
        prop("port_bench_1", "bench", -65.1, 124.7),
        prop("port_bench_2", "bench", -72.7, 124.7),
        prop("port_crates", "crates", -57.6, 139.6),
        prop("port_finder", "viewfinder", -65.5, 141.8),  # out of the turn to the breakwater: a leash caught on it
        prop("far_port", "lighthouse", -81, 181),
        # what people have left about
        prop("bad_cup1", "cup", 73.9, -15, Y + 0.75),
        prop("bad_bottle1", "bottle", 63.9, 88, Y + 0.75),
        prop("bad_box1", "cardboard_box", 101.8, 87.4),
        prop("bad_cone1", "traffic_cone", 74.4, 123.8, SAND_Y),
        prop("bad_cone2", "traffic_cone", 65.6, 123.8, SAND_Y),
    ]
    # east of the underpass: no walk goes along it
    laps = [(128, 111.9), (106, 111.9), (104, 112.8), (106, 113.6), (128, 113.6), (130, 112.8)]
    anchors = [
        anchor("spawn_dog", "start", "Start dog", 94, -16),
        anchor("spawn_human", "start", "Start human", 92, -16),
        *[anchor(f"route_{n}", "route", label, x, z, *y) for n, (label, x, z, *y) in enumerate([
            ("Top of Carrer del Mar", mid, 3.5), ("Carrer del Mar", mid, 39), ("The Rambla", mid, 91),
            ("The underpass", mid, 106, PIT_Y), ("The promenade", mid, 119.4), ("By the fàbrica", 30, 119.4), ("The pier's foot", 14, 119.4), ("Out over the water", 14, 160, DECK_Y), ("The end of the pier", 14, 189.5, DECK_Y),
        ])],
        # traffic (docs/specs/hazards.md)
        *loop("hazard_bike_a", "Cyclist", laps, Y),
        anchor("hazard_scooter_0", "hazard", "Scooter", 176, 2, Y),
        anchor("hazard_scooter_1", "hazard", "Scooter", 154, 2, Y),
        # the firecrackers and the train (docs/specs/badalona.md)
        anchor("traca_west", "traca", "Traca, west balcony", MAR[0] + 0.3, 40, 5.2),
        anchor("traca_east", "traca", "Traca, east balcony", MAR[1] - 0.3, 40, 5.2),
        # the night of the Cremada (docs/specs/cremada.md)
        *[anchor(f"diable_{n}", "diable", f"A devil, {where}", x, z)
          for n, (where, x, z) in enumerate([("Carrer del Mar", 92.6, 76), ("the Rambla", 95.4, 90.5), ("the promenade", 91.2, 117.6)])],
        anchor("train_west", "train", "Toward Barcelona", LINE_W, bank_z, RAIL_Y),
        anchor("train_east", "train", "Toward Montgat", SHORE_E, bank_z, RAIL_Y),
        anchor("under_train", "poi", "Under the train", mid, bank_z, PIT_Y),
        anchor("over_train", "poi", "On the red bridge", sum(BRIDGE) / 2, bank_z, BRIDGE_Y),
        *onlookers(),
        # the walk to the port, over the bridge
        anchor("port_dog", "start", "Start dog, to the port", 62, 91),
        anchor("port_human", "start", "Start human, to the port", 64, 91),
        *[anchor(f"port_{n}", "route", label, x, z, y) for n, (label, x, z, y) in enumerate([
            ("Along the Rambla", 16, 91, Y), ("The far Rambla", -39, 91, Y), ("By the dogs' green", -58, 86.6, Y), ("Back to the bridge", -39, 92, Y), ("The red bridge", -39, 99.2, Y),
            ("Up the steps", -53, 99.2, BRIDGE_Y), ("Over the line", -53, 112, BRIDGE_Y), ("Down to the sea", -39, 112, Y),
            ("The promenade", -39, 118, Y), ("The port", -56, 118, Y), ("The quay", -56, 134, Y), ("The breakwater", -81, 134, Y),
            ("The lighthouse", -81, 177, Y)])],
        *[anchor(f"cremada_{n}", "route", label, x, z, y) for n, (label, x, z, y) in enumerate([
            ("Top of Carrer del Mar", mid, 3.5, Y), ("Under the flags", mid, 39, Y), ("The Rambla", mid, 91, Y),
            ("The underpass", mid, 106, PIT_Y), ("The promenade", mid, 118.6, Y), ("Down to the sand", 83.6, 118.6, Y),
            ("Across the sand", 81, 130, SAND_Y),
            ("In front of the Dimoni", 74.6, 134.6, SAND_Y)])],
        # from square to square and round the park
        anchor("places_dog", "start", "Start dog, to the squares", 128, 82.4),
        anchor("places_human", "start", "Start human, to the squares", 130, 82.4),
        *[anchor(f"places_{n}", "route", label, x, z) for n, (label, x, z) in enumerate([
            ("The corner of the Rambla", 146, 82.4), ("Up the lane", 146, 50.2), ("Plaça de Pompeu Fabra", 140.4, 42), ("By the metro", 126, 41.4),
            ("Out by the lane", 146, 35), ("The side street", 146, 27.8), ("The park", 181.4, 27.8), ("Into the square", 186.1, 28), ("Past the clock tower", 186.1, 39),
            ("Round the pond", 186.1, 50.2), ("Under the oaks", 209, 50.2), ("The pines", 209, 3.5), ("Out of the park", 181.4, 3.5), ("The town hall", 94, 3.5),
            ("Along the street", -30, 3.5), ("Up to the square", -47, 3.5), ("Plaça Pep Ventura", -47, 11.6), ("The basketball court", -63, 20.6)])],
        anchor("sardana", "poi", "Where they dance the sardana", -47, 18),
        anchor("park_middle", "poi", "Under the clock tower", 192.4, 39),
        # the first swim of the year, off the dogs' beach (docs/specs/swimming.md)
        anchor("bany_dog", "start", "Start dog, for a swim", 164, 119.4),
        anchor("bany_human", "start", "Start human, for a swim", 166, 119.4),
        *[anchor(f"bany_{n}", "route", label, x, z, y) for n, (label, x, z, y) in enumerate([
            ("Past the pools", LANE, 119.4, Y), ("Down beside them", LANE, GATE, SAND_Y), ("The dogs' beach", 190, GATE, SAND_Y),
            ("The end of the sand", 199, 141.6, SAND_Y), ("In up to here", 200, 153, SEA_Y), ("Out by the floats", 202, 161.6, SEA_Y),
            ("Along the floats", 178, 161.6, SEA_Y), ("Back in", 194, 152, SEA_Y), ("Out of the water", 193, 141, SAND_Y),
            ("Up the sand", 190, GATE, SAND_Y), ("The gate", LANE, GATE, SAND_Y), ("Back past the pools", LANE, 119.4, Y),
            ("By the pools", 168, 119.4, Y)])],
        anchor("swim_line", "poi", "The line of floats", 190, SWIM_FAR - 1, SEA_Y),
        anchor("dog_beach", "poi", "The dogs' beach", 189, GATE, SAND_Y),
        anchor("dogs_green", "poi", "The dogs' green", (GREEN_GATE[0] + GREEN_GATE[1]) / 2, GREEN[2] + 1),
        anchor("place_green", "place", "Àrea de gossos", -70.5, 91),
        anchor("green_play_a", "poi", "Where dogs run loose on the green, one corner", GREEN[0] + 1.4, GREEN[2] + 1),
        anchor("green_play_b", "poi", "Where dogs run loose on the green, the other", GREEN[1] - 1.4, GREEN[3] - 1),
        anchor("dogs_play_a", "poi", "Where dogs run loose, one corner", DOGS[0] + 2, 126.6, SAND_Y),
        anchor("dogs_play_b", "poi", "Where dogs run loose, the other", DOGS[1] - 2, 157, SAND_Y),
        # pigeons
        anchor("flock_placa", "flock", "Square pigeons", 82, -12),
        anchor("flock_rambla", "flock", "Rambla pigeons", 87.4, 90),
        anchor("flock_beach", "flock", "Beach pigeons", 85.4, 127, SAND_Y),
        anchor("flock_pep", "flock", "Pigeons of Plaça Pep Ventura", -41, 23.6),
        # names
        anchor("place_pep", "place", "Plaça Pep Ventura", -47, 26),
        anchor("place_pompeu", "place", "Plaça de Pompeu Fabra", 126, 43.6),
        anchor("place_solei", "place", "Can Solei", 196, 6),
        anchor("place_vila", "place", "Plaça de la Vila", 94, -12),
        anchor("place_mar", "place", "Carrer del Mar", mid, 50.2),
        anchor("place_rambla", "place", "La Rambla", 106, 91),
        anchor("place_platja", "place", "Platja de Badalona", 78, 126, SAND_Y),
        anchor("place_pont", "place", "Pont del Petroli", OUT_X, 170, DECK_Y),
        anchor("place_fabrica", "place", "La Fàbrica", 15.5, 119.4),
        anchor("place_port", "place", "El Port", -65, 138.6),
        anchor("place_gossos", "place", "Platja de Gossos", 199, 131, SAND_Y),
        # hidden finds (docs/specs/llista.md)
        anchor("find_bank", "poi", "Up against the railway", 86.6, 100.6),
        anchor("find_pier", "poi", "Where the rail begins", 27.9, 125, SAND_Y),
        anchor("find_head", "poi", "The pier's near corner", HEAD[1] - 2.3, 187.4, DECK_Y),
        # surveillance cameras
        anchor("cam_bad_vila", "camera", "Square cam", 118, -21, 9.0),
        anchor("cam_bad_mar", "camera", "Carrer del Mar cam", 99, 79, 8.0),
        anchor("cam_bad_prom", "camera", "Promenade cam", 128, 112, 8.0),
        anchor("cam_bad_pont", "camera", "Pier cam", 9.4, 122, 9.0),
        anchor("cam_bad_port", "camera", "Port cam", -52, 124, 8.0),
        anchor("flock_port", "flock", "Quay pigeons", -72, 131),
        # who is about
        anchor("crowd_ped_c_0", "crowd", "Rambla, west end", -50, 93.4),
        anchor("crowd_ped_c_1", "crowd", "Rambla, by the fàbrica", 12, 93.4),
        anchor("crowd_ped_d_0", "crowd", "Promenade, by the port", -48, 119.2),
        anchor("crowd_ped_d_1", "crowd", "Promenade, by the bars", 54, 119.2),
        anchor("crowd_ped_a_0", "crowd", "Rambla E", 109, 93),
        anchor("crowd_ped_a_1", "crowd", "Rambla W", 16, 93),
        anchor("crowd_ped_b_0", "crowd", "Promenade E", 208, 117.5),
        anchor("crowd_ped_b_1", "crowd", "Promenade W", 98, 117.5),
        anchor("crowd_ped_e_0", "crowd", "Side street, by the park", 182, 49.6),
        anchor("crowd_ped_e_1", "crowd", "Side street, by the Fàbrica", -28, 49.6),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, beach E", 136, 124.6, SAND_Y),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, beach W", 90, 124.6, SAND_Y),
    ]
    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    bounds = {"x0": -90, "x1": 220, "z0": -45, "z1": 206}
    return {
        "manifest": {
            "version": 2, "units": "meters", "worldBounds": bounds, "seaLevel": SEA_Y, "style": "badalona",
            "groundY": 0, "tracks": [], "districtRefs": [],
        },
        "swim": {"span": [PORT[1], SHORE_E], "zones": [list(z) for z in SWIM], "shore": SHORE, "far": SWIM_FAR,
                 "sand": SAND_Y, "level": SEA_Y},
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
