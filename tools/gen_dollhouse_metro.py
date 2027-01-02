"""Generates data/layouts/dollhouse_metro.json (docs/specs/dollhouse.md).

Third playable 2.5D Dollhouse Cross-Section stage ("Rush Hour Shaft" —
Metro Escalator Shaft):
  - 3-level descending cross-section: Ticket Hall (y=6.55) -> Concourse (y=3.35)
    -> Metro Platform (y=0.15)
  - Full 4.2 m playable Z depth (z = [8.0, 12.2]) on upper decks for whirls
  - Express descending escalators using sloped grade + slide_boost=1.85
  - Parallel East & West switchback staircases for safe human autopilot descent
  - Metro signage, turnstile gates, ticket kiosk, rail barrier lanes, rush-hour
    commuter crowds across all 3 tiers, loose safety cones, and a platform pickpocket.
"""

from pathlib import Path

from layout_json import compact
from layout_parts import RISE, anchor, block, ground, layout, prop, row, wall

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "dollhouse_metro.json"

TIERS = (0.15, 3.35, 6.55)  # Platform, Concourse, Ticket Hall (3.2 m per tier)
HALF_STEPS = 10
TREAD = 0.50

BOUNDS_X = (0.0, 62.0)
BOUNDS_Z = (0.0, 26.0)
DECK_X = (10.0, 52.0)
DECK_Z = (8.0, 12.2)


def stand(aid: str, label: str, x: float, z: float, y: float, yaw: float = 0.0) -> dict:
    """A waiting commuter on the platform or ticket hall."""
    return {"id": aid, "kind": "stand", "label": label, "x": x, "z": z, "y": round(y, 2), "yaw": yaw}


def stair_flight(sid: str, x: tuple, z: tuple, low: float, up: str) -> dict:
    """One elevated switchback station staircase half-flight (deck=True)."""
    return ground(
        sid,
        x,
        z,
        round(low, 2),
        deck=True,
        stairs={"steps": HALF_STEPS, "rise": RISE, "tread": TREAD, "up": up},
    )


def station_stairs() -> list[dict]:
    """East (x=[52, 60]) and West (x=[2, 10]) switchback stairs across 3 station levels."""
    out: list[dict] = []
    for t in range(2):
        lo = TIERS[t]
        mid = round(lo + HALF_STEPS * RISE, 2)
        tag = f"{t}{t + 1}"
        out.append(stair_flight(f"mt_stair_e{tag}a", (52.0, 57.0), (8.0, 10.1), lo, "e"))
        out.append(ground(f"mt_land_e{tag}", (57.0, 60.0), (8.0, 12.2), mid, deck=True))
        out.append(stair_flight(f"mt_stair_e{tag}b", (52.0, 57.0), (10.1, 12.2), mid, "w"))
        out.append(stair_flight(f"mt_stair_w{tag}a", (5.0, 10.0), (8.0, 10.1), lo, "w"))
        out.append(ground(f"mt_land_w{tag}", (2.0, 5.0), (8.0, 12.2), mid, deck=True))
        out.append(stair_flight(f"mt_stair_w{tag}b", (5.0, 10.0), (10.1, 12.2), mid, "e"))
    return out


def escalators() -> list[dict]:
    """Express descending escalators (drop=True, slide_boost=1.85) from Hall -> Platform."""
    return [
        # Ticket Hall -> Concourse express down-escalator
        ground(
            "mt_escalator_21",
            (36.0, 44.0),
            (12.2, 15.2),
            5.2,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 6.55, "at1": 3.85, "slide_boost": 1.85},
        ),
        # Concourse -> Platform express down-escalator
        ground(
            "mt_escalator_10",
            (16.0, 24.0),
            (12.2, 15.2),
            2.0,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 3.35, "at1": 0.65, "slide_boost": 1.85},
        ),
    ]


