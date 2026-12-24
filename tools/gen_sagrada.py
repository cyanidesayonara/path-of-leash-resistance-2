"""Generates data/layouts/sagrada_familia.json (M5 Season 1: fifth playable barri).

Sagrada Família & twin park ponds in TownMapV2 format (180 x 150 m, open south):
  - Stylized central Modernista Basilica monument (basilica_temple)
  - Twin reflecting ponds: Plaça de Gaudí (west) & Plaça de la Sagrada Família (east)
  - Shaded park paths, souvenir kiosks, tourist crowds & NPC dog walkers
  - Open south Carrer de Mallorca promenade for the diorama overview
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "sagrada_familia.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (100, 120),
    (150, 126),
    (30, 126),
    (57, 93),
    (64, 90),
    (95, 83),
    (100, 80),
]

Y = 0.15  # plaza & park paving elevation (m)
POND_Y = 0.19  # shimmering pond water slightly above paving rim


def build() -> dict:
    surfaces = [
        {"id": "sf_plaza_main", "kind": "paving", "x0": 12, "x1": 168, "z0": 12, "z1": 134, "elevation": Y},
        # Twin reflecting ponds (rendered with animated med_sea.gdshader)
        {"id": "sea_water_gaudi", "kind": "paving", "x0": 26, "x1": 54, "z0": 68, "z1": 94, "elevation": POND_Y},
        {"id": "sea_water_sf", "kind": "paving", "x0": 126, "x1": 154, "z0": 68, "z1": 94, "elevation": POND_Y},
    ]

    # Central basilica monument + framing Eixample north blocks; south front open
    parcels = [
        {"id": "basilica_temple", "x0": 72, "x1": 108, "z0": 26, "z1": 62, "floors": 7, "color": "#d8be98", "faces": ["+z", "-z", "+x", "-x"]},
        {"id": "sf_nw_block", "x0": 12, "x1": 52, "z0": 12, "z1": 32, "floors": 5, "color": "#dfc39c", "faces": ["+z", "+x"]},
        {"id": "sf_ne_block", "x0": 128, "x1": 168, "z0": 12, "z1": 32, "floors": 5, "color": "#d4b496", "faces": ["+z", "-x"]},
    ]

    # Low stone curbs framing both reflecting ponds
    barriers = [
        {"id": "pond_w_n", "kind": "guardrail", "points": [[26, 68], [54, 68]], "y": Y, "height": 0.45},
        {"id": "pond_w_s", "kind": "guardrail", "points": [[26, 94], [54, 94]], "y": Y, "height": 0.45},
        {"id": "pond_w_w", "kind": "guardrail", "points": [[26, 68], [26, 94]], "y": Y, "height": 0.45},
        {"id": "pond_w_e", "kind": "guardrail", "points": [[54, 68], [54, 94]], "y": Y, "height": 0.45},
        {"id": "pond_e_n", "kind": "guardrail", "points": [[126, 68], [154, 68]], "y": Y, "height": 0.45},
        {"id": "pond_e_s", "kind": "guardrail", "points": [[126, 94], [154, 94]], "y": Y, "height": 0.45},
        {"id": "pond_e_w", "kind": "guardrail", "points": [[126, 68], [126, 94]], "y": Y, "height": 0.45},
        {"id": "pond_e_e", "kind": "guardrail", "points": [[154, 68], [154, 94]], "y": Y, "height": 0.45},
    ]

    props = [
        # Park plane trees & lamps around the monument and ponds
        {"id": "sf_tree_w1", "kind": "tree", "x": 22, "z": 52, "y": Y},
        {"id": "sf_tree_w2", "kind": "tree", "x": 62, "z": 78, "y": Y},
        {"id": "sf_tree_w3", "kind": "tree", "x": 40, "z": 108, "y": Y},
        {"id": "sf_tree_e1", "kind": "tree", "x": 158, "z": 52, "y": Y},
        {"id": "sf_tree_e2", "kind": "tree", "x": 118, "z": 78, "y": Y},
        {"id": "sf_tree_e3", "kind": "tree", "x": 140, "z": 108, "y": Y},
        {"id": "sf_lamp_sw", "kind": "lamppost", "x": 74, "z": 86, "y": Y, "height": 5.6},
        {"id": "sf_lamp_se", "kind": "lamppost", "x": 106, "z": 86, "y": Y, "height": 5.6},
        {"id": "sf_lamp_s", "kind": "lamppost", "x": 90, "z": 114, "y": Y, "height": 5.8},
        # Souvenir kiosk & park flower beds / benches
        {"id": "sf_souvenir_kiosk", "kind": "kiosk", "x": 90, "z": 76, "y": Y},
        {"id": "sf_bed_gaudi", "kind": "flower_bed", "x": 58, "z": 98, "y": Y},
        {"id": "sf_bed_east", "kind": "flower_bed", "x": 122, "z": 98, "y": Y},
        {"id": "sf_bench_1", "kind": "bench", "x": 72, "z": 104, "y": Y},
        {"id": "sf_bench_2", "kind": "bench", "x": 108, "z": 104, "y": Y},
        {"id": "sf_bin_1", "kind": "bin", "x": 64, "z": 56, "y": Y},
        # Souvenir terrace cafe on Mallorca promenade
        {"id": "sf_cafe_t1", "kind": "cafe_table", "x": 76, "z": 122, "y": Y},
        {"id": "sf_cafe_t2", "kind": "cafe_table", "x": 82, "z": 122, "y": Y},
        {"id": "sf_cafe_c1", "kind": "cafe_chair", "x": 76, "z": 123.3, "y": Y},
        {"id": "sf_cup_1", "kind": "cup", "x": 76.1, "z": 122.0, "y": Y + 0.75},
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 86, "z": 96, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 88, "z": 96, "y": Y},
        # Clear circuit around both ponds and the basilica
        {"id": "route_0", "kind": "route", "label": "Gaudí south", "x": 64, "z": 106, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Gaudí west", "x": 18, "z": 100, "y": Y},
        {"id": "route_2", "kind": "route", "label": "Gaudí north", "x": 18, "z": 60, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Basilica west", "x": 62, "z": 48, "y": Y},
        {"id": "route_4", "kind": "route", "label": "Basilica NW", "x": 62, "z": 18, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Basilica NE", "x": 118, "z": 18, "y": Y},
        {"id": "route_6", "kind": "route", "label": "Basilica east", "x": 118, "z": 48, "y": Y},
        {"id": "route_7", "kind": "route", "label": "SF pond east", "x": 162, "z": 60, "y": Y},
        {"id": "route_8", "kind": "route", "label": "SF pond south", "x": 162, "z": 100, "y": Y},
        {"id": "route_9", "kind": "route", "label": "Return south", "x": 114, "z": 108, "y": Y},
        # Pigeon flocks
        {"id": "pigeon_0", "kind": "flock", "label": "Mallorca pigeons", "x": 96, "z": 96, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "South plaza pigeons", "x": 96, "z": 116, "y": Y},
        {"id": "pigeon_2", "kind": "flock", "label": "West park pigeons", "x": 64, "z": 64, "y": Y},
        # Place labels
        {"id": "place_basilica", "kind": "place", "label": "Sagrada Família", "x": 90, "z": 44, "y": Y},
        {"id": "place_gaudi", "kind": "place", "label": "Plaça de Gaudí", "x": 40, "z": 80, "y": Y},
        {"id": "place_sf_park", "kind": "place", "label": "Plaça de la Sagrada Família", "x": 140, "z": 80, "y": Y},
        {"id": "place_mallorca", "kind": "place", "label": "Carrer de Mallorca", "x": 90, "z": 124, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_pond_bank", "kind": "poi", "label": "West bank of the pond", "x": 22, "z": 80, "y": Y},
        {"id": "find_nativity_steps", "kind": "poi", "label": "Steps by the west facade", "x": 67, "z": 44, "y": Y},
        {"id": "find_mallorca_bench", "kind": "poi", "label": "Last bench on Mallorca", "x": 146, "z": 106, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_sf_s", "kind": "camera", "label": "Mallorca cam", "x": 90, "z": 128, "y": 10.0},
        {"id": "cam_sf_w", "kind": "camera", "label": "Gaudí pond cam", "x": 20, "z": 80, "y": 9.0},
        {"id": "cam_sf_e", "kind": "camera", "label": "SF pond cam", "x": 160, "z": 80, "y": 9.0},
        {"id": "cam_sf_n", "kind": "camera", "label": "Basilica north cam", "x": 90, "z": 16, "y": 9.5},
        # Bustling tourist crowds & NPC dog walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Tourists west", "x": 64, "z": 92, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Tourists east", "x": 116, "z": 92, "y": Y},
        {"id": "crowd_ped_b_0", "kind": "crowd", "label": "Mallorca crowd W", "x": 48, "z": 118, "y": Y},
        {"id": "crowd_ped_b_1", "kind": "crowd", "label": "Mallorca crowd E", "x": 132, "z": 118, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Park dog walker W", "x": 62, "z": 66, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Park dog walker E", "x": 118, "z": 66, "y": Y},
    ]

    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors, home=False)

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 180, "z0": 0, "z1": 150},
            "seaLevel": -2,
            "style": "sagrada_familia",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "sagrada_familia",
                "label": "Sagrada Família & Twin Ponds",
                "bounds": {"x0": 0, "x1": 180, "z0": 0, "z1": 150},
                "surfaces": surfaces,
                "roads": [],
                "parcels": parcels,
                "barriers": barriers,
                "crossings": [],
                "props": props,
                "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(build()) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
