# Port audit: what comes over from PoLR 1 and the walk (2026-12-06)

P1 = `../path-of-leash-resistance`, W = `../portfolio-site/src/scripts/walk`.
Line counts and constants are as of this date; read the source before
porting. Units: PoLR 1 is in pixels, 68 px = 1 m.

## Mechanics, in port order

| # | Mechanic | Source | Lines | Coupling | Verdict |
|---|---|---|---|---|---|
| 1 | Surfaces | P1 `world/surfaces.gd` | 134 | pure | as-is |
| 2 | Leash rope | P1 `entities/leash.gd`, W `leash.ts` | 961 / 471 | low (endpoints only) | refactor: RefCounted on XZ in metres, W as reference, then add height |
| 3 | Tug of war | P1 `main.gd` 8601-8850 | ~250 | heavy (main state) | refactor into pure `sim/tug`; W `applyTug`/`capStretch` show the shape |
| 4 | Dog controls | P1 `entities/dog.gd` `tick` 300-420 | 1480 file | reads Input, `move_and_slide` | refactor: intent struct in, sim integrates |
| 5 | Leash conversation | P1 `entities/human.gd` 515-590, 1352-1375 | small | bubbles, i18n mixed in | as-is as a pure state machine emitting events |
| 6 | Whirl and fling | P1 `main.gd` (arming), `human.gd` 1117-1240 | medium | rope queries | refactor; orbit stays planar, 3D presentation |
| 7 | Combo, challenge | P1 `systems/combo.gd`, `challenge.gd` | 117 / 161 | `main` backref | as-is as RefCounted |
| 8 | Moods | P1 `systems/mood.gd`, `mood_wiring.gd` | 324 / 139 | wiring reads main | core as-is, wiring as events, grade becomes post-process |
| 9 | Goals | P1 `systems/goals.gd` | 643 | static over main | redesign as level-data goal definitions with predicates over sim events |
| 10 | Route planner | P1 `systems/bypasser_route.gd`, `human.gd` `_walk` | 956 | pure but corridor-bound | redesign for free city walking (TownMapV2 crossings and waypoints); keep its test ideas |

## Key constants (the feel PoLR 1 settled by playtesting)

- **Rope:** N 24, ITER 11, damping 0.94, STRETCH_CAP 1.15, slip floors pole
  0.15 / furniture 0.35 / dynamic 0.40, taut = smoothstep(1.00, 1.05),
  distance k 0.9 stretched / 0.05 compressed.
- **Tug:** leash 5 m, LEASH_K 32 (per px), DOG_MASS 1, HUMAN_MASS 4 (x2
  fallen), dog with input x2, PLANT_GRIP 14 (wet 9, ice 5), tension cap 1600
  px units (23.5 m units), pole shield `1/(1+0.3*contacts)`, pulley
  `1+0.4*min(turns,3)`. Reel 150 px/s, 45 when taut.
- **Conversation:** PATIENCE_HARD 900, drain 0.14/s, refill 0.18/s, warn
  0.45, CORRECT_WARN 0.8 s, CORRECT_GRACE 8 s, WAIT_MAX 4 s.
- **Whirl:** arm 0.25 s, 0.55 turns, rearm 0.9 s, orbit radius 38 px, omega
  max 20, fling 360-950 px/s, turn budget 0.6-4.0, timeout 3.5 s.
- **Dog:** speed 330 px/s (4.85 m/s), accel 2400, turbo x1.7, wet x0.45,
  ice x0.32.
- **Moods (speed/accel/scent/pull):** scared 1.16/1.30/0.35/1.10, barky
  1.06/1.18/0.80/1.22, zoomies 1.22/1.45/0.55/1.15, tired 0.80/0.70/0.90/0.82.
- **Surfaces (top/grip/scent):** pavement 1/1/1, grass 0.94/1.08/1.25,
  sand 0.80/0.78/0.85, mud 0.80/0.88/1.30, water 0.62/0.72/0.40, tile
  1.10/0.62/0.30.

## What the walk changed (keep these)

- A free-rope chord mode: with no contact and no pole near the dog-hand line,
  segments rest at `min(rest, chord)`, so slack becomes sag, not coils.
- Side memory per segment (continuous collision against poles) with the lock
  relaxed above 1.35x stretch, in a whirl and in free slip; push capped at
  `3|d|+0.05`.
- An eased yank: YANK_TIME 0.4, SHORTEN 0.65, YANK_HUMAN_MASS 12.
- Camera (`camera.ts`, 54 lines): recentre only while the dog runs away
  (1.6/s times a cos-squared falloff, zero past 75 degrees); control yaw holds
  while a direction is held (ease 0.6 rad/s); boom in 5, out 1.4.
- Fade (`fade.ts`): a 4x4 Bayer dither discard near the camera and in a cone
  to the dog, never on the pair. In Godot, a spatial shader include.
- The test API `window.__walk` (key, tick, teleport, info) becomes our
  `--test-api` autoload, driven by tools.

## Tests to port first (P1 `tests/`, headless `extends SceneTree`)

`test_wrap.gd` (147, drives `leash.tick` alone: the first port),
`test_leash_taut_transition`, `test_leash_slack`, `test_leash_tension_wiring`,
`test_tangle_latch`, `test_leash_conversation`, `test_whirl`,
`test_plant_skid`, `test_surfaces`, `test_mood`, `test_combo`,
`test_challenge`. Each becomes a scenario test against the new sim, at
metres.

## Runner and harnesses to copy

- `tools/run_tests.sh` (lists in `tests/ci.d/*.txt`, cost-based sharding)
  with `tools/godot_ci.sh`, which fails on any `SCRIPT ERROR` even when the
  exit code is 0.
- `tools/pick_tests.py` (choose the tests a diff needs within a budget).
- `tools/behaviour_snapshot.sh`, which becomes a sim-state hash over
  recorded replays. The replay system makes this sturdier than PoLR 1's.
- `bench_leash.gd` (output hashes, so a pure speed-up keeps them equal).
- Shot sweep, contact sheets, shot diff, idle soak, perf sweep, ghost and
  solid audits, goal audit, playtest bot, whirl capture and frames-to-gif,
  text lint. Each is rebuilt in M1 or when its system lands.

## Release pieces to reuse (later, M4 and after)

Export presets; MSIX packing (`store/msix/`, `tools/pack_msix.ps1`,
`make_msix_assets.py`, WACK); `release.yml` (tag, then green CI on that
SHA, then export, then publish); changelog fragments and `changelog.py`;
the attribution job (`ci.yml` 37-60) and `text_lint.py`. These need
copying in M1.

## The map schema

TownMapV2 was deleted from the portfolio site with the v2 experiment. It is
recovered into `docs/reference/townmap-v2/` (`schema.ts`, the spec).
