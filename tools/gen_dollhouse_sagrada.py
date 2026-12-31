"""Generates data/layouts/dollhouse_sagrada.json (docs/specs/dollhouse.md).

Second playable 2.5D Dollhouse Cross-Section stage ("Tower Scaffolding" —
Sagrada Família Nativity Facade):
  - 7-storey sandstone cathedral backdrop along z = [0, 8], open south cut-away
  - 5 playable tiers: y = 0.15, 3.35, 6.55, 9.75, 12.95 (3.2 m per tier)
  - Full 4.2 m playable Z depth (z = [8.0, 12.2]) on every scaffolding deck
  - East & West switchback scaffolding staircases connecting Tiers 0 -> 1 -> 2 -> 3 -> 4
  - Bustling plaza below: hordes of walking & photo-snapping tourists, multiple layers
    of anti-vehicle bollards, velvet-rope ticket queues, security rail checkpoints,
    ticket/security kiosks, works_fence construction barricades, a towering crane
    lattice mast, loose traffic cones, crates, and a plaza pickpocket
  - Wrappable scaffold poles on Tiers 1-4, overhead crane garland cables on Tiers 2-3,
    belfry pigeon flock on Tier 4, and a 4-tier sloped tarpaulin chute cascade.
"""

from pathlib import Path

from layout_json import compact
from layout_parts import RISE, anchor, block, ground, layout, prop, row, wall

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "data" / "layouts" / "dollhouse_sagrada.json"

TIERS = (0.15, 3.35, 6.55, 9.75, 12.95)  # plaza, T1, T2, T3, Belfry (3.2 m per tier)
HALF_STEPS = 10  # 10 * 0.16 m = 1.60 m per switchback half-flight
TREAD = 0.50  # 10 * 0.50 m = 5.0 m run per half-flight

BOUNDS_X = (0.0, 56.0)
BOUNDS_Z = (0.0, 26.0)
DECK_X = (10.0, 46.0)
DECK_Z = (8.0, 12.2)


def stand(aid: str, label: str, x: float, z: float, y: float, yaw: float = 180.0) -> dict:
    """A standing tourist looking at the cathedral (yaw=180 faces north/-z)."""
    return {"id": aid, "kind": "stand", "label": label, "x": x, "z": z, "y": round(y, 2), "yaw": yaw}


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
    """East (x=[46, 54]) and West (x=[2, 10]) switchback stair towers across 5 tiers."""
    out: list[dict] = []
    for t in range(4):
        lo = TIERS[t]
        mid = round(lo + HALF_STEPS * RISE, 2)
        tag = f"{t}{t + 1}"
        out.append(stair_flight(f"sf_stair_e{tag}a", (46.0, 51.0), (8.0, 10.1), lo, "e"))
        out.append(ground(f"sf_land_e{tag}", (51.0, 54.0), (8.0, 12.2), mid, deck=True))
        out.append(stair_flight(f"sf_stair_e{tag}b", (46.0, 51.0), (10.1, 12.2), mid, "w"))
        out.append(stair_flight(f"sf_stair_w{tag}a", (5.0, 10.0), (8.0, 10.1), lo, "w"))
        out.append(ground(f"sf_land_w{tag}", (2.0, 5.0), (8.0, 12.2), mid, deck=True))
        out.append(stair_flight(f"sf_stair_w{tag}b", (5.0, 10.0), (10.1, 12.2), mid, "e"))
    return out


def chute_slides() -> list[dict]:
    """Sloped drop=True, slide_boost=1.65 tarpaulin chutes descending Tiers 4->3->2->1->0."""
    return [
        ground(
            "sf_chute_4",
            (28.0, 34.0),
            (12.2, 15.0),
            11.6,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 10.25, "at1": 12.95, "slide_boost": 1.65},
        ),
        ground(
            "sf_chute_3",
            (16.0, 22.0),
            (12.2, 15.0),
            8.4,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 7.05, "at1": 9.75, "slide_boost": 1.65},
        ),
        ground(
            "sf_chute_2",
            (11.0, 17.0),
            (12.2, 15.0),
            5.2,
            deck=True,
            drop=True,
            grade={"axis": "x", "at0": 3.85, "at1": 6.55, "slide_boost": 1.65},
        ),
        ground(
            "sf_chute_1",
            (34.0, 39.0),
            (12.2, 16.6),
            2.0,
            deck=True,
            drop=True,
            grade={"axis": "z", "at0": 3.35, "at1": 0.65, "slide_boost": 1.65},
        ),
    ]


