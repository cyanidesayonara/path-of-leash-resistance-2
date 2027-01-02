"""Generates data/layouts/poblenou.json, the sixteenth barri
(docs/specs/poblenou.md).

Poblenou from north to south (160 x 300 m, open to the sea):
  - Els Encants, stalls and rugs under a high roof of folded mirror, the
    chair seller's tower, and east of it the round glass tower
  - the Rambla del Poblenou all the way down the middle, under plane trees
  - the Superilla across it: a street of picnic tables and table tennis
  - the old mill, brick round a yard with its chimney
  - the promenade, the Bogatell beach and the breakwater
and a long street down either side of it all.
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import anchor, block, ground, layout, prop, row, swim, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "poblenou.json"

Y, SAND_Y, SEA_Y = 0.15, 0.08, -1.3
BED = -2.2  # the foot of the groynes
W, E = (14, 24), (136, 146)  # the two long streets
MARKET = ((24, 104), (14, 58))
TOWER = ((104, 136), (14, 58))  # the ground round the glass tower
ROOF_Y = 11.0
AVENUE = (58, 68)
RAMBLA = (70, 94)
SUPER = (102, 116)
YARD = ((38, 58), (128, 150))
GATE = (134, 142)  # the ways into the mill's yard, west and east
PASSAGE = (48, 54)  # and out of it, south
TAULAT = (164, 174)
PROM = (208, 220)
SAND = (220, 236)
SEAWARD = 300  # z, as far as there is sea
GROYNES = (56, 118)  # x, Bogatell's two arms of rock
SWIM = [(2, 53), (59, 115), (121, 158)]  # x, the sea between them
CHAIRS = (62.0, 47.0)

# The third walk's corners (backlog 61): the long streets and the mill's yard.
FAR_WALK = [(62, 36), (66, 47), (66, 62), (19, 63), (19, 109), (19, 138), (48, 138), (64, 138), (82, 138), (82, 169), (141, 169),
            (141, 214), (100, 214)]


def surfaces() -> list[dict]:
    out = [
        ground("pob_encants", *MARKET, Y),
        ground("pob_torre_placa", *TOWER, Y),
        ground("pob_avinguda", (W[0], E[1]), AVENUE, Y),
        ground("rambla_poblenou", RAMBLA, (AVENUE[1], PROM[0]), Y),
        ground("pob_super_w", (W[1], RAMBLA[0]), SUPER, Y),
        ground("pob_super_e", (RAMBLA[1], E[0]), SUPER, Y),
        ground("pob_pati", *YARD, Y),
        ground("pob_pas_w", (W[1], YARD[0][0]), GATE, Y),
        ground("pob_pas_e", (YARD[0][1], RAMBLA[0]), GATE, Y),
        ground("pob_pas_s", PASSAGE, (YARD[1][1], TAULAT[0]), Y),
        ground("pob_taulat_w", (W[1], RAMBLA[0]), TAULAT, Y),
        ground("pob_taulat_e", (RAMBLA[1], E[0]), TAULAT, Y),
        ground("pob_passeig", (4, 156), PROM, Y),
        ground("beach_sand_main", (0, 160), SAND, SAND_Y),
        ground("sea_water_med", (0, 160), (SAND[1], SEAWARD), SEA_Y),
        ground("pob_roof", (30, 98), (17, 55), ROOF_Y, deck=True),
    ]
    for n, x in (("costa_w", W), ("costa_e", E)):
        out += [ground(f"pob_{n}_1", x, (14, AVENUE[0]), Y), ground(f"pob_{n}_2", x, (AVENUE[1], PROM[0]), Y)]
    return out


def parcels() -> list[dict]:
    brick = "#a65f45"
    return [
        block("pob_n_w", (14, 80), (2, 14), Y, 5, "#c9b193", "+z"),
        block("pob_n_e", (80, 146), (2, 14), Y, 6, "#b9a894", "+z"),
        block("pob_w_1", (2, W[0]), (14, 116), Y, 5, "#c7a17e", "+x"),
        block("pob_w_2", (2, W[0]), (116, 208), Y, 4, "#b98b6e", "+x", "+z"),
        block("pob_e_1", (E[1], 158), (14, 116), Y, 6, "#bfae99", "-x"),
        block("pob_e_2", (E[1], 158), (116, 208), Y, 4, "#cfae86", "-x", "+z"),
        # between the market and the Superilla
        block("pob_nau", (W[1], RAMBLA[0]), (AVENUE[1], SUPER[0]), Y, 4, brick, "+z", "-z", "+x", "-x"),
        block("pob_e_mid_1", (RAMBLA[1], 116), (AVENUE[1], SUPER[0]), Y, 5, "#c8b08f", "+z", "-z", "+x", "-x"),
        block("pob_e_mid_2", (116, E[0]), (AVENUE[1], SUPER[0]), Y, 6, "#8fa0a6", "+z", "-z", "+x", "-x"),
        # the mill round its yard
        block("pob_mill_n", (W[1], RAMBLA[0]), (SUPER[1], YARD[1][0]), Y, 3, brick, "+z", "-z", "+x", "-x"),
        block("pob_mill_nw", (W[1], YARD[0][0]), (YARD[1][0], GATE[0]), Y, 3, brick, "+z", "+x", "-x"),
        block("pob_mill_sw", (W[1], YARD[0][0]), (GATE[1], YARD[1][1]), Y, 3, brick, "-z", "+x", "-x"),
        block("pob_mill_ne", (YARD[0][1], RAMBLA[0]), (YARD[1][0], GATE[0]), Y, 3, brick, "+z", "+x", "-x"),
        block("pob_mill_se", (YARD[0][1], RAMBLA[0]), (GATE[1], YARD[1][1]), Y, 3, brick, "-z", "+x", "-x"),
        block("pob_mill_s_w", (W[1], PASSAGE[0]), (YARD[1][1], TAULAT[0]), Y, 3, brick, "+z", "-z", "+x", "-x"),
        block("pob_mill_s_e", (PASSAGE[1], RAMBLA[0]), (YARD[1][1], TAULAT[0]), Y, 3, brick, "+z", "-z", "+x", "-x"),
        block("pob_e_mid_3", (RAMBLA[1], E[0]), (SUPER[1], 132), Y, 4, "#d0a983", "+z", "-z", "+x", "-x"),
        block("pob_casino", (RAMBLA[1], 112), (132, 150), Y, 4, "#d8c39c", "+z", "-z", "+x", "-x"),
        block("pob_e_mid_4", (112, E[0]), (132, 150), Y, 5, "#b98a6c", "+z", "-z", "+x", "-x"),
        block("pob_e_mid_5", (RAMBLA[1], E[0]), (150, TAULAT[0]), Y, 4, "#dcc6a4", "+z", "-z", "+x", "-x"),
        # the fishermen's end
        block("pob_s_w", (W[1], RAMBLA[0]), (TAULAT[1], PROM[0]), Y, 3, "#d6b48c", "+z", "-z", "+x", "-x"),
        block("pob_s_e", (RAMBLA[1], E[0]), (TAULAT[1], PROM[0]), Y, 4, "#c99d7a", "+z", "-z", "+x", "-x"),
    ]


def barriers() -> list[dict]:
    return [
        *[wall(f"pob_sea_{side}", "breakwater", BED, SAND_Y + 0.9, (x, SAND[1] - 6), (x, SAND[1] + 22)) for side, x in zip("we", GROYNES)],
        wall("pob_hedge_w", "border", Y, Y + 0.45, (30, 105.4), (40, 105.4)),
        wall("pob_hedge_e", "border", Y, Y + 0.45, (118, 112.6), (128, 112.6)),
    ]


def market() -> list[dict]:
    """The poles that hold the mirror, the stalls under it and the chairs."""
    poles = [(x, z) for x in (33, 54.5, 75.5, 95) for z in (20, 52)]
    out = row("pob_pole", "market_pole", Y, *poles)
    out += [
        prop("pob_chairs", "chair_tower", *CHAIRS, Y),
        prop("pob_stall_1", "spice_stall", 40, 25, Y, variant="fruit"),
        prop("pob_stall_2", "spice_stall", 47, 25, Y, variant="tea"),
        prop("pob_stall_3", "spice_stall", 86, 27, Y, variant="spices"),
        prop("pob_stall_4", "spice_stall", 86, 46, Y, variant="bakery"),
        prop("pob_stall_5", "spice_stall", 54, 25, Y, variant="spices"),
        prop("pob_stall_6", "spice_stall", 61, 25, Y, variant="bakery"),
        prop("pob_stall_7", "spice_stall", 79, 24, Y, variant="fruit"),
        prop("pob_stall_8", "spice_stall", 42, 53, Y, variant="tea", yaw=180),
        prop("pob_stall_9", "spice_stall", 49, 53, Y, variant="fruit", yaw=180),
        prop("pob_stall_10", "spice_stall", 82, 53, Y, variant="spices", yaw=180),
        prop("pob_stall_11", "spice_stall", 89, 53, Y, variant="tea", yaw=180),
        prop("pob_sofa_1", "old_sofa", 67.4, 24, Y),
        prop("pob_sofa_2", "old_sofa", 58.4, 41, Y, yaw=90),
        prop("pob_easel", "easel", 73, 40.6, Y),
        prop("pob_paint", "paint_crate", 45, 47.4, Y),
        prop("pob_postcards", "postcards", 80, 33.6, Y),
        prop("pob_column", "old_column", 41.6, 32.4, Y),
        prop("pob_cup", "cup", 58.2, 50.4, Y),
        prop("pob_bottle", "bottle", 66.8, 26.6, Y),
        prop("pob_market_pot", "flower_pot", 82.6, 48, Y),
    ]
    out += row("pob_crates", "crates", Y, (43.6, 25.4), (82.4, 27.4), (89.8, 45.6), (38, 44))
    out += row("pob_box", "cardboard_box", Y, (48.8, 48.4), (70.6, 24.4), (77.4, 43), (58, 44.2))
    out += row("pob_loose_chair", "cafe_chair", Y, (59, 47.6), (58.2, 45), (59.6, 43.4), (60, 50.6))
    return out


def props() -> list[dict]:
    out = market()
    out += [
        prop("pob_torre", "glass_tower", 121, 34, Y),
        prop("pob_xemeneia", "mill_chimney", 41.5, 147, Y),
        prop("pob_kiosk", "kiosk", 89, 90, Y),
        prop("pob_orxata", "candy_cart", 88.6, 184, Y),
        prop("pob_font", "fountain", 88.6, 109, Y),
        prop("pob_hydrant", "hydrant", 26, 166, Y),
        prop("pob_dock", "bike_dock", 104, 64.6, Y),
        prop("pob_guard", "lifeguard_tower", 48, 229, SAND_Y),
        prop("pob_yard_skip", "container", 40, 131, Y),
        prop("pob_cone", "traffic_cone", 33, 113.6, Y),
    ]
    # the walk down the middle of the Rambla, trees either side of it
    out += row("pob_plane", "tree", Y, *[(x, z) for z in (73, 82, 91, 123, 132, 151, 178, 187, 196) for x in (75.6, 88.4)
                                         if (x, z) not in ((88.4, 91), (88.4, 187))], height=9.0)
    out += row("pob_seat_w", "bench", Y, *[(77.4, z) for z in (77.4, 86.6, 127.6, 146, 182.4, 191.6)], yaw=90)
    out += row("pob_seat_e", "bench", Y, *[(86.6, z) for z in (77.4, 127.6, 146, 191.6)], yaw=-90)
    out += row("pob_lamp", "lamppost", Y, (72, 97), (92, 97), (72, 121), (92, 121), (72, 157), (92, 157), (72, 203), (92, 203),
               (40, 66), (116, 66), (22.4, 84), (137.6, 84), (22.4, 124), (137.6, 124), (22.4, 186), (137.6, 186),
               (46, 172), (118, 172), (98.6, 40), (28, 56))
    out += row("pob_prom_lamp", "lamppost", Y, *[(x, 218.6) for x in (12, 36, 60, 104, 128, 150)])
    # the Superilla
    out += row("pob_picnic", "picnic_table", Y, (47, 107), (63, 112.6), (100, 107), (112, 111.6))
    out += row("pob_ping", "ping_pong", Y, (55, 111.6), (106.6, 106))
    out += row("pob_super_tree", "tree", Y, (35, 112.4), (58.6, 105), (117, 105), (130, 107.4))
    out += row("pob_super_pot", "planter", Y, (68.6, 104.4), (68.6, 113.6), (95.4, 104.4), (95.4, 113.6))
    # the horchata counter's tables
    out += row("pob_table", "cafe_table", Y, (90.6, 180.4), (91.4, 187.4), (90.4, 190.4))
    out += row("pob_chair", "cafe_chair", Y, (89.75, 180.4), (91.45, 180.4), (90.55, 187.4), (92.25, 187.4), (89.55, 190.4))
    out += row("pob_shade", "parasol", Y, (91.8, 182), (92, 189))
    # the yard
    out += row("pob_yard_tree", "tree", Y, (55.4, 131), (46, 131.4))
    out += row("pob_yard_seat", "bench", Y, (57.1, 145.6), yaw=-90)
    out += row("pob_cask", "crates", Y, (56.8, 143.2), (42.4, 130.6))
    # by the sea
    out += row("pob_palm", "tree", Y, *[(x, 210.4) for x in (20, 32, 44, 56, 108, 120, 132, 144)])
    out += row("pob_sea_seat", "bench", Y, *[(x, 217.8) for x in (24, 48, 116, 140)])
    out += row("pob_parasol", "parasol", SAND_Y, (28, 226), (35, 231), (80, 231), (108, 231), (127, 226), (138, 230))
    out += row("pob_shower", "beach_shower", SAND_Y, (72, 223), (102, 223))
    out += row("pob_bin", "bin", Y, (71.4, 88), (92.6, 135), (71.4, 187), (30, 104.2), (66, 218), (34.6, 47.8))
    out += row("pob_bollard", "bollard", Y, (27.5, 104), (27.5, 114), (132.5, 104), (132.5, 114))
    return out


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 50, 34, Y),
        anchor("spawn_human", "start", "Start human", 52, 36, Y),
        *[anchor(f"route_{n}", "route", label, x, z, Y) for n, (label, x, z) in enumerate([
            ("Among the stalls", 62, 36), ("Past the chairs", 66, 47), ("Out from under the mirror", 66, 57),
            ("Across the avenue", 82, 63), ("The Rambla del Poblenou", 82, 84), ("The Superilla", 82, 104.6),
            ("Past the fountain", 82, 109), ("Down the Rambla", 82, 116), ("The mill's gate", 82, 138), ("The yard", 51, 138),
            ("Carrer del Taulat", 51, 169), ("The Rambla again", 82, 169),
            ("Past the horchata", 82, 186), ("The promenade", 82, 213), ("The Bogatell beach", 66, 231),
        ])],
        anchor("chairs_0", "chairs", "The chair seller's tower", *CHAIRS, Y),
        {**anchor("seller", "sit", "The chair seller, in the one chair not in it", 59, 47.6, Y), "yaw": 90},
        anchor("flock_encants", "flock", "Pigeons at Els Encants", 76, 48, Y),
        anchor("flock_super", "flock", "Pigeons in the Superilla", 108, 109.4, Y),
        anchor("flock_mar", "flock", "Pigeons on the promenade", 96, 213, Y),
        anchor("place_encants", "place", "Els Encants", 64, 34, Y),
        anchor("place_super", "place", "La Superilla", 95, 109, Y),
        anchor("place_rambla", "place", "Rambla del Poblenou", 82, 142, Y),
        anchor("place_mill", "place", "El Molí Vell", 48, 138, Y),
        anchor("place_taulat", "place", "Carrer del Taulat", 116, 169, Y),
        anchor("place_bogatell", "place", "Platja del Bogatell", 72, 226, SAND_Y),
        # Llista finds (docs/specs/llista.md)
        anchor("find_sofa", "poi", "Behind the sofa", 56.4, 41, Y),
        anchor("find_yard", "poi", "The yard's far corner", 56.4, 148.6, Y),
        anchor("find_rocks", "poi", "Where the rocks stop", 59.4, 232.4, SAND_Y),
        anchor("cam_pob_encants", "camera", "Encants cam", 28, 58, 8),
        anchor("cam_pob_super", "camera", "Superilla cam", 124, 117, 8.5),
        anchor("cam_pob_rambla", "camera", "Rambla cam", 82, 176, 8.5),
        anchor("cam_pob_mar", "camera", "Bogatell cam", 82, 246, 9),
        anchor("crowd_ped_a_0", "crowd", "Rambla N", 91, 72, Y),
        anchor("crowd_ped_a_1", "crowd", "Rambla S", 91, 100, Y),
        anchor("crowd_ped_b_0", "crowd", "Promenade W", 14, 215.6, Y),
        anchor("crowd_ped_b_1", "crowd", "Promenade E", 74, 215.6, Y),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, Taulat W", 28, 168, Y),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, Taulat E", 66, 168, Y),
    ]
    out += drawn_walk(out, FAR_WALK)
    return out + reverse_walk(out)


def build() -> dict:
    doc = layout("poblenou", "Poblenou", "poblenou", (0, 160), (0, SEAWARD), {
        "surfaces": surfaces(), "parcels": parcels(), "barriers": barriers(), "props": props(), "anchors": anchors(),
    })
    doc["manifest"]["seaLevel"] = SEA_Y
    doc["swim"] = swim((0, 160), SWIM, SAND[1], SAND_Y, SEA_Y)
    return doc


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
