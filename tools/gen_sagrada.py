"""Generates data/layouts/sagrada_familia.json, the fifth barri
(docs/specs/sagrada-familia.md).

The Sagrada Família and the blocks round it (220 x 178 m, open south):
  - the basilica in three parts, its crossing, its apse and its nave
  - a street on each of its four sides, with plane trees along them
  - a park either side with its pond: Gaudí's under the Nativity to the west
  - the Eixample's blocks to the north, the west and the east
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import anchor, around, block, ground, layout, prop, row, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "sagrada_familia.json"

Y = 0.15  # the ground, all of it
WEST, EAST, NORTH, SOUTH = -20, 200, -28, 150
MID = 90  # the church's axis: east of it mirrors west of it
POND = ((26, 48), (66, 92))

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [(100, 120), (150, 126), (30, 126), (57, 93), (64, 90), (95, 83), (100, 80)]


def across(*spots: tuple) -> list[tuple]:
    """Each spot, and the one facing it on the church's other side."""
    return [*spots, *[(2 * MID - x, z) for x, z in spots]]


def facing(x: tuple) -> tuple:
    return (2 * MID - x[1], 2 * MID - x[0])


def surfaces() -> list[dict]:
    out = [
        # lawns and the ponds' rims first: they are laid over the parks
        ground("sea_water_gaudi", *POND, Y + 0.3),
        ground("sea_water_sf", facing(POND[0]), POND[1], Y + 0.3),
    ]
    lawns = [((23, 49), (18, 45)), ((11, 15.5), (16, 108)), ((27, 41), (95, 99))]
    for n, (x, z) in enumerate(lawns, 1):
        out += [ground(f"sf_lawn_{n}", x, z, Y), ground(f"sf_lawn_{n + len(lawns)}", facing(x), z, Y)]
    out += [
        *around("sf_park_w", (10, 50), (12, 112), Y, POND),
        *around("sf_park_e", (130, 170), (12, 112), Y, (facing(POND[0]), POND[1])),
        ground("sf_precinct", (64, 116), (12, 112), Y),
        ground("sf_provenca", (WEST, EAST), (-6, 12), Y),
        ground("sf_mallorca", (WEST, EAST), (112, 134), Y),
        ground("sf_marina", (50, 64), (12, 112), Y),
        ground("sf_sardenya", (116, 130), (12, 112), Y),
        ground("sf_lepant", (0, 10), (12, 112), Y),
        ground("sf_sicilia", (170, 180), (12, 112), Y),
        ground("sf_yard_w", (WEST, 0), (12, 112), Y),
        ground("sf_yard_e", (180, EAST), (12, 112), Y),
        ground("sf_yard_n", (WEST, EAST), (NORTH, -6), Y),
        ground("sf_yard_s", (WEST, EAST), (134, SOUTH - 2), Y),
    ]
    return out


def barriers() -> list[dict]:
    out = []
    z0, z1 = POND[1]
    for side, (x0, x1) in (("w", POND[0]), ("e", facing(POND[0]))):
        for edge, a, b in [("n", (x0, z0), (x1, z0)), ("s", (x0, z1), (x1, z1)), ("w", (x0, z0), (x0, z1)),
                           ("e", (x1, z0), (x1, z1))]:
            out.append(wall(f"pond_{side}_{edge}", "basin_rim", Y, Y + 0.55, a, b))
    lines = {
        "hedge": (1.0, [((24, 19), (34, 19)), ((38, 19), (48.5, 19)), ((48.5, 21), (48.5, 43)), ((12, 18), (12, 60)),
                        ((12, 64), (12, 106)), ((24, 108.5), (36, 108.5))]),
        "border": (0.45, [((26, 23), (34, 23)), ((38, 23), (46, 23)), ((25, 28), (25, 40)), ((23.4, 70), (23.4, 77)),
                          ((23.4, 83.5), (23.4, 90)), ((29, 97), (39, 97)), ((14.4, 20), (14.4, 56)),
                          ((30, 63.6), (44, 63.6))]),
    }
    for kind, (tall, walls) in lines.items():
        for k, (a, b) in enumerate(walls, 1):
            out.append(wall(f"sf_{kind}_w{k}", kind, Y, Y + tall, a, b))
            out.append(wall(f"sf_{kind}_e{k}", kind, Y, Y + tall, *[(2 * MID - x, z) for x, z in (a, b)]))
    return out