def surfaces() -> list[dict]:
    t0, t1, t2, t3, t4 = TIERS
    return [
        ground("sf_plaza", (2.0, 54.0), (8.0, 25.0), t0),
        ground("sf_deck_t1", DECK_X, DECK_Z, t1, deck=True, drop=True),
        ground("sf_deck_t2", DECK_X, DECK_Z, t2, deck=True, drop=True),
        ground("sf_deck_t3", DECK_X, DECK_Z, t3, deck=True, drop=True),
        ground("sf_deck_t4", DECK_X, DECK_Z, t4, deck=True, drop=True),
        *scaffolding_stairs(),
        *chute_slides(),
    ]


def parcels() -> list[dict]:
    """Tall sandstone cathedral facade backdrop along z=[0, 8]."""
    t0 = TIERS[0]
    return [
        block("sf_tower_w", (2.0, 16.0), (0.0, 8.0), t0, 7.0, "#d7be9a", "s"),
        block("sf_nave_c", (16.0, 40.0), (0.0, 8.0), t0, 6.0, "#ceb28b", "s"),
        block("sf_tower_e", (40.0, 54.0), (0.0, 8.0), t0, 7.0, "#d7be9a", "s"),
    ]


def barriers() -> list[dict]:
    """Three layers of security queues, checkpoint rails, and construction barricades."""
    t0 = TIERS[0]
    return [
        # Outer layer: velvet-rope tourist ticket queues (wide central entry x=23..33)
        wall("sf_queue_w", "rope_rail", t0, t0 + 0.95, (14.5, 19.6), (22.5, 19.6)),
        wall("sf_queue_e", "rope_rail", t0, t0 + 0.95, (33.5, 19.6), (41.5, 19.6)),
        # Middle layer: security screening rail fences flanking the central checkpoint
        wall("sf_sec_rail_w", "rail_fence", t0, t0 + 1.05, (11.5, 16.9), (21.0, 16.9)),
        wall("sf_sec_rail_e", "rail_fence", t0, t0 + 1.05, (35.0, 16.9), (43.5, 16.9)),
        # Inner layer: works_fence construction barricades under the west & east bays
        wall("sf_works_w", "works_fence", t0, t0 + 1.85, (6.0, 12.6), (14.5, 12.6)),
        wall("sf_works_e", "works_fence", t0, t0 + 1.85, (40.5, 12.6), (43.8, 12.6)),
    ]


