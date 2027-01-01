"""Generates data/layouts/sant_adria.json, the eleventh barri
(docs/specs/sant-adria.md).

Sant Adrià de Besòs, round the Three Chimneys (260 x 185 m, open south):
  - the avenue, under the flats
  - the closed power station: the switchyard, three round silos with their
    chimneys, an alley, and the long turbine hall between them and the sea
  - its forecourt, sprayed walls and waxed ledges, where the muralist works
  - the promenade, the beach and the sea, and the Besòs to the west
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import anchor, around, block, ground, layout, prop, row, swim, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "sant_adria.json"

Y = 0.15
SAND = 0.08
SEA = -1.3
WEST, EAST = -60, 200
BANK = 20  # the river's edge
AVENUE = (20, 40)
YARD = (40, 108)
PROM = (108, 116)
SHORE = 140
SWIM = (29, 198)  # x, the sea off the sand, clear of the river
HALL = ((56, 164), (82, 97))
SILOS = (70, 110, 150)
SILO_Z = 64
LANE = 47  # the walk through the switchyard
ALLEY = 79.2  # and behind the silos
WALL_Z = 99.4
LINE = 102.6  # the walk past the muralist

# The third walk's corners (backlog 61): the avenue, the sand and the river.
FAR_WALK = [(108, 30), (171, 30), (171, 47), (171, 102.6), (171, 112), (160, 126), (60, 126), (30, 122), (28, 112), (28, 60),
            (28, 32)]


def surfaces() -> list[dict]:
    return [
        ground("adr_avinguda", (BANK, EAST), AVENUE, Y),
        ground("adr_riba", (BANK, 34), (AVENUE[1], PROM[0]), Y),
        ground("adr_flats", (BANK, EAST), (6, AVENUE[0]), Y),
        *around("adr_yard", (34, EAST), YARD, Y, HALL),
        ground("adr_passeig", (BANK, EAST), PROM, Y),
        ground("adr_escullera", (BANK, 27), (PROM[1], SHORE), SAND),
        ground("beach_sand_adr", (27, EAST), (PROM[1], SHORE), SAND),
        ground("sea_water_med", (WEST, EAST), (SHORE, 185), SEA),
        ground("sea_water_besos", (WEST, BANK), (6, SHORE), SEA),
    ]


def parcels() -> list[dict]:
    return [
        block("works_hall", *HALL, Y, 6, "#98948a", "+z", "-z", "+x", "-x"),
        block("adr_gatehouse", (58, 66), (36.4, 42.4), Y, 1, "#a8512f", "+z", "-z", "+x", "-x"),
        block("adr_flats_w", (30, 74), (6, AVENUE[0]), Y, 7, "#c98f6a", "+z", "-x"),
        block("adr_flats_m", (82, 128), (6, AVENUE[0]), Y, 8, "#d8c3a0", "+z", "+x", "-x"),
        block("adr_flats_e", (136, EAST), (6, AVENUE[0]), Y, 7, "#b9785a", "+z", "-x"),
        block("adr_sheds", (188, EAST), (46, 102), Y, 2, "#a8674c", "-x", "+z", "-z"),
    ]


def barriers() -> list[dict]:
    fence = "works_fence"
    return [
        wall("river_rail", "guardrail", Y, Y + 0.95, (BANK + 0.1, 6), (BANK + 0.1, 60), (BANK + 0.1, SHORE)),
        wall("edge_e", "guardrail", Y, Y + 0.95, (EAST - 0.1, 20), (EAST - 0.1, 46)),
        wall("edge_e2", "guardrail", Y, Y + 0.95, (EAST - 0.1, 102), (EAST - 0.1, SHORE)),
        wall("shore_rope", "rope_rail", SAND, SAND + 0.6, (BANK, SHORE - 0.4), (SWIM[0], SHORE - 0.4)),
        # the yard's fence, its two blue gates standing open
        wall("fence_w", fence, Y, Y + 2.2, (36, 42), (42, 42)),
        wall("gate_w1", fence, Y, Y + 1.9, (42, 42), (45, 42)),
        wall("fence_m1", fence, Y, Y + 2.2, (66, 42), (112, 42)),
        wall("fence_m2", fence, Y, Y + 2.2, (112, 42), (163, 42)),
        wall("gate_e1", fence, Y, Y + 1.9, (163, 42), (166, 42)),
        wall("gate_e2", fence, Y, Y + 1.9, (176, 42), (179, 42)),
        wall("fence_e", fence, Y, Y + 2.2, (179, 42), (188, 42)),
        wall("fence_river", fence, Y, Y + 2.2, (36, 42), (36, 84)),
        # the wall she is painting, and those nobody was asked about
        wall("mural_live", "mural_wall", Y, Y + 3.2, (104, WALL_Z), (116, WALL_Z)),
        wall("mural_w", "mural_wall", Y, Y + 3.2, (62, WALL_Z), (74, WALL_Z)),
        wall("mural_e", "mural_wall", Y, Y + 3.2, (142, WALL_Z), (154, WALL_Z)),
        wall("sprayed_gate", "mural_wall", Y, Y + 2.8, (40.4, 48), (40.4, 53)),
        wall("sprayed_east", "mural_wall", Y, Y + 2.8, (178, 58), (178, 74)),
        wall("sprayed_yard", "mural_wall", Y, Y + 2.4, (124, 43.2), (138, 43.2)),
        # waxed ledges
        wall("ledge_1", "skate_ledge", Y, Y + 0.45, (78, 106.6), (85, 106.6)),
        wall("ledge_2", "skate_ledge", Y, Y + 0.45, (126, 106.6), (133, 106.6)),
        wall("ledge_3", "skate_ledge", Y, Y + 0.45, (180, 84), (180, 90)),
        # weeds where nobody has walked for years
        wall("weeds_1", "border", Y, Y + 0.45, (84, 43.2), (100, 43.2)),
        wall("weeds_2", "border", Y, Y + 0.45, (182, 76), (182, 82)),
        wall("weeds_3", "border", Y, Y + 0.45, (54, 84), (54, 95)),
        wall("weeds_4", "border", Y, Y + 0.45, (166, 84), (166, 95)),
        wall("riba_hedge_1", "hedge", Y, Y + 0.9, (33, 46), (33, 66)),
        wall("riba_hedge_2", "hedge", Y, Y + 0.9, (33, 74), (33, 100)),
        wall("volley_net", "garland", SAND + 2.2, SAND + 2.3, (120, 131), (132, 131)),
    ]


def props() -> list[dict]:
    out = [
        *[prop(f"works_silo_{n}", "works_silo", x, SILO_Z, Y) for n, x in enumerate(SILOS)],
        prop("oil_tank_1", "oil_tank", 42, 62, Y),
        prop("oil_tank_2", "oil_tank", 42, 76, Y),
        prop("muralist", "muralist", 110, WALL_Z + 1.05, Y),
        prop("paint_crate_1", "paint_crate", 106.6, WALL_Z + 0.55, Y),
        prop("paint_crate_2", "paint_crate", 113.2, WALL_Z + 0.55, Y),
        prop("adr_kiosk", "kiosk", 92, 36.4, Y),
        prop("adr_xiringuito", "kiosk", 60, 120.6, SAND),
        prop("adr_gate_bin", "bin", 43.4, 40.8, Y),
        prop("adr_prom_bin", "bin", 118, 115.2, Y),
        prop("adr_box", "container", 70, 38.6, Y),
        prop("adr_box_2", "container", 73, 38.6, Y),
        prop("adr_hydrant", "hydrant", 146, 38.8, Y),
        prop("adr_dock", "bike_dock", 124, 38.4, Y),
        prop("adr_lifeguard", "lifeguard_tower", 100, 132, SAND),
        prop("adr_shower", "beach_shower", 80, 118, SAND),
        prop("adr_finder", "viewfinder", 188, 114.6, Y),
        prop("adr_net_w", "lamppost", 120, 131, SAND, height=2.4),
        prop("adr_net_e", "lamppost", 132, 131, SAND, height=2.4),
        prop("adr_bed_gate", "flower_bed", 58, 33.4, Y),
        prop("adr_bed_prom", "flower_bed", 144, 114, Y),
        prop("adr_dig", "flower_bed", 48, 128.6, SAND),
        prop("adr_xc1", "cafe_chair", 66, 122.4, SAND),
        prop("adr_xc2", "cafe_chair", 71.4, 123, SAND),
        prop("adr_cup", "cup", 66.1, 121, SAND + 0.75),
        prop("adr_cone_1", "traffic_cone", 103, WALL_Z + 1.4, Y),
        prop("adr_cone_2", "traffic_cone", 117.4, WALL_Z + 1.6, Y),
        prop("adr_cardboard", "cardboard_box", 120.4, WALL_Z - 0.8, Y),
    ]
    out += row("adr_xt", "cafe_table", SAND, (66, 121), (70, 123))
    out += row("adr_plane", "tree", Y, *[(x, 23.2) for x in (34, 48, 62, 78, 94, 110, 126, 142, 158, 174, 190)])
    out += row("adr_plane_s", "tree", Y, *[(x, 38) for x in (82, 104, 132, 156, 184)])
    out += row("palm_adr", "tree", Y, *[(x, 109.4) for x in (52, 68, 84, 112, 128, 156, 184)])
    out += row("adr_agave", "agave", Y, (50.5, 62), (51, 70), (166, 62), (165, 70), (96.4, 57), (130, 57), (184, 60), (184, 94))
    out += row("adr_lamp", "lamppost", Y, (40, 26), (84, 26), (150, 26), (44, 90), (95, 52), (128, 100.4), (176, 94), (74, 115.2),
               (104, 115.2), (150, 115.2), (24, 90), (24, 50))
    out += row("adr_seat", "bench", Y, (90, 115), (130, 115), (164, 115), (44, 115), (116, 26.4))
    out += row("adr_seat_riba", "bench", Y, (23, 70), (23, 104), yaw=90)
    out += row("adr_skip", "container", Y, (54, 58), (166, 54), (184, 70))
    out += row("adr_mast", "lattice_mast", Y, (78, 43.8), (102, 43.8), (118, 43.8), (142, 43.8), (158, 45))
    out += row("parasol_adr", "parasol", SAND, (40, 135), (52, 137), (78, 134), (88, 137), (112, 136), (142, 134), (152, 137),
               (170, 133), (184, 136), (178, 122))
    return out


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 34, 31, Y),
        anchor("spawn_human", "start", "Start human", 36, 31, Y),
        *[anchor(f"route_{n}", "route", label, x, z, Y) for n, (label, x, z) in enumerate([
            ("The west gate", 50, 34), ("Into the switchyard", 50, LANE), ("Between two silos", 90, LANE), ("The alley", 90, ALLEY),
            ("Behind the last chimney", 170, ALLEY), ("The east corner", 170, LINE), ("Past the muralist", 110, LINE),
            ("Down to the river", 30, LINE), ("Where the river ends", 28, 129), ("Along the sea", 34, 112), ("The promenade", 104, 112),
        ])],
        anchor("spray_zone", "spray", "Where the paint lands", 110, LINE, Y),
        anchor("spray_can", "spray", "The muralist's can", 110, WALL_Z + 1.05, Y),
        anchor("flock_yard", "flock", "Yard pigeons", 130, 72.5, Y),
        anchor("flock_gate", "flock", "Avenue pigeons", 50, 27.6, Y),
        anchor("flock_beach", "flock", "Beach pigeons", 149, 117.8, SAND),
        anchor("place_xemeneies", "place", "Les Tres Xemeneies", 94, 50, Y),
        anchor("place_avinguda", "place", "Avinguda d'Eduard Maristany", 100, 30, Y),
        anchor("place_platja", "place", "Platja del Litoral", 110, 125, SAND),
        anchor("place_besos", "place", "El Besòs", 24, 107, Y),
        # Llista finds (docs/specs/llista.md)
        anchor("find_between", "poi", "Between two silos", 130, 74.8, Y),
        anchor("find_wall", "poi", "Behind the painted wall", 148, 98.2, Y),
        anchor("find_mouth", "poi", "Where the river ends", 23.4, 135, SAND),
        anchor("cam_adr_gate", "camera", "Gate cam", 46, 41, 7),
        anchor("cam_adr_yard", "camera", "Yard cam", 96, 52, 9),
        anchor("cam_adr_prom", "camera", "Promenade cam", 104, 116, 8),
        anchor("cam_adr_river", "camera", "River cam", 24, 60, 8),
        anchor("crowd_ped_a_0", "crowd", "Avenue W", 40, 28.6, Y),
        anchor("crowd_ped_a_1", "crowd", "Avenue E", 190, 28.6, Y),
        anchor("crowd_ped_b_0", "crowd", "Promenade W", 30, 113.4, Y),
        anchor("crowd_ped_b_1", "crowd", "Promenade E", 184, 113.4, Y),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, beach W", 70, 127.6, SAND),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, beach E", 118, 127.6, SAND),
    ]
    out += drawn_walk(out, FAR_WALK)
    return out + reverse_walk(out)


def build() -> dict:
    doc = layout("sant_adria", "Sant Adrià", "sant_adria", (WEST, EAST), (0, 185), {
        "surfaces": surfaces(), "parcels": parcels(), "barriers": barriers(), "props": props(), "anchors": anchors(),
    })
    doc["manifest"]["seaLevel"] = SEA
    doc["swim"] = swim((BANK, EAST), [SWIM], SHORE, SAND, SEA)
    return doc


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
