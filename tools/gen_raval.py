"""Generates data/layouts/raval.json, the fifteenth barri (docs/specs/raval.md).

The Raval from north to south (160 x 232 m, open south):
  - Plaça dels Àngels under the white museum, ledges and skaters
  - Carrer dels Àngels, down to the Carrer del Carme
  - the old Hospital de la Santa Creu: a stone passage, a courtyard of orange
    trees, a second passage out to the Carrer de l'Hospital
  - the Rambla del Raval, palms down both sides, and the big bronze cat
  - the Carrer de Sant Pau, with the small old church of Sant Pau del Camp
and a long narrow street down either side of it all.
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from layout_parts import anchor, block, ground, layout, prop, row, wall

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "raval.json"

Y = 0.15
W, E = (20, 30), (130, 140)  # the two long streets
PLAZA = ((30, 130), (26, 56))
ANGELS = ((62, 72), (56, 84))
CARME = (84, 92)
PATI = ((54, 90), (102, 122))
PASS = (68, 76)  # the way through the old hospital
HOSPITAL = (132, 140)
RAMBLA = ((50, 102), (140, 205))
SANT_PAU = (205, 226)
SKATE_Z = 45.5

# The third walk's corners (backlog 61): the long streets either side.
FAR_WALK = [(46, 32), (25, 34), (25, 88), (70, 88), (70, 94), (70, 106), (70, 121), (72, 136),
            (135, 136), (135, 180), (135, 212), (112, 214)]


def surfaces() -> list[dict]:
    out = [
        ground("placa_angels", *PLAZA, Y),
        ground("rav_carrer_angels", *ANGELS, Y),
        ground("rav_carme", (W[0], E[1]), CARME, Y),
        ground("rav_pati", *PATI, Y),
        ground("rav_pas_n", PASS, (CARME[1], PATI[1][0]), Y),
        ground("rav_pas_s", PASS, (PATI[1][1], HOSPITAL[0]), Y),
        ground("rav_hospital", (W[0], E[1]), HOSPITAL, Y),
        ground("rambla_raval", *RAMBLA, Y),
        ground("rav_sant_pau", (8, 152), SANT_PAU, Y),
    ]
    for n, x in (("costa", W), ("robador", E)):
        for k, z in enumerate(((26, CARME[0]), (CARME[1], HOSPITAL[0]), (HOSPITAL[1], SANT_PAU[0])), 1):
            out.append(ground(f"rav_{n}_{k}", x, z, Y))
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
        block("rav_r_e1", (102, 130), (140, 172), Y, 6, "#c4a084", "-z", "+x", "-x"),
        block("rav_r_e2", (102, 130), (172, 205), Y, 5, "#d6b48e", "+z", "+x", "-x"),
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
        prop("rav_kiosk", "kiosk", 118, 38, Y),
        prop("rav_dock", "bike_dock", 40, 86.2, Y),
        prop("rav_barber", "barber_pole", 121, 138.8, Y),
        prop("rav_spices", "spice_stall", 110, 133.6, Y),
        prop("rav_hydrant", "hydrant", 104, 86, Y),
        prop("rav_bed_n", "flower_bed", 60, 158, Y),
        prop("rav_bed_s", "flower_bed", 92, 176, Y),
        prop("rav_cup", "cup", 88.1, 152, Y + 0.75),
        prop("rav_bottle", "bottle", 62.1, 170, Y + 0.75),
        prop("rav_box_1", "cardboard_box", 127.4, 58.0 - 3.6, Y),
        prop("rav_box_2", "cardboard_box", 33.2, 90.6, Y),
        prop("rav_cone", "traffic_cone", 137.6, 120, Y),
        prop("rav_pot", "flower_pot", 79, 100.9 + 2.4, Y),
    ]
    out += row("orange_pati", "tree", Y, (60, 109.5), (63, 108.2), (82, 107.6), (86.4, 111), (58.6, 113.6), (63.6, 117.2), (79, 116), (85, 117.5))
    palms = [z for z in range(147, 200, 9)]
    out += row("palm_rav_w", "tree", Y, *[(63.5, z) for z in palms])
    out += row("palm_rav_e", "tree", Y, *[(88.5, z) for z in palms])
    out += row("rav_lamp", "lamppost", Y, (58, 40), (92, 36), (116, 48), (21, 60), (139, 60), (21, 112), (139, 112), (46, 85.4),
               (100, 85.4), (46, 132.8), (92, 133.4), (76, 151), (76, 169), (76, 197), (21, 170), (139, 170), (44, 218), (76, 220),
               (112, 219))
    out += row("rav_seat", "bench", Y, (61.4, 151.5), (61.4, 178.5), (90.6, 160.5), (90.6, 196.5), yaw=90)
    out += row("rav_pati_seat", "bench", Y, (63, 104), (82, 120.4))
    out += row("rav_table", "cafe_table", Y, (88, 152), (91.4, 154), (62, 170), (59, 172.4), (56, 36))
    out += row("rav_chair", "cafe_chair", Y, (89.4, 151.6), (60.6, 170.4), (92.8, 154.6))
    out += row("rav_bin", "bin", Y, (68, 42.4), (57.4, 86), (69, 160), (85.6, 182), (32, 207))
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
    ]
    out += drawn_walk(out, FAR_WALK)
    return out + reverse_walk(out)


def build() -> dict:
    return layout("raval", "El Raval", "raval", (0, 160), (0, 232), {
        "surfaces": surfaces(), "parcels": parcels(), "barriers": barriers(), "props": props(), "anchors": anchors(),
    })


def main() -> None:
    OUT.write_text(compact(build()) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
