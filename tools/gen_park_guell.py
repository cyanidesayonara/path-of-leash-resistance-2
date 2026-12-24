"""Generates data/layouts/park_guell.json (M5 Season 1: sixth playable barri).

Park Güell Mosaic Terraces in TownMapV2 format (160 x 140 m, open south):
  - Elevated sandstone Plaça de la Natura terrace framed by serpentine
    Trencadis mosaic benches along the south balcony overlook
  - Twin fairytale gatehouse pavilions at the north crown
  - Hypostyle stone colonnade pillars, Mediterranean palms & pines, and
    switchback garden paths overlooking Barcelona
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "park_guell.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (70, 113),
    (32, 106),
    (20, 100),
    (18, 93),
    (16, 44),
    (18, 40),
    (57, 36),
    (80, 24),
    (102, 36),
    (142, 40),
    (142, 100),
    (92, 96),
]

Y = 0.15  # stone walkway elevation (m)
TERRACE_Y = 0.22  # elevated sandy Plaça de la Natura terrace


def build() -> dict:
    surfaces = [
        {"id": "guell_garden_base", "kind": "paving", "x0": 10, "x1": 150, "z0": 10, "z1": 130, "elevation": Y},
        # Warm sandstone-gravel Plaça de la Natura terrace
        {"id": "beach_sand_natura", "kind": "paving", "x0": 34, "x1": 126, "z0": 42, "z1": 104, "elevation": TERRACE_Y},
    ]

    # Twin fairytale gatehouse pavilions at the north; open south Barcelona view
    parcels = [
        {"id": "guell_house_w", "x0": 26, "x1": 56, "z0": 14, "z1": 34, "floors": 3, "color": "#e5d0ad", "faces": ["+z", "+x"]},
        {"id": "guell_house_e", "x0": 104, "x1": 134, "z0": 14, "z1": 34, "floors": 3, "color": "#dfb98f", "faces": ["+z", "-x"]},
    ]

    # Serpentine south parapet guardrail framing the overlook balcony
    barriers = [
        {"id": "guell_balcony_w", "kind": "guardrail", "points": [[34, 104], [66, 104]], "y": TERRACE_Y, "height": 0.65},
        {"id": "guell_balcony_e", "kind": "guardrail", "points": [[94, 104], [126, 104]], "y": TERRACE_Y, "height": 0.65},
    ]

    props = [
        # Mosaic Dragon fountain kiosk at the center of the terrace entrance
        {"id": "dragon_kiosk", "kind": "kiosk", "x": 80, "z": 106, "y": Y},
        # Serpentine Trencadis mosaic benches along the overlook balcony
        {"id": "trencadis_bench_1", "kind": "bench", "x": 44, "z": 101, "y": TERRACE_Y},
        {"id": "trencadis_bench_2", "kind": "bench", "x": 58, "z": 101, "y": TERRACE_Y},
        {"id": "trencadis_bench_3", "kind": "bench", "x": 102, "z": 101, "y": TERRACE_Y},
        {"id": "trencadis_bench_4", "kind": "bench", "x": 116, "z": 101, "y": TERRACE_Y},
        # Hypostyle colonnade pillars & terrace lamps
        {"id": "guell_pillar_w", "kind": "lamppost", "x": 54, "z": 72, "y": TERRACE_Y, "height": 5.5},
        {"id": "guell_pillar_c", "kind": "lamppost", "x": 80, "z": 66, "y": TERRACE_Y, "height": 6.0},
        {"id": "guell_pillar_e", "kind": "lamppost", "x": 106, "z": 72, "y": TERRACE_Y, "height": 5.5},
        # Mediterranean palms & hillside pines
        {"id": "palm_guell_nw", "kind": "tree", "x": 42, "z": 50, "y": TERRACE_Y},
        {"id": "palm_guell_ne", "kind": "tree", "x": 118, "z": 50, "y": TERRACE_Y},
        {"id": "palm_guell_sw", "kind": "tree", "x": 22, "z": 96, "y": Y},
        {"id": "palm_guell_se", "kind": "tree", "x": 138, "z": 96, "y": Y},
        {"id": "guell_pine_w", "kind": "tree", "x": 20, "z": 56, "y": Y},
        {"id": "guell_pine_e", "kind": "tree", "x": 140, "z": 56, "y": Y},
        # Hillside flower beds, bins & terrace cafe
        {"id": "guell_bed_w", "kind": "flower_bed", "x": 56, "z": 52, "y": TERRACE_Y},
        {"id": "guell_bed_e", "kind": "flower_bed", "x": 104, "z": 52, "y": TERRACE_Y},
        {"id": "guell_bin_1", "kind": "bin", "x": 42, "z": 86, "y": TERRACE_Y},
        {"id": "guell_cafe_t1", "kind": "cafe_table", "x": 26, "z": 116, "y": Y},
        {"id": "guell_cafe_t2", "kind": "cafe_table", "x": 32, "z": 116, "y": Y},
        {"id": "guell_cup_1", "kind": "cup", "x": 26.1, "z": 116.0, "y": Y + 0.75},
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 74, "z": 86, "y": TERRACE_Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 76, "z": 86, "y": TERRACE_Y},
        # Clear switchback garden & terrace loop
        {"id": "route_0", "kind": "route", "label": "Natura west", "x": 48, "z": 86, "y": TERRACE_Y},
        {"id": "route_1", "kind": "route", "label": "Natura north-west", "x": 48, "z": 60, "y": TERRACE_Y},
        {"id": "route_2", "kind": "route", "label": "Gatehouse court", "x": 80, "z": 38, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Natura north-east", "x": 112, "z": 60, "y": TERRACE_Y},
        {"id": "route_4", "kind": "route", "label": "Natura east", "x": 112, "z": 86, "y": TERRACE_Y},
        {"id": "route_5", "kind": "route", "label": "Balcony return", "x": 80, "z": 86, "y": TERRACE_Y},
        # Pigeon flocks
        {"id": "pigeon_0", "kind": "flock", "label": "Natura west pigeons", "x": 68, "z": 76, "y": TERRACE_Y},
        {"id": "pigeon_1", "kind": "flock", "label": "Natura south pigeons", "x": 68, "z": 94, "y": TERRACE_Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Gatehouse pigeons", "x": 64, "z": 42, "y": TERRACE_Y},
        # Place labels
        {"id": "place_natura", "kind": "place", "label": "Plaça de la Natura", "x": 80, "z": 76, "y": TERRACE_Y},
        {"id": "place_dragon", "kind": "place", "label": "Escalinata del Drac", "x": 80, "z": 114, "y": Y},
        {"id": "place_pavilions", "kind": "place", "label": "Pavellons del Park Güell", "x": 80, "z": 24, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_parakeets", "kind": "poi", "label": "Parakeets' palm", "x": 47, "z": 55, "y": Y},
        {"id": "find_columns", "kind": "poi", "label": "Stairs down to the columns", "x": 80, "z": 91, "y": Y},
        {"id": "find_viaduct", "kind": "poi", "label": "Terrace edge by the viaduct", "x": 116, "z": 70, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_guell_s", "kind": "camera", "label": "Balcony cam", "x": 80, "z": 122, "y": 10.0},
        {"id": "cam_guell_nw", "kind": "camera", "label": "Natura NW cam", "x": 38, "z": 46, "y": 9.0},
        {"id": "cam_guell_ne", "kind": "camera", "label": "Natura NE cam", "x": 122, "z": 46, "y": 9.0},
        # Park tourists & NPC dog walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Terrace visitors W", "x": 46, "z": 92, "y": TERRACE_Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Terrace visitors E", "x": 114, "z": 92, "y": TERRACE_Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Park dog walker W", "x": 46, "z": 118, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Park dog walker E", "x": 114, "z": 118, "y": Y},
    ]

    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 160, "z0": 0, "z1": 140},
            "seaLevel": -2,
            "style": "park_guell",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "park_guell",
                "label": "Park Güell Mosaic Terraces",
                "bounds": {"x0": 0, "x1": 160, "z0": 0, "z1": 140},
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
