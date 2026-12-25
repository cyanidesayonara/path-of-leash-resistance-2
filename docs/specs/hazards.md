# Spec: hazards

Status: draft 1, 2026-12-13 (backlog 27). Scooters, bikes and a delivery van
on Carrer de Maspons and the street mouths, as deterministic sim bodies on
routes, fed to the camera's hazard pull (`docs/specs/camera.md`), with
near-miss goals and hit soft failure. Sources: `docs/specs/camera.md`
(rule 3: a scooter from behind on screen 1.5 s before contact; hazard pull
within 15 m and TTC under 2.5 s), `docs/specs/missions.md` (soft failure),
and PoLR 1's near-miss saves.

## What it must do

1. **Routes from layout data.** Any route prefix in the layout whose `_0`
   anchor has `kind: "hazard"` spawns one hazard in `HazardSim`. Its kind
   comes from the prefix (`scooter`, `bike`, `van`, `unicycle`). Layouts without hazard
   anchors (such as `test_street`) have `world.hazards == null` and hash
   unchanged.
2. **Four kinds:**
   - **Scooter (`SCOOTER`):** speed `7.5 m/s`, radius `0.45 m`, height `1.2 m`.
   - **Bike (`BIKE`):** speed `5.5 m/s`, radius `0.38 m`, height `1.1 m`.
   - **Delivery van (`VAN`):** speed `6.0 m/s`, radius `1.05 m`, height `2.2 m`.
   - **Unicycle (`UNICYCLE`):** speed `2.4 m/s`, radius `0.35 m`, height `2.3 m`:
     Tibidabo's juggler (`docs/specs/tibidabo.md`). Riding into somebody, he
     cracks the phone once (`knocks`) instead of breaking it.
   Each drives point to point along its route; at the end it pauses
   (`PAUSE_TIME := 2.5 s`, staggered by index at start so routes do not fire
   in lockstep) and restarts at waypoint 0.
3. **Camera hazard pull.** `HazardSim.for_camera(dogs, humans)` computes the
   predicted time to contact (`ttc`) for each active vehicle closing on any
   dog or human within its corridor (`radius + body_radius + NEAR_MISS_MARGIN`)
   and returns `Vector4(x, y, z, ttc)` entries for `CameraRig.step_world`.
   A scooter approaching from behind appears on screen at least 1.5 s before
   contact (`docs/specs/camera.md`, rule 3).
4. **Hits (soft failure).** Overlapping an active vehicle (`dist_xz <=
   vehicle.radius + body_radius` and `|dy| < 1.2 m`) increments `hits`
   (with `HIT_COOLDOWN := 1.5 s` per pair) and records the hit pair. In a
   mission (`MissionSim`), a hazard hit is an immediate soft failure
   (`State.FAILED`, phone broken; R restarts at once).
5. **Near misses (goal kind).** Passing within `NEAR_MISS_MARGIN` (`1.2 m`
   outside the hit radius) of a dog or human without hitting them, then
   clearing them, increments `near_misses` once per pass. `MissionGoal` gains
   kind `near_miss` (`count`, default 1).
6. **In the sim, in the hash.** `HazardSim` steps in `SimWorld.step` and
   writes every vehicle's state, hit/near-miss counters, and cooldowns into
   `write_state` (included in `SimWorld.state_hash()`).
7. **The view (`view/hazard_view.gd`)** reads `HazardSim`, never writes it,
   and draws each active vehicle between ticks (How it looks).
8. **People round a dog stop it.** A vehicle waits 3 m short of passersby
   cooing over Lola (`docs/specs/dog-traits.md`), and having waited does not
   start again while a dog or human is in its lane.

## How it looks

`tools/sculpt/traffic.py` sculpts all three into `view/models/traffic.glb`.
Each kind keeps its color, so what is coming reads from afar: a red delivery
scooter with a box of somebody's dinner, a turquoise bicycle with bread in
its basket, a saffron van from Tard i Mai ("Late and Never", a parody).

- A ride that ends where it began waits there in sight; the others are away
  until they start again.
- Wheels turn by the distance driven; two wheels lean into a bend.
- Whoever rides is one of the crowd (`docs/specs/people.md`) in a helmet.
  The shader bends arms and legs to reach the bars, the footboard and the
  pedals, which go round.
- No wider than what the sim hits you with (a test).

## Tests

- `tests/unit/test_traffic_look.gd`: every vehicle drawn and rolling, its
  size against the sim's, riders within reach of bars and pedals.

- `tests/unit/test_hazards.gd`: routes parsed from plaza layout; vehicle
  movement, looping and pause; `for_camera` returns TTC under 2.5 s when
  approaching; hit detection and cooldown; near-miss counted on close pass
  without hit; `near_miss` mission goal; determinism and `write_state`.
- `tests/scenario/test_hazards.gd`: on Plaça del Sol, a scooter approaching
  from behind is framed on screen >= 1.5 s before contact by `CameraRig`;
  stepping in front of a scooter fails the mission; dodging just past it
  counts a near miss.
- Drive `tools/drives/hazards.json`: scooter and van on Carrer de Maspons,
  bike crossing the street mouth, and a hit failing the mission.