def props() -> list[dict]:
    t0, t1, t2, t3, t4 = TIERS
    return [
        # Outer anti-vehicle security bollards along the south plaza edge (gap at x=24..32)
        *row(
            "sf_bollard",
            "bollard",
            t0,
            (6.0, 21.6),
            (10.0, 21.6),
            (14.0, 21.6),
            (18.0, 21.6),
            (22.0, 21.6),
            (34.0, 21.6),
            (38.0, 21.6),
            (42.0, 21.6),
            (46.0, 21.6),
            (50.0, 21.6),
        ),
        # Security screening kiosk, ticket kiosk, souvenir rack (breakable!), crane mast
        prop("sf_security_w", "kiosk", 8.5, 18.4, t0),
        prop("sf_souvenirs", "postcards", 13.0, 18.4, t0),
        prop("sf_ticket_e", "kiosk", 47.0, 18.4, t0),
        prop("sf_crane_mast", "lattice_mast", 5.5, 15.6, t0),
        prop("sf_pole_plaza", "lamppost", 41.5, 16.2, t0),
        prop("sf_bench_plaza_w", "bench", 18.0, 22.5, t0),
        prop("sf_bench_plaza_e", "bench", 38.0, 22.5, t0),
        # Construction cones & crates on plaza (Super Whirl bowling pins!)
        *row(
            "sf_cone_plaza",
            "traffic_cone",
            t0,
            (15.2, 13.0),
            (16.0, 13.0),
            (22.0, 16.9),
            (34.0, 16.9),
            (39.4, 13.0),
            (40.2, 13.0),
        ),
        *row("sf_crate_plaza", "crates", t0, (7.0, 13.4), (9.5, 13.4), (42.0, 13.4)),
        # Tier 1: scaffold poles, cones, paint crates, cardboard boxes
        prop("sf_pole_t1_w", "lamppost", 18.0, 9.8, t1, height=2.7),
        prop("sf_pole_t1_c", "lamppost", 30.0, 9.8, t1, height=2.7),
        prop("sf_pole_t1_e", "lamppost", 42.0, 9.8, t1, height=2.7),
        *row("sf_cone_t1", "traffic_cone", t1, (21.5, 11.8), (22.4, 11.8), (35.5, 11.8)),
        *row("sf_box_t1", "cardboard_box", t1, (14.0, 11.9), (25.0, 11.9), (32.0, 11.9)),
        prop("sf_paint_t1", "paint_crate", 14.2, 8.3, t1),
        # Tier 2: crane garland bar + scaffold poles + construction crates & pots
        prop("sf_pole_t2_w", "lamppost", 16.0, 9.8, t2, height=2.7),
        prop("sf_pole_t2_c", "lamppost", 28.0, 9.8, t2, height=2.7),
        prop("sf_pole_t2_e", "lamppost", 40.0, 9.8, t2, height=2.7),
        prop("sf_crane_t2", "garland", 16.0, 10.6, t2, to=[40.0, 10.6], height=2.5),
        *row("sf_cone_t2", "traffic_cone", t2, (23.0, 11.8), (31.0, 11.8), (32.0, 11.8)),
        *row("sf_pot_t2", "flower_pot", t2, (20.0, 11.9), (34.5, 11.9), (42.0, 11.9)),
        prop("sf_crate_t2", "crates", 14.2, 8.3, t2),
        # Tier 3: high crane garland + scaffold poles + paint crates & boxes
        prop("sf_pole_t3_w", "lamppost", 18.0, 9.8, t3, height=2.7),
        prop("sf_pole_t3_c", "lamppost", 32.0, 9.8, t3, height=2.7),
        prop("sf_crane_t3", "garland", 18.0, 10.6, t3, to=[34.0, 10.6], height=2.5),
        *row("sf_cone_t3", "traffic_cone", t3, (22.0, 11.8), (29.0, 11.8), (36.5, 11.8)),
        *row("sf_box_t3", "cardboard_box", t3, (15.0, 11.9), (26.0, 11.9), (39.0, 11.9)),
        prop("sf_paint_t3", "paint_crate", 24.5, 8.4, t3),
        # Tier 4 (Belfry overlook): poles, bench, pots (clear of flock_belfry at 43.2, 10.2)
        prop("sf_pole_t4_c", "lamppost", 28.0, 9.8, t4),
        prop("sf_pole_t4_e", "lamppost", 38.5, 9.8, t4),
        prop("sf_bench_t4", "bench", 18.0, 8.8, t4),
        *row("sf_pot_t4", "flower_pot", t4, (22.0, 11.9), (33.5, 11.9), (39.5, 11.9)),
    ]


