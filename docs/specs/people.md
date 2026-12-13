# Spec: people

Status: draft 1, 2026-12-13 (backlog 28). Pedestrians and other dog walkers
crossing the plaza on routes, as bodies the leash catches and slides round,
whose leashes tangle with yours through `RopeCross` (backlog 23/23b).
Budget: twenty walkers on the integrated GPU.

## What it must do

1. **Routes from layout data.** Any route prefix in the layout whose `_0`
   anchor has `kind: "crowd"` spawns pedestrians or dog walkers in `CrowdSim`.
   Prefixes containing `walker` spawn a dog walker (a human + an NPC dog +
   a real `RopeSim` leash); other `crowd` prefixes spawn pedestrians.
   Layouts without `crowd` anchors (`test_street`) have `world.crowd == null`
   and hash unchanged.
2. **Walking back and forth.** Each walker patrols their route at
   `WALK_SPEED` (`1.15 m/s` for pedestrians, `1.20 m/s` for dog walkers),
   ping-ponging smoothly between endpoints so the plaza stays lively without
   popping. Multiple walkers may share a route with staggered starting phases
   (so 20 walkers can populate a plaza or barri cleanly).
3. **Bodies the leash catches.** `CrowdSim.append_bodies(out)` adds every
   pedestrian (`HUMAN_RADIUS := 0.28 m`, `HUMAN_HEIGHT := 1.75 m`) and every
   NPC dog (`DOG_RADIUS := 0.22 m`, `DOG_HEIGHT := 0.55 m`) to
   `SimWorld._bodies`, so every player's `RopeSim` physically catches and
   slides round them.
4. **Leashes that tangle with yours.** Each NPC dog walker owns a real
   `RopeSim` leash (rest `3.2 m`) from their NPC dog's collar to their hand,
   stepped against `RopeObstacles` and `_bodies`. Whenever total ropes
   (player + NPC walkers) > 1, `SimWorld.cross` (`RopeCross`) steps over all
   of them so an NPC walker's leash physically catches, drags, drapes over,
   and tangles with the player's leash.
5. **In the sim, in the hash.** `CrowdSim` steps in `SimWorld.step` and
   writes every walker's position, facing, segment, direction, NPC dog
   position, and NPC leash state to `write_state` (included in
   `SimWorld.state_hash()`).
6. **Budget: twenty walkers (`CrowdView`).** `CrowdView` draws all human
   bodies in one `MultiMeshInstance3D` and all NPC dogs in a second
   `MultiMeshInstance3D` (two draw calls total for 20 walkers), plus one
   tube mesh per NPC walker leash.

## Tests

- `tests/unit/test_people.gd`: plaza `crowd` routes spawn pedestrians and
  dog walkers; ping-pong patrol; `append_bodies` exposes every walker and
  NPC dog; `state_hash` includes crowd state; 20 walkers step cleanly and
  deterministically.
- `tests/scenario/test_people.gd`: on Plaça del Sol, a player's leash wraps
  and slides round a pedestrian body, and crosses/catches an NPC dog walker's
  leash through `RopeCross` without passing through.
- Drive `tools/drives/people.json`: pedestrians and dog walkers crossing
  Plaça del Sol, plus a 20-walker budget sample.
