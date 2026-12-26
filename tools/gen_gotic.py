"""Generates data/layouts/gotic.json (M5 Season 1: third playable barri).

Barri Gòtic & Plaça Reial in TownMapV2 format (160 x 140 m, open south front):
  - Narrow medieval alleys (Carrer de Ferran, Carrer del Vidre, Carrer de Colom)
  - Arcaded Plaça Reial courtyard with central fountain, Gaudí lampposts,
    palms, terrace cafes, and pigeon flocks
  - Open south La Rambla promenade strip for the diorama overview
"""

from pathlib import Path

from barri_routes import drawn_walk, reverse_walk
from layout_json import compact
from street_life import dress

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "gotic.json"

# The third walk's corners (backlog 61): streets the first walk never takes.
FAR_WALK = [
    (108, 101),
    (115, 106),
    (127, 100),
    (128, 98),
    (130, 60),
    (128, 33),
    (126, 32),
    (105, 29),
    (83, 32),
    (82, 33),
    (80, 40),
    (68, 78),
]

# The street sweeper's way (docs/specs/chases.md): the alleys only, a wall close
# on either side, never the square. It starts where the human stands.
CHASE = [(29, 29), (131, 29), (131, 97)]
CHASE_START = (29, 84)

Y = 0.15  # stone paving elevation (m)


