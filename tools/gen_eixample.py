"""Generates data/layouts/eixample.json (M5 Season 1: fourth playable barri).

Dreta de l'Eixample Superilla in TownMapV2 format (180 x 150 m, open south):
  - Iconic Eixample blocks with stepped xamfrà (chamfered corner) setbacks
    framing the pedestrianized Superilla Consell de Cent x Enric Granados plaza
  - Wide tree-lined Panot boulevards, timber superilla benches & planters,
    corner modernista cafe terraces, and a live south Carrer d'Aragó avenue
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "eixample.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (90, 118),
    (20, 116),
    (150, 116),
    (124, 110),
    (123, 109),
    (90, 20),
    (86, 59),
    (86, 96),
    (88, 100),
]

Y = 0.15  # Panot sidewalk & superilla plaza elevation (m)


def build() -> dict:
    surfaces = [
        # Pedestrianized Superilla intersection + wide Eixample boulevards
        {"id": "superilla_core", "kind": "paving", "x0": 54, "x1": 126, "z0": 44, "z1": 108, "elevation": Y},
        {"id": "consell_de_cent", "kind": "paving", "x0": 12, "x1": 168, "z0": 62, "z1": 90, "elevation": Y},
        {"id": "enric_granados", "kind": "paving", "x0": 72, "x1": 108, "z0": 12, "z1": 126, "elevation": Y},
        {"id": "arago_promenade", "kind": "paving", "x0": 12, "x1": 168, "z0": 108, "z1": 126, "elevation": Y},
    ]

    roads = [
        {
            "id": "carrer_arago",
            "name": "Carrer d'Aragó",
            "points": [[12, 132], [168, 132]],
            "carriagewayWidth": 8,
            "sidewalkLeft": 0,
            "sidewalkRight": 4,
            "curbHeight": Y,
        }
    ]

    # Four Eixample blocks with xamfrà corner setbacks facing the Superilla;
    # south blocks sit north of z=108 so the diorama front stays open.
    parcels = [
        # NW Eixample block (stepped xamfrà setback at SE corner)
        {"id": "eix_nw_main", "x0": 12, "x1": 54, "z0": 12, "z1": 62, "floors": 5, "color": "#e2c59f", "faces": ["+x", "+z"]},
        {"id": "eix_nw_wing", "x0": 54, "x1": 72, "z0": 12, "z1": 44, "floors": 5, "color": "#e7d3b3", "faces": ["+x", "+z"]},
        # NE Eixample block (stepped xamfrà setback at SW corner)
        {"id": "eix_ne_main", "x0": 126, "x1": 168, "z0": 12, "z1": 62, "floors": 5, "color": "#d9b48f", "faces": ["-x", "+z"]},
        {"id": "eix_ne_wing", "x0": 108, "x1": 126, "z0": 12, "z1": 44, "floors": 5, "color": "#dfc39c", "faces": ["-x", "+z"]},
        # SW & SE side blocks framing Consell de Cent
        {"id": "eix_sw_block", "x0": 12, "x1": 54, "z0": 90, "z1": 108, "floors": 4, "color": "#dcc29c", "faces": ["+x", "-z", "+z"]},
        {"id": "eix_se_block", "x0": 126, "x1": 168, "z0": 90, "z1": 108, "floors": 4, "color": "#cfa67e", "faces": ["-x", "-z", "+z"]},
    ]

    props = [
        # Central Superilla plaza: modernista lamp, planters, benches & kiosk
        {"id": "superilla_lamp_c", "kind": "lamppost", "x": 90, "z": 76, "y": Y, "height": 6.0},
        {"id": "superilla_kiosk", "kind": "kiosk", "x": 68, "z": 54, "y": Y},
        {"id": "superilla_planter_nw", "kind": "flower_bed", "x": 76, "z": 66, "y": Y},
        {"id": "superilla_planter_ne", "kind": "flower_bed", "x": 104, "z": 66, "y": Y},
        {"id": "superilla_planter_sw", "kind": "flower_bed", "x": 76, "z": 86, "y": Y},
        {"id": "superilla_planter_se", "kind": "flower_bed", "x": 104, "z": 86, "y": Y},
        {"id": "superilla_bench_n", "kind": "bench", "x": 90, "z": 58, "y": Y},
        {"id": "superilla_bench_s", "kind": "bench", "x": 90, "z": 94, "y": Y},
        # Enric Granados boulevard plane trees
        {"id": "granados_tree_nw", "kind": "tree", "x": 76, "z": 32, "y": Y},
        {"id": "granados_tree_ne", "kind": "tree", "x": 104, "z": 32, "y": Y},
        {"id": "granados_tree_sw", "kind": "tree", "x": 76, "z": 104, "y": Y},
        {"id": "granados_tree_se", "kind": "tree", "x": 104, "z": 104, "y": Y},
        # Consell de Cent boulevard trees & lamps
        {"id": "consell_tree_w1", "kind": "tree", "x": 30, "z": 68, "y": Y},
        {"id": "consell_tree_w2", "kind": "tree", "x": 30, "z": 84, "y": Y},
        {"id": "consell_tree_e1", "kind": "tree", "x": 150, "z": 68, "y": Y},
        {"id": "consell_tree_e2", "kind": "tree", "x": 150, "z": 84, "y": Y},
        {"id": "consell_lamp_w", "kind": "lamppost", "x": 48, "z": 76, "y": Y},
        {"id": "consell_lamp_e", "kind": "lamppost", "x": 132, "z": 76, "y": Y},
        # Xamfra NE terrace cafe
        {"id": "xamfra_t1", "kind": "cafe_table", "x": 114, "z": 52, "y": Y},
        {"id": "xamfra_t2", "kind": "cafe_table", "x": 120, "z": 52, "y": Y},
        {"id": "xamfra_t3", "kind": "cafe_table", "x": 114, "z": 58, "y": Y},
        {"id": "xamfra_c1", "kind": "cafe_chair", "x": 114, "z": 53.3, "y": Y},
        {"id": "xamfra_c2", "kind": "cafe_chair", "x": 120, "z": 53.3, "y": Y},
        # Bollards & bins along Aragó kerb
        {"id": "arago_bollard_1", "kind": "bollard", "x": 78, "z": 125, "y": Y},
        {"id": "arago_bollard_2", "kind": "bollard", "x": 90, "z": 125, "y": Y},
        {"id": "arago_bollard_3", "kind": "bollard", "x": 102, "z": 125, "y": Y},
        {"id": "eix_bin_1", "kind": "bin", "x": 62, "z": 96, "y": Y},
        # Loose cafe props
        {"id": "xamfra_cup_1", "kind": "cup", "x": 114.1, "z": 52.0, "y": Y + 0.75},
        {"id": "xamfra_bot_1", "kind": "bottle", "x": 120.1, "z": 52.0, "y": Y + 0.75},
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 82, "z": 96, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 84, "z": 96, "y": Y},
        # Clear octagonal superilla loop
        {"id": "route_0", "kind": "route", "label": "Superilla west", "x": 64, "z": 80, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Consell west", "x": 40, "z": 76, "y": Y},
        {"id": "route_2", "kind": "route", "label": "Xamfra NW", "x": 64, "z": 62, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Enric Granados north", "x": 90, "z": 36, "y": Y},
        {"id": "route_4", "kind": "route", "label": "Xamfra NE", "x": 112, "z": 62, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Consell east", "x": 140, "z": 76, "y": Y},
        {"id": "route_6", "kind": "route", "label": "Superilla south", "x": 112, "z": 96, "y": Y},
        {"id": "route_7", "kind": "route", "label": "Return south", "x": 84, "z": 96, "y": Y},
        # Pigeon flocks (clear line of sight between perches)
        {"id": "pigeon_0", "kind": "flock", "label": "Superilla north pigeons", "x": 84, "z": 66, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "Superilla south pigeons", "x": 84, "z": 86, "y": Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Granados pigeons", "x": 86, "z": 48, "y": Y},
        # Place labels
        {"id": "place_superilla", "kind": "place", "label": "Superilla Consell de Cent", "x": 90, "z": 76, "y": Y},
        {"id": "place_granados", "kind": "place", "label": "Carrer d'Enric Granados", "x": 90, "z": 32, "y": Y},
        {"id": "place_consell", "kind": "place", "label": "Carrer del Consell de Cent", "x": 40, "z": 76, "y": Y},
        {"id": "place_arago", "kind": "place", "label": "Carrer d'Aragó", "x": 90, "z": 120, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_chess", "kind": "poi", "label": "Superilla chess tables", "x": 100, "z": 99, "y": Y},
        {"id": "find_xamfra", "kind": "poi", "label": "West end of Consell de Cent", "x": 36, "z": 72, "y": Y},
        {"id": "find_courtyard", "kind": "poi", "label": "Block garden gate", "x": 104, "z": 46, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_sup_nw", "kind": "camera", "label": "Superilla NW cam", "x": 58, "z": 48, "y": 9.5},
        {"id": "cam_sup_se", "kind": "camera", "label": "Superilla SE cam", "x": 122, "z": 102, "y": 9.5},
        {"id": "cam_granados", "kind": "camera", "label": "Enric Granados cam", "x": 90, "z": 22, "y": 9.0},
        {"id": "cam_arago", "kind": "camera", "label": "Aragó cam", "x": 90, "z": 122, "y": 9.0},
        # Live Aragó traffic hazards
        {"id": "hazard_scooter_0", "kind": "hazard", "label": "Aragó scooter W", "x": 20, "z": 130.5, "y": 0.0},
        {"id": "hazard_scooter_1", "kind": "hazard", "label": "Aragó scooter E", "x": 160, "z": 130.5, "y": 0.0},
        {"id": "hazard_bike_0", "kind": "hazard", "label": "Aragó bike W", "x": 20, "z": 128.8, "y": 0.0},
        {"id": "hazard_bike_1", "kind": "hazard", "label": "Aragó bike E", "x": 160, "z": 128.8, "y": 0.0},
        # Superilla pedestrians & NPC dog walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Superilla walkers W", "x": 52, "z": 80, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Superilla walkers E", "x": 128, "z": 80, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Granados dog walker N", "x": 86, "z": 28, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Granados dog walker S", "x": 86, "z": 52, "y": Y},
    ]

    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 180, "z0": 0, "z1": 150},
            "seaLevel": -2,
            "style": "eixample",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "eixample",
                "label": "Dreta de l'Eixample (Superilla)",
                "bounds": {"x0": 0, "x1": 180, "z0": 0, "z1": 150},
                "surfaces": surfaces,
                "roads": roads,
                "parcels": parcels,
                "barriers": [],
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
