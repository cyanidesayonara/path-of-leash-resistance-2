"""Generates data/layouts/dollhouse_gracia.json (docs/specs/dollhouse.md).

First playable 2.5D Dollhouse Cross-Section stage ("Escala i Tendals" — Gràcia
Apartment Block):
  - 5-storey Gràcia apartment backdrop along z = [0, 8], open south cut-away
  - 4 playable tiers: y = 0.15 (street), 3.35 (Tier 1), 6.55 (Tier 2), 9.75 (Rooftop)
  - Full 4.2 m playable Z depth (z = [8.0, 12.2]) on every balcony deck for whirls
  - East & West switchback scaffolding staircases connecting Tiers 0 -> 1 -> 2 -> 3
    (rise = 0.16 m <= STEP_UP, deck = true so lower leashes never snag)
  - Wrappable poles on Tiers 1, 2, and 3 at z = 9.8
  - Loose flower pots and cardboard boxes along front ledges (z = 11.9)
  - Overhead laundry garland across Tier 2
  - Rooftop pigeon flock and flower bed on Tier 3
  - Sloped drop=true, slide_boost=1.5 awnings:
      * East Tier 1 -> Street express awning
      * West Grand Awning Cascade (Tier 3 -> Tier 2 -> Tier 1 -> Street)
"""

from pathlib import Path

from layout_json import compact
from layout_parts import RISE, anchor, block, ground, layout, prop, row

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "dollhouse_gracia.json"

TIERS = (0.15, 3.35, 6.55, 9.75)  # street, 1st, 2nd, rooftop (3.2 m per tier)
HALF_STEPS = 10  # 10 * 0.16 m = 1.60 m per switchback half-flight
TREAD = 0.50  # 10 * 0.50 m = 5.0 m run per half-flight

BOUNDS_X = (0.0, 56.0)
BOUNDS_Z = (0.0, 26.0)
DECK_X = (10.0, 46.0)
DECK_Z = (8.0, 12.2)  # 4.2 m depth >= 3.6 m minimum for full whirls


def stair_flight(sid: str, x: tuple, z: tuple, low: float, up: str) -> dict:
    """One elevated switchback scaffolding half-flight (deck=True)."""
    return ground(
        sid,
        x,
        z,
        round(low, 2),
        deck=True,
        stairs={"steps": HALF_STEPS, "rise": RISE, "tread": TREAD, "up": up},
    )


def scaffolding_stairs() -> list[dict]:
    """East (x=[46, 54]) and West (x=[2, 10]) switchback scaffolding stair towers."""
    out: list[dict] = []
    for t in range(3):
        lo = TIERS[t]
        mid = round(lo + HALF_STEPS * RISE, 2)
        tag = f"{t}{t + 1}"
        # East switchback: north lane climbs east (46->51), landing (51->54), south lane climbs west (51->46)
        out.append(stair_flight(f"dh_stair_e{tag}a", (46.0, 51.0), (8.0, 10.1), lo, "e"))
        out.append(ground(f"dh_land_e{tag}", (51.0, 54.0), (8.0, 12.2), mid, deck=True))
        out.append(stair_flight(f"dh_stair_e{tag}b", (46.0, 51.0), (10.1, 12.2), mid, "w"))
        # West switchback: north lane climbs west (10->5), landing (2->5), south lane climbs east (5->10)
        out.append(stair_flight(f"dh_stair_w{tag}a", (5.0, 10.0), (8.0, 10.1), lo, "w"))
        out.append(ground(f"dh_land_w{tag}", (2.0, 5.0), (8.0, 12.2), mid, deck=True))
        out.append(stair_flight(f"dh_stair_w{tag}b", (5.0, 10.0), (10.1, 12.2), mid, "e"))
    return out


