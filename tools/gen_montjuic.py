"""Generates data/layouts/montjuic.json (M5 Season 1: seventh playable barri).

Montjuïc Castle, Font Màgica & Gardens in TownMapV2 format (170 x 140 m, open south):
  - Castell de Montjuïc fortress bastions along the north ridge
  - Font Màgica shimmering central reflecting basin framed by low stone walls
  - Terraced botanical gardens with palms, pines, flower beds & cafe overlook
  - Open south Mirador del Migdia promenade facing the Mediterranean
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "montjuic.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (80, 113),
    (82, 115),
    (85, 116),
    (20, 110),
    (20, 45),
    (41, 42),
    (85, 40),
    (145, 40),
    (145, 110),
    (108, 104),
    (100, 100),
]

Y = 0.15  # garden terrace elevation (m)
BASIN_Y = 0.19  # shimmering Font Màgica water slightly above paving


def build() -> dict:
    surfaces = [
        {"id": "montjuic_gardens", "kind": "paving", "x0": 10, "x1": 160, "z0": 10, "z1": 130, "elevation": Y},
        # Grand Font Màgica shimmering reflecting basin
        {"id": "sea_water_magica", "kind": "paving", "x0": 62, "x1": 108, "z0": 56, "z1": 84, "elevation": BASIN_Y},
    ]

    # Castell de Montjuïc fortress blocks along the north ridge; south overlook open
    parcels = [
        {"id": "montjuic_castle_w", "x0": 18, "x1": 56, "z0": 14, "z1": 34, "floors": 3, "color": "#cbb89a", "faces": ["+z", "+x"]},
        {"id": "montjuic_keep", "x0": 62, "x1": 108, "z0": 12, "z1": 36, "floors": 4, "color": "#d4c1a2", "faces": ["+z", "+x", "-x"]},
        {"id": "montjuic_castle_e", "x0": 114, "x1": 152, "z0": 14, "z1": 34, "floors": 3, "color": "#c7b294", "faces": ["+z", "-x"]},
    ]

    # Low stone curbs framing Font Màgica + south Mirador parapet
    barriers = [
        {"id": "magica_n", "kind": "guardrail", "points": [[62, 56], [108, 56]], "y": Y, "height": 0.45},
        {"id": "magica_s", "kind": "guardrail", "points": [[62, 84], [108, 84]], "y": Y, "height": 0.45},
        {"id": "magica_w", "kind": "guardrail", "points": [[62, 56], [62, 84]], "y": Y, "height": 0.45},
        {"id": "magica_e", "kind": "guardrail", "points": [[108, 56], [108, 84]], "y": Y, "height": 0.45},
        {"id": "mirador_rail_w", "kind": "guardrail", "points": [[14, 126], [70, 126]], "y": Y, "height": 0.65},
        {"id": "mirador_rail_e", "kind": "guardrail", "points": [[100, 126], [156, 126]], "y": Y, "height": 0.65},
    ]

    props = [
        # Font Màgica perimeter lamps
        {"id": "magica_lamp_nw", "kind": "lamppost", "x": 54, "z": 52, "y": Y, "height": 5.8},
        {"id": "magica_lamp_ne", "kind": "lamppost", "x": 116, "z": 52, "y": Y, "height": 5.8},
        {"id": "magica_lamp_sw", "kind": "lamppost", "x": 54, "z": 88, "y": Y, "height": 5.8},
        {"id": "magica_lamp_se", "kind": "lamppost", "x": 116, "z": 88, "y": Y, "height": 5.8},
        # Botanical garden palms & hilltop pines
        {"id": "palm_mont_w1", "kind": "tree", "x": 28, "z": 58, "y": Y},
        {"id": "palm_mont_w2", "kind": "tree", "x": 28, "z": 86, "y": Y},
        {"id": "palm_mont_e1", "kind": "tree", "x": 142, "z": 58, "y": Y},
        {"id": "palm_mont_e2", "kind": "tree", "x": 142, "z": 86, "y": Y},
        {"id": "mont_pine_nw", "kind": "tree", "x": 40, "z": 44, "y": Y},
        {"id": "mont_pine_ne", "kind": "tree", "x": 130, "z": 44, "y": Y},
        # Mirador kiosk, flower beds, benches & viewpoint terrace
        {"id": "mirador_kiosk", "kind": "kiosk", "x": 85, "z": 112, "y": Y},
        {"id": "mont_bed_w", "kind": "flower_bed", "x": 44, "z": 70, "y": Y},
        {"id": "mont_bed_e", "kind": "flower_bed", "x": 126, "z": 70, "y": Y},
        {"id": "mont_bench_w", "kind": "bench", "x": 44, "z": 104, "y": Y},
        {"id": "mont_bench_e", "kind": "bench", "x": 126, "z": 104, "y": Y},
        {"id": "mont_bin_1", "kind": "bin", "x": 62, "z": 104, "y": Y},
        {"id": "mirador_t1", "kind": "cafe_table", "x": 98, "z": 112, "y": Y},
        {"id": "mirador_t2", "kind": "cafe_table", "x": 104, "z": 112, "y": Y},
        {"id": "mirador_cup_1", "kind": "cup", "x": 98.1, "z": 112.0, "y": Y + 0.75},
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 76, "z": 96, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 78, "z": 96, "y": Y},
        # Clear scenic garden circuit around Font Màgica
        {"id": "route_0", "kind": "route", "label": "Gardens SW", "x": 38, "z": 96, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Gardens west", "x": 38, "z": 62, "y": Y},
        {"id": "route_2", "kind": "route", "label": "Castle terrace W", "x": 58, "z": 46, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Castle terrace E", "x": 112, "z": 46, "y": Y},
        {"id": "route_4", "kind": "route", "label": "Gardens east", "x": 132, "z": 62, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Gardens SE", "x": 132, "z": 96, "y": Y},
        {"id": "route_6", "kind": "route", "label": "Mirador return", "x": 85, "z": 96, "y": Y},
        # Pigeon flocks
        {"id": "pigeon_0", "kind": "flock", "label": "Castle pigeons", "x": 49, "z": 46, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "West garden pigeons", "x": 50, "z": 90, "y": Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Mirador pigeons", "x": 120, "z": 102, "y": Y},
        # Place labels
        {"id": "place_castle", "kind": "place", "label": "Castell de Montjuïc", "x": 85, "z": 24, "y": Y},
        {"id": "place_magica", "kind": "place", "label": "Font Màgica", "x": 85, "z": 70, "y": Y},
        {"id": "place_mirador", "kind": "place", "label": "Mirador del Migdia", "x": 85, "z": 118, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_cannon", "kind": "poi", "label": "Cannon on the castle walk", "x": 57, "z": 42, "y": Y},
        {"id": "find_magica_back", "kind": "poi", "label": "Behind the Font Màgica", "x": 85, "z": 92, "y": Y},
        {"id": "find_cable_car", "kind": "poi", "label": "Cable car stop", "x": 135, "z": 99, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_mont_s", "kind": "camera", "label": "Mirador cam", "x": 85, "z": 124, "y": 10.0},
        {"id": "cam_mont_w", "kind": "camera", "label": "West garden cam", "x": 20, "z": 70, "y": 9.0},
        {"id": "cam_mont_e", "kind": "camera", "label": "East garden cam", "x": 150, "z": 70, "y": 9.0},
        # Garden visitors & NPC dog walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Castle visitors W", "x": 46, "z": 42, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Castle visitors E", "x": 124, "z": 42, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Mirador dog walker W", "x": 46, "z": 116, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Mirador dog walker E", "x": 124, "z": 116, "y": Y},
    ]

    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 170, "z0": 0, "z1": 140},
            "seaLevel": -2,
            "style": "montjuic",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "montjuic",
                "label": "Montjuïc Castle & Gardens",
                "bounds": {"x0": 0, "x1": 170, "z0": 0, "z1": 140},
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