def build() -> dict:
    surfaces = [
        # Plaça Reial courtyard
        {"id": "placa_reial", "kind": "paving", "x0": 46, "x1": 114, "z0": 44, "z1": 98, "elevation": Y},
        # Medieval alleys
        {"id": "carrer_ferran", "kind": "paving", "x0": 14, "x1": 146, "z0": 24, "z1": 34, "elevation": Y},
        {"id": "carrer_vidre", "kind": "paving", "x0": 75, "x1": 85, "z0": 34, "z1": 44, "elevation": Y},
        {"id": "carrer_colom", "kind": "paving", "x0": 24, "x1": 34, "z0": 34, "z1": 100, "elevation": Y},
        {"id": "carrer_escudellers", "kind": "paving", "x0": 126, "x1": 136, "z0": 34, "z1": 100, "elevation": Y},
        # Open south La Rambla promenade edge
        {"id": "rambla_promenade", "kind": "paving", "x0": 14, "x1": 146, "z0": 98, "z1": 126, "elevation": Y},
    ]

    # Medieval Gòtic blocks framing Plaça Reial; open south front (z > 98)
    parcels = [
        {"id": "gotic_n_west", "x0": 14, "x1": 75, "z0": 10, "z1": 24, "floors": 5, "color": "#d4b496", "faces": ["+z"]},
        {"id": "gotic_n_east", "x0": 85, "x1": 146, "z0": 10, "z1": 24, "floors": 5, "color": "#cfa67e", "faces": ["+z"]},
        {"id": "reial_n_west", "x0": 34, "x1": 75, "z0": 34, "z1": 44, "floors": 4, "color": "#e2c59f", "faces": ["+z", "-z", "+x", "-x"]},
        {"id": "reial_n_east", "x0": 85, "x1": 126, "z0": 34, "z1": 44, "floors": 4, "color": "#dcc29c", "faces": ["+z", "-z", "+x", "-x"]},
        {"id": "reial_west", "x0": 34, "x1": 46, "z0": 44, "z1": 98, "floors": 4, "color": "#d9b48f", "faces": ["+x", "-x", "+z"]},
        {"id": "reial_east", "x0": 114, "x1": 126, "z0": 44, "z1": 98, "floors": 4, "color": "#dfc39c", "faces": ["-x", "+x", "+z"]},
        {"id": "gotic_far_w", "x0": 14, "x1": 24, "z0": 34, "z1": 98, "floors": 5, "color": "#cfa07a", "faces": ["+x", "+z"]},
        {"id": "gotic_far_e", "x0": 136, "x1": 146, "z0": 34, "z1": 98, "floors": 5, "color": "#d6ab83", "faces": ["-x", "+z"]},
    ]

    props = [
        # Central Plaça Reial fountain (the basin is the solid) & twin Gaudí lampposts
        {"id": "reial_fountain", "kind": "fountain", "x": 80, "z": 71, "y": Y},
        {"id": "gaudi_lamp_w", "kind": "lamppost", "variant": "gaudi", "x": 68, "z": 71, "y": Y, "height": 5.8},
        {"id": "gaudi_lamp_e", "kind": "lamppost", "variant": "gaudi", "x": 92, "z": 71, "y": Y, "height": 5.8},
        # Plaça Reial courtyard palms
        {"id": "palm_reial_nw", "kind": "tree", "x": 58, "z": 54, "y": Y},
        {"id": "palm_reial_ne", "kind": "tree", "x": 102, "z": 54, "y": Y},
        {"id": "palm_reial_sw", "kind": "tree", "x": 58, "z": 88, "y": Y},
        {"id": "palm_reial_se", "kind": "tree", "x": 102, "z": 88, "y": Y},
        # Courtyard terrace cafes
        {"id": "reial_cafe_t1", "kind": "cafe_table", "x": 52, "z": 66, "y": Y},
        {"id": "reial_cafe_t2", "kind": "cafe_table", "x": 52, "z": 74, "y": Y},
        {"id": "reial_cafe_t3", "kind": "cafe_table", "x": 108, "z": 66, "y": Y},
        {"id": "reial_cafe_t4", "kind": "cafe_table", "x": 108, "z": 74, "y": Y},
        {"id": "reial_cafe_c1", "kind": "cafe_chair", "x": 53.3, "z": 66, "y": Y},
        {"id": "reial_cafe_c2", "kind": "cafe_chair", "x": 106.7, "z": 74, "y": Y},
        # Benches, bins, bollards & flower beds
        {"id": "reial_bench_n", "kind": "bench", "x": 72, "z": 50, "y": Y},
        {"id": "reial_bench_s", "kind": "bench", "x": 88, "z": 92, "y": Y},
        {"id": "reial_bed_w", "kind": "flower_bed", "x": 66, "z": 58, "y": Y},
        {"id": "reial_bed_e", "kind": "flower_bed", "x": 94, "z": 84, "y": Y},
        {"id": "reial_bin_1", "kind": "bin", "x": 50, "z": 92, "y": Y},
        # La Rambla promenade lamps, trees & bollards
        {"id": "rambla_tree_1", "kind": "tree", "x": 38, "z": 116, "y": Y},
        {"id": "rambla_tree_2", "kind": "tree", "x": 80, "z": 116, "y": Y},
        {"id": "rambla_tree_3", "kind": "tree", "x": 122, "z": 116, "y": Y},
        {"id": "rambla_lamp_1", "kind": "lamppost", "x": 58, "z": 116, "y": Y},
        {"id": "rambla_lamp_2", "kind": "lamppost", "x": 102, "z": 116, "y": Y},
        # The bollards that rise out of Carrer de Ferran, across the walk's line
        # (docs/specs/pilones.md)
        *[{"id": f"ferran_pilona_{n}", "kind": "pilona", "x": 48, "z": z, "y": Y} for n, z in enumerate((26.6, 29, 31.4), 1)],
        {"id": "rambla_bollard_1", "kind": "bollard", "x": 76, "z": 100, "y": Y},
        {"id": "rambla_bollard_2", "kind": "bollard", "x": 84, "z": 100, "y": Y},
        # Loose cafe props
        {"id": "reial_cup_1", "kind": "cup", "x": 52.1, "z": 66.0, "y": Y + 0.75},
        {"id": "reial_bot_1", "kind": "bottle", "x": 108.1, "z": 74.0, "y": Y + 0.75},
    ]

    anchors = [
        {"id": "spawn_dog", "kind": "start", "label": "Start dog", "x": 74, "z": 82, "y": Y},
        {"id": "spawn_human", "kind": "start", "label": "Start human", "x": 76, "z": 82, "y": Y},
        # Clear courtyard & alley loop
        {"id": "route_0", "kind": "route", "label": "Reial south-west", "x": 64, "z": 82, "y": Y},
        {"id": "route_1", "kind": "route", "label": "Reial north-west", "x": 64, "z": 62, "y": Y},
        {"id": "route_2", "kind": "route", "label": "Carrer del Vidre", "x": 80, "z": 46, "y": Y},
        {"id": "route_3", "kind": "route", "label": "Carrer de Ferran", "x": 80, "z": 29, "y": Y},
        {"id": "route_4", "kind": "route", "label": "Ferran west", "x": 29, "z": 29, "y": Y},
        {"id": "route_5", "kind": "route", "label": "Carrer de Colom", "x": 29, "z": 106, "y": Y},
        {"id": "route_6", "kind": "route", "label": "La Rambla", "x": 96, "z": 106, "y": Y},
        {"id": "route_7", "kind": "route", "label": "Reial return", "x": 96, "z": 78, "y": Y},
        # Pigeon flocks
        {"id": "pigeon_0", "kind": "flock", "label": "Reial fountain pigeons", "x": 74, "z": 60, "y": Y},
        {"id": "pigeon_1", "kind": "flock", "label": "Reial south pigeons", "x": 73, "z": 88, "y": Y},
        {"id": "pigeon_2", "kind": "flock", "label": "Rambla pigeons", "x": 68, "z": 112, "y": Y},
        # Place labels
        {"id": "place_reial", "kind": "place", "label": "Plaça Reial", "x": 80, "z": 71, "y": Y},
        {"id": "place_ferran", "kind": "place", "label": "Carrer de Ferran", "x": 80, "z": 29, "y": Y},
        {"id": "place_vidre", "kind": "place", "label": "Carrer del Vidre", "x": 80, "z": 39, "y": Y},
        {"id": "place_rambla", "kind": "place", "label": "La Rambla", "x": 80, "z": 112, "y": Y},
        # Llista hidden finds (docs/specs/llista.md): off the route, in reach of the leash.
        {"id": "find_herbalist", "kind": "poi", "label": "Herbalist on Carrer del Vidre", "x": 83, "z": 38, "y": Y},
        {"id": "find_flower_stall", "kind": "poi", "label": "Flower stall on La Rambla", "x": 60, "z": 110, "y": Y},
        {"id": "find_water_bowl", "kind": "poi", "label": "Water bowl on Carrer de Colom", "x": 31, "z": 66, "y": Y},
        # Surveillance camera mounts
        {"id": "cam_reial_nw", "kind": "camera", "label": "Plaça Reial NW cam", "x": 50, "z": 48, "y": 9.0},
        {"id": "cam_reial_se", "kind": "camera", "label": "Plaça Reial SE cam", "x": 110, "z": 94, "y": 9.0},
        {"id": "cam_ferran", "kind": "camera", "label": "Carrer de Ferran cam", "x": 60, "z": 29, "y": 8.5},
        {"id": "cam_rambla", "kind": "camera", "label": "La Rambla cam", "x": 80, "z": 122, "y": 9.0},
        # Crowd walkers
        {"id": "crowd_ped_a_0", "kind": "crowd", "label": "Reial walkers west", "x": 62, "z": 78, "y": Y},
        {"id": "crowd_ped_a_1", "kind": "crowd", "label": "Reial walkers east", "x": 98, "z": 78, "y": Y},
        {"id": "crowd_walker_a_0", "kind": "crowd", "label": "Rambla dog walker W", "x": 36, "z": 108, "y": Y},
        {"id": "crowd_walker_a_1", "kind": "crowd", "label": "Rambla dog walker E", "x": 124, "z": 108, "y": Y},
    ]

    anchors += drawn_walk(anchors, FAR_WALK)
    anchors += reverse_walk(anchors)
    x, z = CHASE_START
    anchors += [
        {"id": "chase_human", "kind": "start", "label": "Start human, the chase", "x": x, "z": z, "y": Y},
        {"id": "chase_dog", "kind": "start", "label": "Start dog, the chase", "x": x, "z": z - 2, "y": Y},
    ]
    anchors += drawn_walk(anchors, CHASE, "chase", "Chase")

    return {
        "manifest": {
            "version": 2,
            "units": "meters",
            "worldBounds": {"x0": 0, "x1": 160, "z0": 0, "z1": 140},
            "seaLevel": -2,
            "style": "gotic",
            "groundY": 0,
            "tracks": [],
            "districtRefs": [],
        },
        "districts": [
            {
                "id": "gotic",
                "label": "Barri Gòtic & Plaça Reial",
                "bounds": {"x0": 0, "x1": 160, "z0": 0, "z1": 140},
                "surfaces": surfaces,
                "roads": [],
                "parcels": parcels,
                "barriers": [],
                "crossings": [],
                "props": props,
                "anchors": anchors,
            }
        ],
    }


def main() -> None:
    OUT.write_text(compact(dress(build())) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
