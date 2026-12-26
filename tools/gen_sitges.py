"""Generates data/layouts/sitges.json, the twelfth barri
(docs/specs/sitges.md).

Sitges, round the rock its church stands on (240 x 170 m, open south):
  - the white town in the west: a lane between two rows of houses
  - the Passeig de la Ribera along the Fragata beach, with its palms
  - the bend where the sea meets the promenade: the wave breaks here
  - the stairs up the rock, the church, the white palace behind it and the
    bulwark with its cannons over the sea
  - stairs down the other side to Sant Sebastia's little beach
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import PARAPET, anchor, around, block, ground, layout, level, prop, row, stairs, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "sitges.json"

Y = 0.15
SAND = 0.08
SEA = -1.3
BED = -2.2  # the foot of what stands in the sea
EAST = 240
STEPS = 34
TREAD = 0.34
T = level(Y, STEPS)  # the top of the rock
WALL_Z = 78  # the seawall, and the edge of the sand
SHORE = 98  # where the flat sand ends
ROCK_S = 92
FLIGHT = (48, 60)
UP = (134, 146)
DOWN = (202, 212)
WAVE = ((108, 115.5), (66.5, WALL_Z - 0.3))

# The third walk's corners (backlog 61): the sand, the lane, the bulwark.
FAR_WALK = [(12, 90), (60, 90), (64, 71), (64, 36.5), (126, 36.5), (126, 62), (140, 64), (140, 42), (152, 47), (153, 84),
            (166, 85)]


def surfaces() -> list[dict]:
    return [
        ground("sit_dibuix", (0, 104), (68.6, 72.6), Y),
        ground("sit_ribera", (0, 148), (FLIGHT[1], WALL_Z), Y),
        *around("sit_calcada", (0, 148), (56, FLIGHT[1]), Y, (UP, FLIGHT)),
        *around("sit_carrers", (0, 148), (14, 56), Y, (UP, (FLIGHT[0], 56)), ((130, 148), (14, FLIGHT[0]))),
        # what lies on the rock's own paving: the square before the church, the
        # way behind it, the middle of the bulwark
        ground("sit_placa", (132, 156), (22, 46), T),
        ground("sit_calma", (159, 185), (11.2, 24.9), T),
        ground("sit_jardi", (160, 194), (50, 84), T),
        ground("sit_dalt_1", (130, 214), (2, FLIGHT[0]), T),
        ground("sit_baluard", (148, 198), (FLIGHT[0], ROCK_S), T),
        stairs("sit_escales_w", UP, FLIGHT[1], FLIGHT[0], Y, STEPS, TREAD),
        stairs("sit_escales_e", DOWN, FLIGHT[1], FLIGHT[0], Y, STEPS, TREAD),
        *around("sit_sebastia", (198, EAST), (FLIGHT[0], 63), Y, (DOWN, FLIGHT)),
        ground("sit_carrer_e", (214, EAST), (14, FLIGHT[0]), Y),
        ground("beach_sand_fragata", (0, 100), (WALL_Z, SHORE), SAND),
        ground("beach_sand_sebastia", (198, EAST), (63, SHORE), SAND),
        ground("sea_water_med", (0, 100), (SHORE, 170), SEA),
        ground("sea_water_med_e", (198, EAST), (SHORE, 170), SEA),
        ground("sea_water_cove", (100, 198), (WALL_Z, 170), SEA),
    ]


def parcels() -> list[dict]:
    white, cream = "#f3f0e8", "#ece2cd"
    return [
        block("sit_a1", (18, 60), (40, 56), Y, 3, white, "+z", "-z", "+x", "-x"),
        block("sit_a2", (68, 122), (40, 56), Y, 3, cream, "+z", "-z", "+x", "-x"),
        block("sit_b1", (0, 44), (14, 33), Y, 3, cream, "+z"),
        block("sit_b2", (44, 88), (14, 33), Y, 3, white, "+z"),
        block("sit_b3", (88, 129.6), (14, 33), Y, 2, cream, "+z", "+x"),
        block("sit_w", (0, 6), (33, 56), Y, 3, white, "+x", "+z"),
        block("sit_dalt_w", (130, 159), (2, 14), T, 2, white, "+z"),
        block("sitges_maricel", (159, 185), (2, 11.2), T, 3.5, white, "+z"),
        block("sit_dalt_e", (185, 214), (2, 14), T, 2, cream, "+z"),
        block("sitges_church_w", (158, 186), (25, 43), T, 4, "#d9ad8a", "+z", "-z", "+x", "-x"),
        block("sitges_porch_w", (156.8, 158), (31.6, 36.8), T, 1.33, "#e9dfc9", "-x"),
        block("sit_e", (214.4, EAST), (14, 50), Y, 4, white, "+z"),
    ]


def flight_sides(sid: str, x: tuple) -> list[dict]:
    """A stair's two parapets, in four lengths that climb with it."""
    out = []
    run = (FLIGHT[1] - FLIGHT[0]) / 4
    for side, at in (("w", x[0] - 0.25), ("e", x[1] + 0.25)):
        for n in range(4):
            z1 = FLIGHT[1] - run * n
            top = Y + (T - Y) * (n + 1) / 4 + PARAPET
            out.append(wall(f"{sid}_{side}{n + 1}", "retaining_wall", Y, top, (at, z1), (at, z1 - run)))
    return out