def surfaces() -> list[dict]:
    t0, t1, t2 = TIERS
    return [
        ground("mt_platform", (2.0, 60.0), (8.0, 25.0), t0),
        ground("mt_concourse", DECK_X, DECK_Z, t1, deck=True, drop=True),
        ground("mt_hall", DECK_X, DECK_Z, t2, deck=True, drop=True),
        *station_stairs(),
        *escalators(),
    ]


def parcels() -> list[dict]:
    """Cut-away tiled metro shaft wall along z=[0, 8]."""
    t0 = TIERS[0]
    return [
        block("mt_wall_w", (2.0, 22.0), (0.0, 8.0), t0, 4.0, "#cfd6db", "s"),
        block("mt_wall_c", (22.0, 42.0), (0.0, 8.0), t0, 4.0, "#dde2e6", "s"),
        block("mt_wall_e", (42.0, 60.0), (0.0, 8.0), t0, 4.0, "#c8d0d6", "s"),
    ]


def barriers() -> list[dict]:
    """Platform safety rail segments and commuter guide fences."""
    t0 = TIERS[0]
    return [
        wall("mt_plat_rail_w", "rail_fence", t0, t0 + 1.0, (12.0, 17.8), (22.0, 17.8)),
        wall("mt_plat_rail_e", "rail_fence", t0, t0 + 1.0, (38.0, 17.8), (48.0, 17.8)),
    ]


def props() -> list[dict]:
    t0, t1, t2 = TIERS
    return [
        # Platform (Tier 0): metro sign, ticket kiosk, pillars, benches, safety bollards, cones
        *row(
            "mt_bollard",
            "bollard",
            t0,
            (12.0, 19.2),
            (20.0, 19.2),
            (40.0, 19.2),
            (48.0, 19.2),
        ),
        prop("mt_kiosk_t0", "kiosk", 8.0, 17.5, t0),
        prop("mt_sign_plat", "metro_sign", 50.5, 16.0, t0),
        prop("mt_pole_t0_w", "lamppost", 22.0, 15.8, t0),
        prop("mt_pole_t0_e", "lamppost", 38.0, 15.8, t0),
        prop("mt_bench_t0", "bench", 30.0, 12.6, t0),
        *row("mt_cone_t0", "traffic_cone", t0, (24.5, 16.2), (25.4, 16.2), (35.5, 16.2)),
        *row("mt_box_t0", "cardboard_box", t0, (27.5, 16.5), (33.0, 16.5)),
        # Concourse (Tier 1): pillars, overhead station sign garland, commuter boxes & cones
        prop("mt_pole_t1_w", "lamppost", 18.0, 9.8, t1, height=2.7),
        prop("mt_pole_t1_c", "lamppost", 31.0, 9.8, t1, height=2.7),
        prop("mt_pole_t1_e", "lamppost", 44.0, 9.8, t1, height=2.7),
        prop("mt_sign_t1", "garland", 20.0, 10.6, t1, to=[42.0, 10.6], height=2.5),
        *row("mt_cone_t1", "traffic_cone", t1, (24.0, 11.8), (37.0, 11.8)),
        *row("mt_box_t1", "cardboard_box", t1, (15.0, 11.9), (28.0, 11.9), (41.0, 11.9)),
        # Ticket Hall (Tier 2): turnstile gates, metro sign, pillars, bench, pots
        prop("mt_gate_t2_w", "metro_gate", 22.5, 8.3, t2),
        prop("mt_gate_t2_e", "metro_gate", 39.5, 8.3, t2),
        prop("mt_sign_hall", "metro_sign", 14.5, 8.8, t2),
        prop("mt_pole_t2_w", "lamppost", 20.0, 9.8, t2, height=2.7),
        prop("mt_pole_t2_c", "lamppost", 34.0, 9.8, t2, height=2.7),
        prop("mt_pole_t2_e", "lamppost", 46.0, 9.8, t2, height=2.7),
        prop("mt_bench_t2", "bench", 12.0, 8.8, t2),
        *row("mt_pot_t2", "flower_pot", t2, (16.5, 11.9), (32.0, 11.9), (45.0, 11.9)),
    ]