def props() -> list[dict]:
    out = [
        # where the walks call
        prop("sf_tree_w1", "tree", 36, 32, Y),
        prop("sf_tree_w2", "tree", 62.6, 78, Y),
        prop("sf_tree_w3", "tree", 40, 110.4, Y),
        prop("sf_tree_e1", "tree", 144, 32, Y),
        prop("sf_tree_e2", "tree", 117.4, 78, Y),
        prop("sf_tree_e3", "tree", 140, 110.4, Y),
        prop("sf_lamp_sw", "lamppost", 74, 84.5, Y, height=5.6),
        prop("sf_lamp_se", "lamppost", 106, 84.5, Y, height=5.6),
        prop("sf_lamp_s", "lamppost", 90, 113.6, Y, height=5.8),
        prop("sf_souvenir_kiosk", "kiosk", 84, 95.4, Y),
        prop("sf_bed_gaudi", "flower_bed", 47, 98, Y),
        prop("sf_bed_east", "flower_bed", 133, 98, Y),
        prop("sf_bench_1", "bench", 72, 104, Y),
        prop("sf_bench_2", "bench", 108, 104, Y),
        prop("sf_bench_last", "bench", 146, 107.4, Y),
        prop("sf_bin_1", "bin", 64.6, 62, Y),
        prop("sf_cafe_t1", "cafe_table", 76, 114, Y),
        prop("sf_cafe_t2", "cafe_table", 82, 114, Y),
        prop("sf_cafe_c1", "cafe_chair", 76, 115.3, Y),
        prop("sf_cup_1", "cup", 76.1, 114, Y + 0.75),
        prop("sf_sweets", "candy_cart", 104, 97, Y),
        prop("sf_bikes", "bike_dock", 150, 130.8, Y),
        prop("sf_news", "kiosk", 24, 130.6, Y, yaw=180),
        prop("sf_bin_2", "bin", 116.6, 104, Y),
    ]
    out += row("sf_terrace", "cafe_table", Y, (70, 114), (98, 114), (104, 114))
    # plane trees down every street
    out += row("sf_plane_marina", "tree", Y, *across((52, 16), (52, 28), (52, 40), (63, 22), (63, 31), (52, 70), (52, 86)))
    out += row("sf_plane_provenca", "tree", Y, *[(x, -3.4) for x in (-12, 4, 18, 32, 46, 70, 82, 98, 110, 134, 148, 162, 176, 192)])
    out += row("sf_plane_mallorca", "tree", Y, *[(x, 132) for x in (-12, 4, 36, 50, 66, 80, 100, 114, 130, 164, 178, 192)])
    out += row("sf_plane_lepant", "tree", Y, *across((8.6, 24), (8.6, 40), (8.6, 56), (8.6, 72), (8.6, 88), (8.6, 104)))
    # the parks: tall planes on the lawns, somewhere to sit by the water
    out += row("sf_plane_park", "tree", Y, *across((29, 34), (43, 28), (43, 39), (30, 25.5), (14, 30), (14, 48), (14, 72),
                                                   (14, 94), (33, 97), (25, 110.2)))
    out += row("sf_seat", "bench", Y, *across((31, 64.9), (43, 64.9), (32, 47), (42, 47), (33, 94)))
    out += row("sf_lamp", "lamppost", Y, *across((22, 62.5), (49, 62), (22, 94.5), (49.3, 94), (52, 6), (64.4, 100),
                                                 (30, 10.8), (30, 113.4), (56, 132)))
    out += row("sf_bollard", "bollard", Y, *across((65, 14), (65, 18), (65, 26), (65, 66), (65, 70), (65, 74)))
    out += row("sf_pot", "flower_pot", Y, *across((68.5, 111.4), (79, 111.4)))
    out += row("sf_agave", "agave", Y, *across((40, 35), (27, 43), (14, 62)))
    out += row("sf_view", "viewfinder", Y, *across((49.2, 80), (49.2, 72)))
    return out


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 86, 100, Y),
        anchor("spawn_human", "start", "Start human", 88, 100, Y),
        # round Gaudí's park, the church and the other park
        anchor("route_0", "route", "Gaudí south", 64, 106, Y),
        anchor("route_1", "route", "Gaudí west", 18, 101, Y),
        anchor("route_2", "route", "Gaudí north", 18, 60, Y),
        anchor("route_3", "route", "Under the Nativity", 58, 49, Y),
        anchor("route_4", "route", "Provença, west", 58, 5, Y),
        anchor("route_5", "route", "Provença, east", 121, 5, Y),
        anchor("route_6", "route", "Under the Passion", 121, 49, Y),
        anchor("route_7", "route", "East park, north", 160.5, 60, Y),
        anchor("route_8", "route", "East park, south", 160.5, 101, Y),
        anchor("route_9", "route", "Return south", 113, 108, Y),
        anchor("flock_glory", "flock", "Glory front pigeons", 96, 90, Y),
        anchor("flock_mallorca", "flock", "Mallorca pigeons", 96, 118, Y),
        anchor("flock_nativity", "flock", "Nativity pigeons", 58, 62, Y),
        anchor("place_basilica", "place", "Sagrada Família", 90, 46, Y),
        anchor("place_gaudi", "place", "Plaça de Gaudí", 37, 79, Y),
        anchor("place_sf_park", "place", "Plaça de la Sagrada Família", 143, 79, Y),
        anchor("place_mallorca", "place", "Carrer de Mallorca", 90, 124, Y),
        anchor("place_provenca", "place", "Carrer de Provença", 90, 3, Y),
        # Llista finds (docs/specs/llista.md): off the route, in reach of the leash
        anchor("find_pond_bank", "poi", "West bank of the pond", 22.6, 80.2, Y),
        anchor("find_nativity_steps", "poi", "Steps by the west facade", 63.8, 46, Y),
        anchor("find_mallorca_bench", "poi", "Last bench on Mallorca", 146, 105.8, Y),
        anchor("cam_sf_s", "camera", "Mallorca cam", 90, 128, 10),
        anchor("cam_sf_w", "camera", "Gaudí pond cam", 20, 80, 9),
        anchor("cam_sf_e", "camera", "East pond cam", 160, 80, 9),
        anchor("cam_sf_n", "camera", "Provença cam", 90, -4, 9.5),
        anchor("crowd_ped_a_0", "crowd", "Tourists west", 66, 80, Y),
        anchor("crowd_ped_a_1", "crowd", "Tourists east", 114, 80, Y),
        anchor("crowd_ped_b_0", "crowd", "Mallorca crowd W", 48, 118, Y),
        anchor("crowd_ped_b_1", "crowd", "Mallorca crowd E", 132, 118, Y),
        anchor("crowd_walker_a_0", "crowd", "Provença dog walker W", 40, 8, Y),
        anchor("crowd_walker_a_1", "crowd", "Provença dog walker E", 140, 8, Y),
        # Human Look-Up musicians
        anchor("musician_gaudi", "musician", "Gaudí park busker", 62, 104, Y),
        anchor("musician_sagrada", "musician", "Sagrada park busker", 152, 98, Y),
        # Floating L-E-A-S-H letters along the south, west, and east park loop
        anchor("letter_l", "letter", "L", 64, 106, Y),
        anchor("letter_e", "letter", "E", 18, 101, Y),
        anchor("letter_a", "letter", "A", 18, 60, Y),
        anchor("letter_s", "letter", "S", 113, 108, Y),
        anchor("letter_h", "letter", "H", 160.5, 101, Y),
        # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
        anchor("pest_gaudi_pickpocket", "pickpocket", "Pickpocket by Plaça de Gaudí", 66, 102, Y),
        anchor("pest_east_pickpocket", "pickpocket", "Pickpocket in the east park", 157.5, 60, Y),
        anchor("pest_pond_dog", "pest_dog", "Unfriendly dog by Gaudí pond", 21, 60, Y),
        anchor("pest_provenca_dog", "pest_dog", "Unfriendly dog on Provença", 125, 7, Y),
    ]
    out += drawn_walk(out, FAR_WALK)
    return out + reverse_walk(out, home=False)