def barriers() -> list[dict]:
    rock, top = "retaining_wall", T + PARAPET
    return [
        *flight_sides("flight_w", UP),
        *flight_sides("flight_e", DOWN),
        # the rock, walled all round
        wall("rock_w", rock, Y, top, (130, 14), (130, 48)),
        wall("rock_sw", rock, Y, top, (130, 48), (133.7, 48)),
        wall("rock_sm", rock, Y, top, (146.3, 48), (148, 48)),
        wall("bulwark_w", rock, BED, top, (148, 48), (148, ROCK_S)),
        wall("bulwark_s", rock, BED, top, (148, ROCK_S), (173, ROCK_S), (198, ROCK_S)),
        wall("bulwark_e", rock, BED, top, (198, ROCK_S), (198, 48)),
        wall("rock_se", rock, Y, top, (198, 48), (201.7, 48)),
        wall("rock_se2", rock, Y, top, (212.3, 48), (214, 48)),
        wall("rock_e", rock, Y, top, (214, 48), (214, 14)),
        # the seawall the wave clears, and the breakwaters
        wall("seawall", "canal_wall", BED, Y + 0.55, (102, WALL_Z), (125, WALL_Z), (147.7, WALL_Z)),
        wall("espigo_w", "breakwater", BED, 0.9, (101.6, WALL_Z - 0.4), (101.6, 114)),
        wall("espigo_e", "breakwater", BED, 0.9, (199.6, ROCK_S + 0.4), (199.6, 114)),
        wall("rock_foot", "breakwater", BED, -0.1, (150, 94.6), (197, 94.6)),
        # flowers under the palms
        *[wall(f"sit_flowers_{n}", "border", Y, Y + 0.45, (x - 2.6, 75.6), (x + 2.6, 75.6))
          for n, x in enumerate((14, 31, 54, 80), 1)],
        *[wall(f"sit_terrace_{n}", "hedge", Y, Y + 0.8, (x, 62.7), (x + 7, 62.7))
          for n, x in enumerate((17, 35, 71), 1)],
        wall("placa_flowers_1", "border", T, T + 0.45, (134.6, 24), (145, 24)),
        wall("placa_flowers_2", "border", T, T + 0.45, (133.2, 28), (133.2, 44)),
        wall("calma_flowers", "border", T, T + 0.45, (161, 24), (183, 24)),
        wall("jardi_flowers_1", "border", T, T + 0.45, (161, 51), (173, 51)),
        wall("jardi_flowers_2", "border", T, T + 0.45, (184, 51), (188, 51)),
        wall("jardi_hedge_1", "hedge", T, T + 0.8, (162, 58), (162, 74)),
        wall("jardi_flowers_3", "border", T, T + 0.45, (164, 62), (164, 72)),
        wall("dalt_hedge_e", "hedge", T, T + 0.8, (213, 18), (213, 40)),
        wall("dalt_flowers_e", "border", T, T + 0.45, (200, 17), (208, 17)),
        # the map's edges
        wall("edge_w", "balustrade", Y, Y + 0.95, (0.17, 56), (0.17, WALL_Z)),
        wall("edge_w2", "rope_rail", SAND, SAND + 0.6, (0.1, WALL_Z), (0.1, SHORE - 0.4)),
        wall("shore_w", "rope_rail", SAND, SAND + 0.6, (0, SHORE - 0.4), (50, SHORE - 0.4), (99.6, SHORE - 0.4)),
        wall("shore_e", "rope_rail", SAND, SAND + 0.6, (201.6, SHORE - 0.4), (EAST, SHORE - 0.4)),
        wall("edge_e", "rope_rail", SAND, SAND + 0.6, (EAST - 0.1, 50), (EAST - 0.1, SHORE - 0.4)),
    ]