def sloped_awnings() -> list[dict]:
    """Sloped drop=True, slide_boost=1.5 awnings (East express + West Grand Cascade)."""
    return [
        # East Express Awning: Tier 1 south edge (z=12.2, y=3.35) down to street lip (z=16.6, y=0.65)
        ground(
            "dh_awning_t1_street",
            (34.0, 39.0),
            (12.2, 16.6),
            2.0,
            deck=True,
            drop=True,
            grade={"axis": "z", "at0": 3.35, "at1": 0.65, "slide_boost": 1.5},
        ),
        # West Grand Awning Cascade: Tier 3 -> Tier 2 -> Tier 1 -> Street
        ground(
            "dh_awning_cascade_3",
            (16.0, 22.0),
            (12.2, 15.0),
            8.4,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 7.05, "at1": 9.75, "slide_boost": 1.5},
        ),
        ground(
            "dh_awning_cascade_2",
            (11.0, 17.0),
            (12.2, 15.0),
            5.2,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 3.85, "at1": 6.55, "slide_boost": 1.5},
        ),
        ground(
            "dh_awning_cascade_1",
            (10.0, 16.5),
            (12.2, 15.0),
            2.0,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 3.35, "at1": 0.65, "slide_boost": 1.5},
        ),
    ]


def surfaces() -> list[dict]:
    return [
        # Tier 0: open Gràcia street below the facade
        ground("dh_street", BOUNDS_X, (8.0, 22.0), TIERS[0]),
        # Tiers 1, 2, 3: open cut-away balconies with drop edges
        ground("dh_tier1", DECK_X, DECK_Z, TIERS[1], deck=True, drop=True),
        ground("dh_tier2", DECK_X, DECK_Z, TIERS[2], deck=True, drop=True),
        ground("dh_tier3", DECK_X, DECK_Z, TIERS[3], deck=True, drop=True),
        *scaffolding_stairs(),
        *sloped_awnings(),
    ]


def parcels() -> list[dict]:
    """5-storey Gràcia apartment block backdrop along z=[0, 8]."""
    return [
        block("dh_bldg_w", (4.0, 20.0), (0.0, 8.0), TIERS[0], 5.0, "#e2c39c", "s"),
        block("dh_bldg_c", (20.0, 36.0), (0.0, 8.0), TIERS[0], 5.0, "#d8a882", "s"),
        block("dh_bldg_e", (36.0, 52.0), (0.0, 8.0), TIERS[0], 5.0, "#e6cfa8", "s"),
    ]


def props() -> list[dict]:
    t0, t1, t2, t3 = TIERS
    return [
        # Tier 0 (Street) furniture, clear of route and awning drop zones
        prop("dh_lamp_street_w", "lamppost", 12.0, 17.5, t0),
        prop("dh_lamp_street_e", "lamppost", 40.0, 17.5, t0),
        prop("dh_bench_street", "bench", 28.0, 19.0, t0),
        prop("dh_bin_street", "bin", 34.0, 19.0, t0),
        prop("dh_tree_street_w", "tree", 5.5, 19.0, t0),
        prop("dh_tree_street_e", "tree", 50.5, 19.0, t0),
        # Tier 1 (y = 3.35): wrappable poles at z = 9.8 + loose ledge props
        prop("dh_pole_t1_w", "lamppost", 20.0, 9.8, t1, height=2.7),
        prop("dh_pole_t1_e", "lamppost", 32.0, 9.8, t1, height=2.7),
        prop("dh_bench_t1", "bench", 26.0, 8.8, t1),
        *row("dh_pot_t1", "flower_pot", t1, (15.0, 11.9), (24.5, 11.9), (30.0, 11.9)),
        prop("dh_box_t1", "cardboard_box", 41.5, 11.9, t1),
        # Tier 2 (y = 6.55): wrappable poles at z = 9.8 + overhead laundry garland + loose props
        prop("dh_pole_t2_c", "lamppost", 26.0, 9.8, t2, height=2.7),
        prop("dh_pole_t2_e", "bollard", 38.0, 9.8, t2),
        prop("dh_laundry_t2", "garland", 18.0, 10.6, t2, to=[34.0, 10.6], height=2.5),
        *row("dh_pot_t2", "flower_pot", t2, (19.0, 11.9), (29.5, 11.9), (35.0, 11.9)),
        prop("dh_box_t2", "cardboard_box", 22.5, 11.9, t2),
        # Tier 3 (Rooftop, y = 9.75): wrappable poles, flower bed, bench, loose ledge props
        prop("dh_pole_t3_c", "lamppost", 28.0, 9.8, t3),
        prop("dh_pole_t3_e", "lamppost", 40.0, 9.8, t3),
        prop("dh_bed_roof", "flower_bed", 34.0, 9.2, t3),
        prop("dh_bench_roof", "bench", 17.0, 8.8, t3),
        *row("dh_pot_t3", "flower_pot", t3, (15.0, 11.9), (25.0, 11.9), (35.0, 11.9)),
        prop("dh_box_t3", "cardboard_box", 42.0, 11.9, t3),
    ]


