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

## Off their routes

Two dogs take passersby off their way (`CrowdMinds`,
`docs/specs/dog-traits.md`): they come over to coo at Lola, and only then
block your human and stop traffic, and they jump back from Pep's bark. They
go round solids while they are off it. In the hash only for those touched.

## How they look

Backlog 47: people with a silhouette, a gait and a few outfits, not pastel
capsules. `CrowdBodies` (`view/crowd_bodies.gd`) builds one person mesh
and one dog mesh; `view/shaders/crowd_body.gdshader` poses and dresses
every instance, so the crowd stays two draw calls.

- **Tagged parts.** Each part of a mesh carries a tag in its vertex
  colour: the region it is coloured as (top, bottom, skin, hair, shoes,
  accent, lower leg, phone screen, eyes), the limb it swings with (legs, upper
  arms, forearms, a dog's four legs and tail), and an optional feature.
- **Outfits.** Per instance, the outfit seed picks a top, bottoms, skin,
  hair, shoes and an accent from palettes in the shader, and the feature
  mask (`CrowdBodies.outfit_mask`) shows a skirt (skin below the knee),
  long or short hair, a cap, a shoulder bag or a phone. Dog walkers hold
  the leash, never a phone. `CrowdBodies.build` varies height and breadth
  by a few percent; dogs vary in size and coat. Some shirts are
  striped, some jackets hang open over a shirt; a dog's coat is plain, bibbed,
  saddled or patched. The bodies are lofted (`SkinMesh.shell`), about 2,900
  triangles a person and 1,900 a dog, with coarser twins that only cast
  the shadows.
- **Gait.** `CrowdView` advances each instance's phase by the distance it
  was drawn moving (a stride of 1.35 m, a dog's 0.8 m), so feet do not
  slide at any speed. Walking or standing is judged once a sim tick from
  the last tick's move, and the swing eases to it, so a walker who stops
  settles. Arms swing against the legs with a slight elbow bend; a phone
  arm holds the phone up at the chest and the head tips down over it.
  Dogs trot on diagonal pairs and wag.
- **Never the sim.** The look reads `CrowdSim` and writes nothing back;
  bodies for the rope are still the sim's cylinders.

## Tests

- `tests/unit/test_people.gd`: plaza `crowd` routes spawn pedestrians and
  dog walkers; ping-pong patrol; `append_bodies` exposes every walker and
  NPC dog; `state_hash` includes crowd state; 20 walkers step cleanly and
  deterministically.
- `tests/scenario/test_people.gd`: on Plaça del Sol, a player's leash wraps
  and slides round a pedestrian body, and crosses/catches an NPC dog walker's
  leash through `RopeCross` without passing through.
- `tests/unit/test_crowd_look.gd`: every region, limb and feature is in
  the meshes, a person stands 1.7-1.8 m, outfits vary and dog walkers
  carry no phone, and a walker's gait advances while walking and settles
  when standing.
- Drive `tools/drives/people.json`: pedestrians and dog walkers crossing
  Plaça del Sol, two close shots of the crowd mid-stride, plus a 20-walker
  budget sample.