def props() -> list[dict]:
    out = [
        prop("sit_bar", "kiosk", 74, 82, SAND),
        prop("sit_kiosk", "kiosk", 90, 59, Y),
        prop("sit_shower", "beach_shower", 44, 81, SAND),
        prop("sit_guard", "lifeguard_tower", 36, 92, SAND),
        prop("sit_shower_e", "beach_shower", 216, 65, SAND),
        prop("sit_finder", "viewfinder", 164, 90.4, T),
        prop("sit_finder_2", "viewfinder", 196.4, 76, T),
        prop("cannon_1", "cannon", 170, 89.2, T),
        prop("cannon_2", "cannon", 178, 89.2, T),
        prop("cannon_3", "cannon", 186, 89.2, T),
        prop("sit_dig", "flower_bed", 20, 92, SAND),
        prop("sit_bed_1", "flower_bed", 56, 61.6, Y),
        prop("sit_bed_2", "flower_bed", 176, 62, T),
        prop("sit_bed_3", "flower_bed", 176, 74, T),
        prop("easel_1", "easel", 157, 66, T),
        prop("easel_2", "easel", 157.6, 71, T, variant="boat"),
        prop("easel_3", "easel", 157, 76, T),
        prop("sit_stall", "spice_stall", 142, 27.4, T, variant="fruit"),
        prop("sit_stall_2", "spice_stall", 201, 21, T, variant="bakery"),
        prop("sit_bin", "bin", 110, 58.4, Y),
        prop("sit_bin_2", "bin", 157, 47, T),
        prop("sit_hydrant", "hydrant", 66.5, 57.5, Y),
        prop("sit_dock", "bike_dock", 105, 58.6, Y),
        prop("sit_cone_1", "traffic_cone", 106.6, 65.6, Y),
        prop("sit_cone_2", "traffic_cone", 118.4, 65.6, Y),
        prop("sit_cup", "cup", 77.1, 84.4, SAND + 0.75),
    ]
    out += row("palm_sit", "tree", Y, *[(x, 75.4) for x in (8, 20, 36, 48, 60, 74, 86, 98)], (128, 75.4), (142, 75.4))
    out += row("palm_dalt", "tree", T, (170, 56), (187, 56), (170, 72), (187, 70))
    out += row("palm_e", "tree", Y, (220, 57.8), (232, 57.8))
    out += row("sit_agave", "agave", Y, (131.6, 50.4), (132, 53.4), (131.4, 56.4), (147, 52), (147, 56))
    out += row("sit_lamp", "lamppost", Y, (14, 66.5), (30, 66.5), (54, 66.5), (80, 66.5), (98, 63.4), (126, 63.4), (32, 38.6),
               (90, 38.6), (218, 53))
    out += row("dalt_lamp", "lamppost", T, (138, 30), (156, 60), (170, 64), (196, 84), (188.4, 30), (170, 23.2))
    out += row("sitges_column", "old_column", T, *[(x, 13.66) for x in (159.5, 163.7, 167.9, 172, 176.1, 180.3, 184.5)])
    out += row("sit_seat", "bench", Y, (25, 76.8), (42, 76.8), (67, 76.8), (92, 76.8), (135, 77.4))
    out += row("dalt_seat", "bench", T, (187, 64), (187, 76), (157, 91.4), (142, 20))
    # the bars' terraces between the road and the walk
    spots = [(x, z) for x in (18.4, 21.4, 36.4, 39.4, 72.4, 75.4, 46.4, 82.4) for z in (60.9,)]
    out += row("ribera_table", "cafe_table", Y, *spots)
    out += row("ribera_chair", "cafe_chair", Y, *[(x + 0.7, z + 0.1) for x, z in spots], *[(x - 0.7, z) for x, z in spots])
    out += row("ribera_parasol", "parasol", Y, *[(x + 1.5, z + 0.8) for x, z in spots[::2]])
    out += row("placa_tree", "tree", T, (136, 31), (136, 39), (198.6, 24), (206, 24), variant="pine")
    out += row("sit_table", "cafe_table", SAND, (77, 84.4), (82, 86), (78, 88))
    out += row("sit_chair", "cafe_chair", SAND, (78, 85.4), (83, 87), (79, 89.2), (81, 85))
    out += row("sit_pot", "flower_pot", Y, (19, 39.4), (50, 33.8), (59, 39.4), (69.4, 39.4), (104, 33.8), (120, 39.4))
    out += row("dalt_pot", "flower_pot", T, (133, 14.8), (157, 14.8), (187, 14.8), (212, 14.8))
    out += row("parasol_sit", "parasol", SAND, (8, 88), (14, 84), (26, 93), (48, 92), (54, 85), (66, 92), (88, 90), (94, 84),
               (222, 82), (230, 78), (234, 88), (214, 88), (206, 76), (228, 70), (236, 70), (208, 90), (4, 93), (34, 84), (40, 89),
               (72, 93), (80, 93))
    return out