def build() -> dict:
    parcels = [
        block("basilica_temple", (66, 114), (34, 58), Y, 7, "#d8be98", "+z", "-z", "+x", "-x"),
        block("basilica_apse", (78, 102), (14, 34), Y, 7, "#d8be98", "-z", "+x", "-x"),
        block("basilica_nave", (78, 102), (58, 74), Y, 7, "#d8be98", "+z", "+x", "-x"),
        block("sf_block_nw", (WEST, 48), (NORTH, -6), Y, 5, "#dfc39c", "+z"),
        block("sf_block_n", (65, 115), (NORTH, -6), Y, 5, "#e6cdb6", "+z"),
        block("sf_block_ne", (132, EAST), (NORTH, -6), Y, 5, "#d4b496", "+z"),
        block("sf_block_w1", (WEST, 0), (14, 60), Y, 5, "#cfa88a", "+x"),
        block("sf_block_w2", (WEST, 0), (64, 110), Y, 4, "#e0c3a3", "+x"),
        block("sf_block_e1", (180, EAST), (14, 60), Y, 5, "#dcc0a0", "-x"),
        block("sf_block_e2", (180, EAST), (64, 110), Y, 4, "#d4ae8a", "-x"),
    ]
    return layout("sagrada_familia", "Sagrada Família", "sagrada_familia", (WEST, EAST), (NORTH, SOUTH), {
        "surfaces": surfaces(), "parcels": parcels, "barriers": barriers(), "props": props(), "anchors": anchors(),
    })


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
