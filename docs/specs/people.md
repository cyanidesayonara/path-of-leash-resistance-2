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
   tube mesh per NPC walker leash. Since 2027-01-01 a barri has up to 220.

## Off their routes

Two dogs take passersby off their way (`CrowdMinds`,
`docs/specs/dog-traits.md`): they come over to coo at Lola, and only then
block your human and stop traffic, and they jump back from Pep's bark. They
go round solids while they are off it. In the hash only for those touched.

## Standing about

An anchor of kind `stand` or `sit` has one person at it, looking along its
`yaw` (degrees, 0 is south). Whoever stands is a body the leash catches, as
walkers are, and in the hash; they talk with their hands and shift their
weight, and Lola and a bark move them as they do a walker, and they come back.
Whoever sits on a bench or a chair stays there; the bench or chair itself
already holds the leash, so sitters do not add a taller cylinder over a low
seat that would block `RopeLift` and trap the leash. `tools/street_life.py`
places them (`street-life.md`): on seats that exist, and in twos and threes
where there is room beside a walk.

Beyond 15 m of the camera and of every dog a person is drawn as the coarse
twin that also casts their shadow, in the same clothes: a sixth of the
triangles.

Whoever no camera sees is left out of the MultiMesh, and so is every shadow
farther off than 45 m (`InView`). The second player's camera is in the group
`InView.EYES`.

## Going round

A route that starts with `crowd_pass` is a loop: those on it go round and never
turn back, spread along it, each at their own pace (0.95 to 1.35 m/s). One in
three walks beside the one in front and keeps up with them
(`street-life.md`, Passing through).

## Company

Santtu, 2027-01-01: "People walking around in big groups, our smaller groups. Usually
walking shoulder to shoulder. The way Spanish people do."

A route that starts with `crowd_band` has parties on it (`CrowdParty`, `CrowdStroll`):
two to five friends in one row across the street, a family with the children between
them, an old couple arm in arm, two to four visitors, a tour behind a guide's flag.
`_sights_` loops have more tours and visitors, `_city_` ones more neighbors. Each party
walks for a while, then stands in the middle of it all and talks, turned to one another.
They make way for your human one at a time and close the row again behind them.

- **Who** (`CrowdParty.Role`): locals, tourists (backpacks, straw hats), guides,
  children, the old, and those who sell (`street-life.md`, Sellers).
- **What they carry** besides their clothes is `CrowdKit`: the flag, a cane, a cool box,
  a balloon, a MultiMesh for each. Hats and backpacks are part of the body, so they turn
  and bend with it.
- **How often they are stepped** goes by how near the nearest dog or human is: every
  tick within 9 m, every second tick in between and every fourth beyond that.

### The leash in a crowd

"Fun and challenging, but doesn't hold you back too much, no pun intended."
(`CrowdLeash`.) A taut leash across somebody's way stops them for 0.3 s (0.9 s if they
were standing there); then they step over it, hopping, and for a while it passes them as
if they were not there. So a crowd catches the leash often and never holds it for a
second. A leash whipped across their shins trips them, and they say so.

## How they look

Backlog 47: people of the same make as the player's human, not pastel
capsules. `tools/sculpt/crowd.py` sculpts one person and one dog into
`view/models/crowd.glb`, each with everything they might wear at once;
`view/shaders/crowd_body.gdshader` poses and dresses every instance, so the
crowd stays two draw calls (`CrowdBodies`, `view/crowd_bodies.gd`).

- **Tagged parts.** Each part carries a tag in its vertex color: the region
  it is colored as, the limb it swings with, the feature that shows it, and
  in alpha how deep a hollow it lies in.
- **Bodies.** Heads 0.79 to 0.93 of the sculpt's, legs up to a fifth longer, shoulders,
  hips and bellies of every width. The last 32 of the 128 seeds are kept: 96 to 111 for
  the old (gray, and they stoop), from 112 for children, who keep the sculpt's big head.
- **Cloth, hair and skin** (`cloth.gdshaderinc`, which the player's human wears too):
  jersey, knit, linen, denim or twill, woven into the color and the normal; folds at
  elbows, waist and knees; seams, pockets, buttons, a fly, laces; hair in locks with a
  ring of light; cheeks, and freckles on some. Drawn by where a point lies on the resting
  body, no textures, and none of it beyond a few meters.
- **Hips and thighs are one pair of trousers**: lit by one normal and darkened by one
  rule, whatever parts they are made of.
- **Outfits.** The seed picks top, bottoms, skin, hair, shoes and accent; the
  mask (`CrowdBodies.outfit_mask`) one of four heads of hair (cropped, long,
  a bun, curls), and maybe a cap, a beard, glasses, a skirt, a shoulder bag
  or a phone. T-shirts more often than not, some shorts, some stripes, dots,
  open jackets and prints. Noses, jaws and bellies vary; so do height and
  breadth, a little. Dogs have ears that hang or stand, a tail that whips or
  curls, one of five coats and now and then a bandana.
- **Faces** are drawn by the shader on the head and the eyeballs: they look
  about, blink, smile or do not, look down at a phone, and beam at a dog.
- **Gait.** `CrowdView` advances each instance's phase by the distance it
  was drawn moving (a stride of 1.15 m, a dog's 0.8 m), so feet do not
  slide at any speed. Walking or standing is judged once a sim tick from
  the last tick's move, and the swing eases to it, so a walker who stops
  settles. Knees and elbows bend softly, shoulders turn against hips, a skirt
  follows the leg. Dogs trot on diagonal pairs and wag.
- **A leash** is drawn from the dog's own collar to the hand held out for it;
  the sim's ends are close to both.
- **Numbers stay small.** The web renderer keeps instance data as half
  floats, whole only up to 2048: the phase stays within one turn, seed and
  bow share one number, and thirteen features fit in eleven bits, since a person has one
  head of hair (`CrowdBodies.folded`, a test).
- **Cost.** 10,800 triangles a person and 4,100 a dog, most of them clothes
  not worn, which collapse to a point; coarse twins of 1,700 and 800 cast the
  shadows. The busiest walk, the Gràcia loop, has 32 people.
- **The castellers** (`CastellersView`) and whoever rides the traffic
  (`docs/specs/hazards.md`) are the same bodies in other clothes.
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
- `tests/unit/test_company.gd`: parties walk abreast, stop to talk, make way, step over a
  leash and trip on a fast one; who looks old, who a child, who sells.
- Drive `tools/drives/people.json`: pedestrians and dog walkers crossing
  Plaça del Sol, two close shots of the crowd mid-stride, plus a 20-walker
  budget sample.