def anchors() -> list[dict]:
    t0, t1, t2, t3 = TIERS
    # Human climbs Street -> East Stairs -> Tier 1 -> West Stairs -> Tier 2 -> East Stairs -> Rooftop
    waypoints = [
        (26.0, 14.5, t0),
        (45.0, 14.5, t0),
        (45.0, 9.0, t0),
        (52.0, 9.0, round(t0 + HALF_STEPS * RISE, 2)),
        (52.0, 11.1, round(t0 + HALF_STEPS * RISE, 2)),
        (44.5, 11.1, t1),
        (11.0, 11.1, t1),
        (11.0, 9.0, t1),
        (3.0, 9.0, round(t1 + HALF_STEPS * RISE, 2)),
        (3.0, 11.1, round(t1 + HALF_STEPS * RISE, 2)),
        (11.0, 11.1, t2),
        (44.5, 11.1, t2),
        (44.5, 9.0, t2),
        (52.0, 9.0, round(t2 + HALF_STEPS * RISE, 2)),
        (52.0, 11.1, round(t2 + HALF_STEPS * RISE, 2)),
        (44.5, 11.1, t3),
        (22.0, 11.1, t3),
    ]
    out = [
        anchor("spawn_dog", "spawn", "Dog start", 22.0, 14.5, t0),
        anchor("spawn_human", "spawn", "Human start", 19.0, 14.5, t0),
        anchor("roof_terrace", "poi", "Rooftop terrace", 22.0, 10.8, t3),
        anchor("flock_roof_w", "flock", "Rooftop pigeons west", 12.6, 10.2, t3),
        anchor("flock_street", "flock", "Street pigeons", 28.0, 22.0, t0),
        anchor("place_street", "place", "Carrer de Gràcia", 28.0, 16.0, t0),
        anchor("place_roof", "place", "Terrat", 28.0, 10.6, t3),
        # Floating L-E-A-S-H letters across tiers and mid-slide on the awning cascade
        anchor("letter_l", "letter", "L", 32.0, 14.5, t0),
        anchor("letter_e", "letter", "E", 26.0, 10.8, t1),
        anchor("letter_a", "letter", "A", 26.0, 10.8, t2),
        anchor("letter_s", "letter", "S", 28.0, 10.8, t3),
        anchor("letter_h", "letter", "H", 14.0, 13.6, 5.2),
    ]
    for i, (x, z, y) in enumerate(waypoints):
        out.append(anchor(f"route_{i}", "route", f"Step {i}", x, z, y))
    return out


def build() -> dict:
    doc = layout(
        "dollhouse_gracia",
        "Escala i Tendals",
        "gracia",
        BOUNDS_X,
        BOUNDS_Z,
        {
            "surfaces": surfaces(),
            "parcels": parcels(),
            "props": props(),
            "anchors": anchors(),
        },
    )
    doc["manifest"]["camera"] = {
        "mode": "side_lock",
        "yaw_deg": 0.0,
        "pitch_deg": 7.0,
        "fov_deg": 42.0,
        "dist_min": 13.0,
        "dist_max": 22.0,
        "whirl_zoom": 2.0,
        "z_center": 10.6,
        "bounds_x": [8.0, 48.0],
        "bounds_y": [1.5, 11.5],
    }
    return doc


def main() -> None:
    OUT.write_text(compact(build()), encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
