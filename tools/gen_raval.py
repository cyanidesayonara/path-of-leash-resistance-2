"""Generates data/layouts/raval.json, the fifteenth barri (docs/specs/raval.md).

The Raval from north to south (160 x 232 m, open south):
  - Plaça dels Àngels under the white museum, ledges and skaters
  - Carrer dels Àngels, down to the Carrer del Carme
  - the old Hospital de la Santa Creu: a stone passage, a courtyard of orange
    trees, a second passage out to the Carrer de l'Hospital
  - the Rambla del Raval: plane trees over a lane on either side, palms
    along the walk in the middle, a palm grove at each end, the big bronze
    cat, and east of it the round hotel on its square of terraces
  - the Carrer de Sant Pau, with the small old church of Sant Pau del Camp
and a long narrow street down either side of it all.
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from bends import carry, shape
from layout_json import compact
from layout_parts import anchor, block, ground, layout, prop, row, wall
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "raval.json"

Y = 0.15
W, E = (20, 30), (130, 140)  # the two long streets
PLAZA = ((30, 130), (26, 56))
# the two long streets, each stretch of them its own way
BENDS = {
    "costa": (("s", 2.2), ("drift", -1.8), ("arc", 2.4)),
    "robador": (("arc", -2.0), ("kink", 1.7), ("s", -2.2)),
}
ANGELS = ((62, 72), (56, 84))
CARME = (84, 92)
PATI = ((54, 90), (102, 122))
PASS = (68, 76)  # the way through the old hospital
HOSPITAL = (132, 140)
RAMBLA = ((50, 102), (140, 205))
SQUARE = ((102, 124), (140, 172))  # round the hotel
SANT_PAU = (205, 226)
SKATE_Z = 45.5

# The third walk's corners (backlog 61): the long streets either side.
FAR_WALK = [(46, 32), (25, 34), (25, 89.2), (70, 89.2), (70, 94), (70, 106), (70, 121), (72, 136),
            (135, 136), (135, 180), (135, 212), (112, 214)]

GAT_ROUND = [(71.6, 196.5), (80.5, 194.6), (80.5, 190), (71.6, 189.6), (71.6, 182), (71.6, 176), (71.6, 166)]


def surfaces() -> list[dict]:
    out = [
        ground("placa_angels", *PLAZA, Y),
        ground("rav_carrer_angels", *ANGELS, Y),
        ground("rav_carme", (W[0], E[1]), CARME, Y, bend=("s", 1.5)),
        ground("rav_pati", *PATI, Y),
        ground("rav_pas_n", PASS, (CARME[1], PATI[1][0]), Y),
        ground("rav_pas_s", PASS, (PATI[1][1], HOSPITAL[0]), Y),
        ground("rav_hospital", (W[0], E[1]), HOSPITAL, Y, bend=("arc", -1.6)),
        ground("rambla_raval", *RAMBLA, Y),
        ground("placa_montalban", *SQUARE, Y),
        ground("rav_sant_pau", (8, 152), SANT_PAU, Y),
    ]
    for n, x in (("costa", W), ("robador", E)):
        for k, z in enumerate(((26, CARME[0]), (CARME[1], HOSPITAL[0]), (HOSPITAL[1], SANT_PAU[0])), 1):
            out.append(ground(f"rav_{n}_{k}", x, z, Y, bend=BENDS[n][k - 1]))
    return out


def parcels() -> list[dict]:
    h = "#b9a27c"
    return [
        block("rav_museu", (36, 124), (8, 26), Y, 5, "#f2f1ec", "+z", "-x", "+x"),
        block("rav_n_w", (8, 36), (8, 26), Y, 5, "#c79a72", "+z", "+x"),
        block("rav_n_e", (124, 152), (8, 26), Y, 5, "#b98a6d", "+z", "-x"),
        # down either side
        block("rav_w_1", (8, W[0]), (26, 84), Y, 5, "#d0a878", "+x"),
        block("rav_w_2", (8, W[0]), (84, 140), Y, 6, "#b98f77", "+x"),
        block("rav_w_3", (8, W[0]), (140, 188), Y, 5, "#c9a98c", "+x"),
        block("rav_sant_pau_camp", (8, W[0]), (188, 205), Y, 2, "#a8906a", "+x", "+z"),
        block("rav_e_1", (E[1], 152), (26, 84), Y, 6, "#b88b74", "-x"),
        block("rav_e_2", (E[1], 152), (84, 140), Y, 5, "#d1b08a", "-x"),
        block("rav_e_3", (E[1], 152), (140, 205), Y, 5, "#a9826c", "-x", "+z"),
        # between the square and the Carrer del Carme
        block("rav_convent", (30, 62), (56, 84), Y, 3, "#b59c78", "+z", "-z", "+x", "-x"),
        block("rav_mid_e", (72, 130), (56, 84), Y, 5, "#c89d7d", "+z", "-z", "+x", "-x"),
        # the old hospital, round its courtyard
        block("rav_hosp_w", (30, 54), (92, 132), Y, 3, h, "+z", "-z", "+x", "-x"),
        block("rav_hosp_nw", (54, PASS[0]), (92, 102), Y, 3, h, "+z", "-z", "+x"),
        block("rav_hosp_ne", (PASS[1], 90), (92, 102), Y, 3, h, "+z", "-z", "-x"),
        block("rav_hosp_sw", (54, PASS[0]), (122, 132), Y, 3, h, "+z", "-z", "+x"),
        block("rav_hosp_se", (PASS[1], 90), (122, 132), Y, 3, h, "+z", "-z", "-x"),
        block("rav_hosp_e", (90, 104), (92, 132), Y, 3, h, "+z", "-z", "-x"),
        block("rav_hosp_flats", (104, 130), (92, 132), Y, 5, "#c58f74", "+z", "-z", "+x"),
        # either side of the Rambla
        block("rav_r_w1", (30, 50), (140, 172), Y, 5, "#cfa27a", "-z", "+x", "-x"),
        block("rav_r_w2", (30, 50), (172, 205), Y, 6, "#b98d79", "+z", "+x", "-x"),
        block("rav_r_e1", (SQUARE[0][1], 130), SQUARE[1], Y, 6, "#c4a084", "-z", "+x", "-x"),
        block("rav_r_e2", (102, 130), (172, 205), Y, 5, "#d6b48e", "+z", "-z", "+x", "-x"),
    ]


def barriers() -> list[dict]:
    ledge = "skate_ledge"
    return [
        wall("ledge_museu_1", ledge, Y, Y + 0.45, (50, 31), (62, 31)),
        wall("ledge_museu_2", ledge, Y, Y + 0.45, (98, 31), (110, 31)),
        wall("ledge_plaza_1", ledge, Y, Y + 0.45, (88, 51.5), (98, 51.5)),
        wall("ledge_plaza_2", ledge, Y, Y + 0.3, (38, 51.5), (48, 51.5)),
        # hedged quarters of the courtyard, a way through the middle both ways
        wall("pati_hedge_nw", "border", Y, Y + 0.45, (58, 106), (66, 106)),
        wall("pati_hedge_ne", "border", Y, Y + 0.45, (78, 105), (86, 105)),
        wall("pati_hedge_sw", "border", Y, Y + 0.45, (58, 119), (66, 119)),
    ]


def props() -> list[dict]:
    out = [
        prop("pati_font", "fountain", 77, 112, Y),
        prop("rav_gat", "big_cat", 78, 186, Y),
        prop("rav_hotel", "round_hotel", 113, 152.6, Y),
        prop("rav_kiosk", "kiosk", 118, 38, Y),
        prop("rav_dock", "bike_dock", 40, 86.2, Y),
        prop("rav_barber", "barber_pole", 121, 138.8, Y),
        prop("rav_spices", "spice_stall", 110, 133.6, Y),
        prop("rav_hydrant", "hydrant", 104, 86, Y),
        prop("rav_bed_n", "flower_bed", 64, 163.4, Y),
        prop("rav_bed_s", "flower_bed", 88, 176, Y),
        prop("rav_cup", "cup", 107.1, 166, Y + 0.75),
        prop("rav_bottle", "bottle", 112.1, 168.6, Y + 0.75),
        prop("rav_box_1", "cardboard_box", 127.4, 58.0 - 3.6, Y),
        prop("rav_box_2", "cardboard_box", 33.2, 90.6, Y),
        prop("rav_cone", "traffic_cone", 137.6, 120, Y),
        prop("rav_pot", "flower_pot", 79, 100.9 + 2.4, Y),
    ]
    out += row("orange_pati", "tree", Y, (60, 109.5), (63, 108.2), (82, 107.6), (86.4, 111), (58.6, 113.6), (63.6, 117.2), (79, 116), (85, 117.5))
    palms = [z for z in range(147, 200, 9)]
    out += row("palm_rav_w", "tree", Y, *[(66.4, z) for z in palms])
    out += row("palm_rav_e", "tree", Y, *[(85.6, z + 4) for z in palms])
    # the groves at its ends, and the planes that arch over the lanes
    out += row("palm_grove", "tree", Y, (78.4, 142.6), (81.6, 145), (76.2, 147.4), (80, 149.6), (77.4, 199), (80.6, 201.6), (82, 197.4))
    out += row("rav_arch", "tree", Y, *[(x, z + shift) for x, shift in ((54.6, 0), (61.4, 4), (97.4, 0), (90.6, 4))
                                       for z in range(145, 200, 9)], height=9.5)
    out += row("rav_lamp", "lamppost", Y, (58, 40), (92, 36), (116, 48), (21, 60), (139, 60), (21, 112), (139, 112), (46, 85.4),
               (100, 85.4), (46, 132.8), (92, 133.4), (76, 151), (76, 169), (76, 197), (21, 170), (139, 170), (44, 218), (76, 220),
               (112, 219))
    out += row("rav_walk_lamp", "lamppost", Y, *[(67.2, z) for z in (160.5, 178.5, 196.5)], *[(85.6, z) for z in (155.5, 173.5, 191.5)])
    out += row("rav_seat", "bench", Y, (65.6, 151.5), (65.6, 169.5), (86.4, 160.5), (86.4, 196.5), yaw=90)
    # bulbs strung over the terraces
    for n, (x, z, x1, z1) in enumerate(((103.6, 163, 123.6, 160.6), (103.6, 171.4, 123.6, 163.6), (107, 171.6, 118, 160.4)), 1):
        out.append(prop(f"rav_bulbs_{n}", "garland", x, z, Y, to=[x1, z1], height=4.3, variant="bulbs"))
    out += row("rav_pati_seat", "bench", Y, (63, 104), (82, 120.4))
    out += row("rav_table", "cafe_table", Y, (107, 166), (109.6, 168.4), (112, 168.6), (115, 166.4), (56, 36))
    out += row("rav_chair", "cafe_chair", Y, (106.15, 166.1), (107.85, 165.9), (111.15, 168.7), (112.85, 168.4), (115.85, 166.6), (114.15, 166.2))
    out += row("rav_shade", "parasol", Y, (108.2, 167.6), (113.6, 167.4))
    out += row("rav_square_bed", "flower_bed", Y, (105, 162.4), (119, 163), (117.6, 169.4))
    out += row("rav_bin", "bin", Y, (68, 42.4), (57.4, 86), (67.2, 158), (85.6, 184.6), (32, 207))
    out += row("rav_skip", "container", Y, (28.4, 72), (28.4, 74.6), (131.6, 150), (131.6, 152.6))
    out += row("rav_bollard", "bollard", Y, (62.7, 82.8), (71.3, 82.8), (67.6, 130.8), (76.4, 130.8))
    out += row("rav_plane", "tree", Y, (28, 216), (60, 218), (94, 218), (130, 218))
    return out


def anchors() -> list[dict]:
    out = [
        anchor("spawn_dog", "start", "Start dog", 50, 36.6, Y),
        anchor("spawn_human", "start", "Start human", 52, 38.6, Y),
        *[anchor(f"route_{n}", "route", label, x, z, Y) for n, (label, x, z) in enumerate([
            ("Under the white museum", 84, 38), ("Across the skaters' line", 84, 51), ("Carrer dels Àngels", 67, 55),
            ("Carrer del Carme", 67, 88), ("Into the old hospital", 70, 94), ("The orange trees", 70, 106),
            ("Past the fountain", 70, 113), ("Out of the courtyard", 71, 121), ("Carrer de l'Hospital", 72, 136),
            ("The Rambla del Raval", 72, 146), ("Under the palms", 72, 178), ("Past the big cat", 71, 192),
            ("Carrer de Sant Pau", 71, 211), ("By the old church", 30, 211),
        ])],
        anchor("skate_from", "skate", "The skater's line, west", 64, SKATE_Z, Y),
        anchor("skate_to", "skate", "The skater's line, east", 104, SKATE_Z, Y),
        anchor("flock_angels", "flock", "Pigeons in Plaça dels Àngels", 74, 31.6, Y),
        anchor("flock_rambla", "flock", "Pigeons on the Rambla", 79, 162, Y),
        anchor("flock_pau", "flock", "Pigeons by Sant Pau", 52, 218, Y),
        anchor("place_angels", "place", "Plaça dels Àngels", 80, 41, Y),
        anchor("place_carme", "place", "Carrer del Carme", 90, 88, Y),
        anchor("place_pati", "place", "Hospital de la Santa Creu", 72, 109, Y),
        anchor("place_hospital", "place", "Carrer de l'Hospital", 56, 136, Y),
        anchor("place_riereta", "place", "Carrer de la Riereta", 25, 172, Y),
        anchor("place_robador", "place", "Carrer d'en Robador", 135, 172, Y),
        anchor("place_carrer_angels", "place", "Carrer dels Àngels", 67, 70, Y),
        anchor("place_rambla", "place", "Rambla del Raval", 76, 172, Y),
        anchor("place_sant_pau", "place", "Sant Pau del Camp", 26, 208, Y),
        # Llista finds (docs/specs/llista.md)
        anchor("find_ledge", "poi", "Behind the long ledge", 90, 53.2, Y),
        anchor("find_orange", "poi", "The far orange tree", 65.4, 120.4, Y),
        anchor("find_porch", "poi", "The old church's corner", 25, 206.4, Y),
        anchor("cam_rav_angels", "camera", "Plaça dels Àngels cam", 34, 30, 9),
        anchor("cam_rav_pati", "camera", "Courtyard cam", 55, 103, 7.5),
        anchor("cam_rav_rambla", "camera", "Rambla cam", 76, 142, 9),
        anchor("cam_rav_pau", "camera", "Sant Pau cam", 140, 214, 8.5),
        anchor("crowd_ped_a_0", "crowd", "Rambla N", 83.4, 144, Y),
        anchor("crowd_ped_a_1", "crowd", "Rambla S", 83.4, 202, Y),
        anchor("crowd_ped_b_0", "crowd", "Hospital W", 34, 135.4, Y),
        anchor("crowd_ped_b_1", "crowd", "Hospital E", 126, 135.4, Y),
        anchor("crowd_walker_a_0", "crowd", "Dog walker, Sant Pau W", 40, 214.4, Y),
        anchor("crowd_walker_a_1", "crowd", "Dog walker, Sant Pau E", 122, 214.4, Y),
        # Human Look-Up musicians
        anchor("musician_angels", "musician", "MACBA busker", 76, 44, Y),
        anchor("musician_rambla", "musician", "Rambla del Raval guitarist", 75, 166, Y),
        # Floating L-E-A-S-H letters from Plaça dels Àngels to the Rambla del Raval
        anchor("letter_l", "letter", "L", 84, 38, Y),
        anchor("letter_e", "letter", "E", 67, 88, Y),
        anchor("letter_a", "letter", "A", 70, 106, Y),
        anchor("letter_s", "letter", "S", 72, 146, Y),
        anchor("letter_h", "letter", "H", 71, 192, Y),
        # Street pests (docs/specs/street-pests.md), off walk lines and <= 7.5 m from wrappable poles
        anchor("pest_angels_pickpocket", "pickpocket", "Pickpocket in Plaça dels Àngels", 87, 38, Y),
        anchor("pest_cat_pickpocket", "pickpocket", "Pickpocket by the big cat", 75, 194, Y),
        anchor("pest_pati_dog", "pest_dog", "Unfriendly dog in the old hospital courtyard", 67, 106, Y),
        anchor("pest_rambla_dog", "pest_dog", "Unfriendly dog under the Rambla palms", 68, 176, Y),
    ]
    out += drawn_walk(out, FAR_WALK)
    return out + reverse_walk(out) + bout()


def bout() -> list[dict]:
    """El Gat (docs/specs/bosses.md): his plinth, and your human's round of the
    Rambla south of it, so that he is up the picture; the last two points lead home."""
    return [
        anchor("gat_home", "boss", "El Gat: his plinth", 78, 186, Y),
        anchor("bout_dog", "spawn", "El Gat: dog start", 73.4, 200.4, Y),
        anchor("bout_human", "spawn", "El Gat: human start", 71.6, 202, Y),
        *[anchor(f"bout_{n}", "poi", f"El Gat: round the Rambla {n}", x, z, Y) for n, (x, z) in enumerate(GAT_ROUND)],
    ]


def build() -> dict:
    return layout("raval", "El Raval", "raval", (0, 160), (0, 232), {
        "surfaces": surfaces(), "parcels": parcels(), "barriers": barriers(), "props": props(), "anchors": anchors(),
    })


def main() -> None:
    OUT.write_text(compact(carry(dress(shape(build())))) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