def anchors() -> list[dict]:
    line = 70.6  # the walk along the promenade
    out = [
        anchor("spawn_dog", "start", "Start dog", 10, line, Y),
        anchor("spawn_human", "start", "Start human", 12, line, Y),
        *[anchor(f"route_{n}", "route", label, x, z, y) for n, (label, x, z, y) in enumerate([
            ("Along the palms", 58, line, Y), ("Before the wave", 104, line, Y), ("Past the wave", 121, line, Y),
            ("The foot of the stairs", 140, 64, Y), ("Up to Sant Bartomeu", 140, 42, T), ("The church door", 151, 38, T),
            ("Round the front", 151, 20, T), ("The quiet corner", 172, 19, T), ("Behind the church", 193, 20, T),
            ("The bulwark", 193, 78, T), ("Over the sea", 174, 84, T), ("Between the palms", 180, 54, T),
            ("Back along the church", 193, 46.5, T), ("The other stairs", 207, 42, T), ("Down to Sant Sebastia", 207, 64.5, SAND),
            ("On the little beach", 224, 72, SAND),
        ])],
        anchor("wave_wall", "wave", "Where the wave comes over", WAVE[0][0], WAVE[1][1], Y),
        anchor("wave_reach", "wave", "As far as it washes", WAVE[0][1], WAVE[1][0], Y),
        anchor("flock_palms", "flock", "Promenade pigeons", 62, 64.4, Y),
        anchor("flock_church", "flock", "Church pigeons", 145, 34, T),
        anchor("flock_bulwark", "flock", "Bulwark pigeons", 166, 78, T),
        anchor("place_ribera", "place", "Passeig de la Ribera", 50, 68, Y),
        anchor("place_church", "place", "Sant Bartomeu i Santa Tecla", 148, 38, T),
        anchor("place_racco", "place", "El Racó de la Calma", 172, 20, T),
        anchor("place_baluard", "place", "El Baluard", 178, 82, T),
        anchor("place_sebastia", "place", "Platja de Sant Sebastià", 222, 74, SAND),
        # Llista finds (docs/specs/llista.md)
        anchor("find_porch", "poi", "Under the old columns", 174, 12.4, T),
        anchor("find_behind", "poi", "Behind the church", 187.6, 40, T),
        anchor("find_corner", "poi", "The dry corner", 146.6, 62.4, Y),
        anchor("cam_sit_ribera", "camera", "Promenade cam", 70, 76, 9),
        anchor("cam_sit_wave", "camera", "Wave cam", 124, 70, 8),
        anchor("cam_sit_dalt", "camera", "Church cam", 148, 50, 14),
        anchor("cam_sit_e", "camera", "Little beach cam", 220, 80, 9),
        anchor("crowd_ped_a_0", "crowd", "Promenade W", 6, 64.8, Y),
        anchor("crowd_ped_a_1", "crowd", "Promenade E", 96, 64.8, Y),
        anchor("crowd_ped_b_0", "crowd", "The lane W", 10, 35.4, Y),
        anchor("crowd_ped_b_1", "crowd", "The lane E", 126, 35.4, Y),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, beach W", 10, 95.4, SAND),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, beach E", 70, 95.4, SAND),
    ]
    far = drawn_walk(out, FAR_WALK)
    for corner in far:
        on_rock = corner["x"] > 130 and corner["z"] < FLIGHT[0] or corner["x"] > 148
        corner["y"] = T if on_rock else SAND if corner["z"] > WALL_Z else Y
    return out + far + reverse_walk(out)


def build() -> dict:
    doc = layout("sitges", "Sitges", "sitges", (0, EAST), (2, 170), {
        "surfaces": surfaces(), "parcels": parcels(), "barriers": barriers(), "props": props(), "anchors": anchors(),
    })
    doc["manifest"]["seaLevel"] = SEA
    return doc


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