def anchors() -> list[dict]:
    t0, t1, t2 = TIERS
    # Human starts in Ticket Hall (Tier 2) and descends via East Stairs -> Concourse -> West Stairs -> Platform
    waypoints = [
        (26.0, 11.1, t2),
        (51.0, 11.1, t2),
        (58.0, 11.1, round(t1 + HALF_STEPS * RISE, 2)),
        (58.0, 9.0, round(t1 + HALF_STEPS * RISE, 2)),
        (51.0, 9.0, t1),
        (51.0, 11.1, t1),
        (11.0, 11.1, t1),
        (3.5, 11.1, round(t0 + HALF_STEPS * RISE, 2)),
        (3.5, 9.0, round(t0 + HALF_STEPS * RISE, 2)),
        (11.0, 9.0, t0),
        (11.0, 14.5, t0),
        (46.0, 14.5, t0),
    ]
    out = [
        anchor("spawn_dog", "spawn", "Dog start", 16.0, 11.1, t2),
        anchor("spawn_human", "spawn", "Human start", 13.0, 11.1, t2),
        anchor("platform_gate", "poi", "Boarding platform", 46.0, 14.5, t0),
        anchor("flock_platform", "flock", "Platform pigeons", 30.0, 22.4, t0),
        anchor("place_hall", "place", "Vestíbul Metro", 30.0, 10.6, t2),
        anchor("place_platform", "place", "Andana L3", 30.0, 16.0, t0),
        # Rush-hour commuter streams across all three tiers (18 walking commuters)
        anchor("crowd_ped_hall_0", "crowd", "Ticket hall commuters W", 16.0, 9.2, t2),
        anchor("crowd_ped_hall_1", "crowd", "Ticket hall commuters E", 48.0, 9.2, t2),
        anchor("crowd_ped_conc_0", "crowd", "Concourse commuters W", 15.0, 9.1, t1),
        anchor("crowd_ped_conc_1", "crowd", "Concourse commuters E", 47.0, 9.1, t1),
        anchor("crowd_ped_plat_0", "crowd", "Platform commuters W", 14.0, 16.8, t0),
        anchor("crowd_ped_plat_1", "crowd", "Platform commuters E", 48.0, 16.8, t0),
        # Waiting commuters along the platform
        stand("stand_comm_1", "Commuter waiting 1", 17.0, 18.6, t0, 0.0),
        stand("stand_comm_2", "Commuter waiting 2", 26.0, 18.6, t0, 0.0),
        stand("stand_comm_3", "Commuter waiting 3", 34.0, 18.6, t0, 0.0),
        stand("stand_comm_4", "Commuter waiting 4", 43.0, 18.6, t0, 0.0),
        # Platform pickpocket in the rush-hour crowd
        anchor("pest_mt_pickpocket", "pickpocket", "Platform pickpocket", 34.0, 15.8, t0),
        # Floating L-E-A-S-H letters across Ticket Hall, express down-escalators, Concourse & Platform
        anchor("letter_l", "letter", "L", 28.0, 10.8, t2),
        anchor("letter_e", "letter", "E", 40.0, 13.7, 5.2),
        anchor("letter_a", "letter", "A", 31.0, 10.8, t1),
        anchor("letter_s", "letter", "S", 20.0, 13.7, 2.0),
        anchor("letter_h", "letter", "H", 34.0, 14.5, t0),
    ]
    for i, (x, z, y) in enumerate(waypoints):
        out.append(anchor(f"route_{i}", "route", f"Step {i}", x, z, y))
    return out


def build() -> dict:
    doc = layout(
        "dollhouse_metro",
        "Escales del Metro",
        "eixample",
        BOUNDS_X,
        BOUNDS_Z,
        {
            "surfaces": surfaces(),
            "parcels": parcels(),
            "barriers": barriers(),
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
        "bounds_x": [8.0, 54.0],
        "bounds_y": [1.5, 8.5],
    }
    return doc


def main() -> None:
    OUT.write_text(compact(build()) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