def anchors() -> list[dict]:
    t0, t1, t2, t3, t4 = TIERS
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
        (11.0, 11.1, t3),
        (11.0, 9.0, t3),
        (3.0, 9.0, round(t3 + HALF_STEPS * RISE, 2)),
        (3.0, 11.1, round(t3 + HALF_STEPS * RISE, 2)),
        (11.0, 11.1, t4),
        (36.0, 11.1, t4),
    ]
    out = [
        anchor("spawn_dog", "spawn", "Dog start", 22.0, 14.5, t0),
        anchor("spawn_human", "spawn", "Human start", 19.0, 14.5, t0),
        anchor("belfry_overlook", "poi", "Belfry overlook", 36.0, 10.8, t4),
        anchor("flock_belfry", "flock", "Belfry pigeons", 43.2, 10.2, t4),
        anchor("flock_plaza", "flock", "Plaza pigeons", 28.0, 23.2, t0),
        anchor("place_plaza", "place", "Sagrada Família", 28.0, 16.0, t0),
        anchor("place_belfry", "place", "Campanar", 28.0, 10.6, t4),
        # Tourist hordes: 4 bustling pedestrian streams (24 walking tourists & scaffold workers)
        anchor("crowd_ped_a_0", "crowd", "South boulevard tourists W", 6.0, 20.5, t0),
        anchor("crowd_ped_a_1", "crowd", "South boulevard tourists E", 50.0, 20.5, t0),
        anchor("crowd_ped_b_0", "crowd", "Security queue tourists W", 15.0, 18.2, t0),
        anchor("crowd_ped_b_1", "crowd", "Security queue tourists E", 41.0, 18.2, t0),
        anchor("crowd_ped_c_0", "crowd", "Photo plaza tourists W", 15.0, 15.7, t0),
        anchor("crowd_ped_c_1", "crowd", "Photo plaza tourists E", 41.0, 15.7, t0),
        anchor("crowd_ped_t1_0", "crowd", "Tier 1 scaffolding crew W", 16.5, 9.0, t1),
        anchor("crowd_ped_t1_1", "crowd", "Tier 1 scaffolding crew E", 42.0, 9.0, t1),
        # Standing photo-snapping tourist clusters gazing up at the Nativity Facade
        stand("stand_photo_w1", "Tourist taking photo W1", 16.5, 17.6, t0, 180.0),
        stand("stand_photo_w2", "Tourist taking photo W2", 18.0, 17.8, t0, 172.0),
        stand("stand_photo_w3", "Tourist in queue W3", 20.0, 19.0, t0, 190.0),
        stand("stand_photo_c1", "Tourist group center W", 25.0, 17.4, t0, 180.0),
        stand("stand_photo_c2", "Tourist group center", 27.5, 17.6, t0, 185.0),
        stand("stand_photo_c3", "Tourist group center E", 30.0, 17.4, t0, 175.0),
        stand("stand_photo_e1", "Tourist taking photo E1", 36.5, 17.6, t0, 180.0),
        stand("stand_photo_e2", "Tourist taking photo E2", 38.5, 17.8, t0, 188.0),
        stand("stand_photo_e3", "Tourist in queue E3", 36.0, 19.0, t0, 170.0),
        stand("stand_ticket_e", "Tourist at ticket booth", 44.5, 18.6, t0, 90.0),
        stand("stand_sec_w", "Security guard west", 11.0, 17.8, t0, 0.0),
        stand("stand_t2_view", "Scaffold inspector T2", 24.0, 8.9, t2, 0.0),
        # Classic Sagrada Família plaza pickpocket lurking in the tourist crowd
        anchor("pest_sf_pickpocket", "pickpocket", "Plaza pickpocket", 31.0, 15.8, t0),
        # Floating L-E-A-S-H letters across plaza, scaffolding tiers, and top tarpaulin chute
        anchor("letter_l", "letter", "L", 30.0, 14.5, t0),
        anchor("letter_e", "letter", "E", 24.0, 10.8, t1),
        anchor("letter_a", "letter", "A", 28.0, 10.8, t2),
        anchor("letter_s", "letter", "S", 25.0, 10.8, t3),
        anchor("letter_h", "letter", "H", 31.0, 13.6, 11.6),
    ]
    for i, (x, z, y) in enumerate(waypoints):
        out.append(anchor(f"route_{i}", "route", f"Step {i}", x, z, y))
    return out


def build() -> dict:
    doc = layout(
        "dollhouse_sagrada",
        "Bastida de la Sagrada Família",
        "sagrada_familia",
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
        "dist_min": 13.5,
        "dist_max": 23.0,
        "whirl_zoom": 2.0,
        "z_center": 10.6,
        "bounds_x": [8.0, 48.0],
        "bounds_y": [1.5, 14.5],
    }
    return doc


def main() -> None:
    OUT.write_text(compact(build()) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
