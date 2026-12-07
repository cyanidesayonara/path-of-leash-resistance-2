# Spec: the rope (backlog 14, 15)

Status: draft 2, 2026-12-06. Draft 1 was the rope on the ground plane
(14); draft 2 gives it height: gravity, the ground and kerbs, the tops of
things (15, Height below). Horizontal bars are 15b, tension and the yank
16, the whirl 17. Sources: the
walk's `leash.ts` and `ropeTube.ts` (`../portfolio-site/src/scripts/walk/`),
itself PoLR 1's `entities/leash.gd` in metres; the port audit and the rope
research in `docs/research/`.

## What it must do

1. **The visible rope is the constraint.** No separate wrap bookkeeping: a
   chain of points that poles physically hold. What the player sees wound
   round a lamppost is exactly what holds the dog.
2. **It winds and unwinds honestly.** Run round a lamppost and the rope
   wraps it; run back the other way and it unwraps. It never jumps through
   a pole, however fast the dog sprints past.
3. **Poles grip.** A wrapped rope sticks to a lamppost until it is pulled
   hard (stick-slip), so a coil holds the dog instead of sliding off.
4. **Slack hangs, it does not coil.** Walking back to the human leaves the
   rope sagging between them, not lying in loops on the pavement.
5. **It holds the pair together.** The rope never stretches past 1.15 times
   its length; past that it moves both ends back, the dog more than the
   human (masses 1 and 4).
6. **Deterministic and cheap.** Part of the sim: fixed step, in the state
   hash, replayable. Two ropes cost about 0.5 ms a step on the high target
   (0.48-0.56 ms on the ground plane; 0.54-0.69 ms with height, on a busy
   machine); the test prints the number and only fails past 2 ms, so a
   slow CI runner does not go red on noise. A C++ port is the route if
   more ropes or a tighter budget need it.

## The model (ported from the walk, constants unchanged)

The verlet step takes no `dt`: its feel belongs to the tick rate. PoLR 1
ran at 60 Hz; the walk retuned the same constants at 120 Hz, which is ours,
so the walk's numbers come over as they are.

A `RopeSim` per pair. Everything in this section works on XZ; Height
below adds y:

- **24 points**, the first at the dog's collar, the last at the human's hand
  (`HumanSim.hand()`: ahead of them, to their right, at hip height). Each point keeps its previous position (verlet) and the obstacle
  it touches, if any.
- **Reel length** `rest` 5 m. `length` is the sum of segment lengths,
  `stretch = length / rest`, `taut = smoothstep(1.00, 1.05, stretch)`.
- **Free chord mode.** With no contact, no free slip, and no rope obstacle
  within its radius plus 0.8 m of the dog-hand line, each segment rests at
  `min(rest, chord) / 23`, so slack becomes sag (drawn), not coils.
  Otherwise segments rest at `rest / 23`, so the rope has the length to wrap.
- **Per step**, in this order:
  1. Integrate interior points with damping 0.94; clear contacts.
  2. 11 solver iterations, each: pin the ends; on the first, a bend
     constraint (points two apart at least 1.55 segments apart, scaled 0.6,
     skipped within 1 m of an obstacle so the rope can hug a pole);
     distance constraints, stiff when stretched (0.9) and soft when
     compressed (0.05) so slack drapes; push interior points out of
     obstacles and record the contact; push segments back to the side of a
     pole they were on last step (below).
  3. Measure.
  4. Stick-slip: a point touching an obstacle keeps only a fraction of its
     move: round a pole by angle, along a box by distance (the walk's
     furniture were circles; an angle round a long box's centre would
     throw points into it). Poles: `clamp(0.15 + (stretch - 1) * 0.8,
     0.15, 1)`. Snag boxes: `0.35 + 0.65 * clamp((stretch - 1) / 0.15, 0, 1)`.
     Slip boxes and free slip: 1 (no grip). Touching points lose half
     their velocity; a taut rope touching nothing loses `0.1 * taut`.
  5. Measure.
- **Side memory** (against tunnelling: points are 0.22 m apart, a bollard
  is 0.2 m across). For each segment and each pole whose projection falls
  inside it: if the pole is inside the rope's clearance (radius + 0.035 m)
  on the wrong side of the segment, move the segment's free ends so the
  pole sits on the side it was on last step. Last step's side is trusted
  only if the pole was alongside last step's segment too. The lock is off
  in free slip and above 1.35 stretch. Each push is capped at
  `3 |delta| + 0.05`, so a segment pinned at one end never flings the other.
- **Stretch cap.** After the rope steps, if `length > 1.15 * rest`, move
  the dog and the hand back along the rope's end tangents by the overshoot,
  split by inverse mass (dog 1, human 4). A human pulled off their route
  walks back to it.
- **Measures** for later rungs (tug, the conversation, the whirl, the
  camera): `winding` (turns, signed), `human_end_winding` (radians, the
  last 8 segments), `contacts` (distinct obstacles touched),
  `static_winding` (turns round touched obstacles), `nearest_pole` and its
  coil, and the end tangents.

## Height (backlog 15)

The walk and PoLR 1 never had it; the plan is the rope research's (verlet
with gravity, contacts with the ground and the tops of things, poles kept
on XZ inside their height).

- **Ends.** The dog end is her collar, `DogSim.collar()`: 0.35 m above her
  feet, at her centre (the view bends the first points out to the collar's
  place ahead of her). The hand is `HumanSim.hand()`, 0.9 m up.
- **Gravity.** Each step adds `9.81 * dt^2` downward to every interior
  point's verlet move. The vertical part of the move keeps 0.98 a step,
  not the 0.94 the walk's flat rope keeps, so a rope falls like a rope and
  not like a feather (0.94 would cap the fall at 1.4 m/s).
- **The ground.** No point goes below the floor under it plus the
  clearance (0.035 m). The floor is the highest top of the layout's ground
  solids (road, sidewalk, ground) under the point, 0 m where there are
  none. A kerb is where one top meets another: crossing it, the rope steps
  up and down with it. A point resting on the floor loses 0.3 of its
  horizontal velocity a step (friction), so a slack rope lies still on the
  pavement. The ground is not a rope obstacle: it never counts as a
  contact, never grips by stick-slip and never makes a winding.
- **Lifts keep no speed.** A point lifted this step, onto its floor or a
  top, keeps none of the lift as upward velocity (found in review: a slack
  rope dragged over a kerb took the 0.15 m step as 18 m/s and flew).
- **Slack buckles.** A compressed segment pushes its points apart on the
  ground plane only, so spare length lies down or wiggles sideways instead
  of standing up in humps against gravity.
- **The tops of things.** A pole or box only acts on a point below its top
  plus the clearance; a rope above a bollard passes over it. A point
  inside one is moved out the shorter way: sideways (as on the ground
  plane) or up onto its top. A point resting on a top touches that
  obstacle (it counts as a contact and grips as that obstacle grips, by
  distance on the ground plane, even on a pole), so a leash dropped across
  a bench snags on it. Stick-slip never changes a point's height. Side
  memory skips a pole where the segment crosses it above its top. An
  obstacle whose top is more than 0.5 m below the lower end does not count
  as near the dog-hand line, so a rope high over a bollard keeps its sag.
- **Slack.** Free chord mode rests segments at `min(rest, chord * 1.04) /
  23`, the chord now measured in 3D: just enough spare length that the
  rope sags between collar and hand, as the drawn sag of draft 1 did, but
  simulated. Near an obstacle the rope gets its whole reel, and the spare
  length lies on the pavement instead of in an S in the air.
- **The stretch cap** moves the dog and the human on the ground plane only;
  bodies stand on their own floors. The move is along the flattened end
  tangent, lengthened by `1 / |tangent.xz|^2` (at most 4 times) so a steep
  end still takes out its share of the overshoot.
- **Measures** stay on XZ (winding, coils); `length` and `stretch` are 3D.
- **Debug overlay** (`--overlay=1`): every rope point as a small cross,
  white when free, red on a pole, orange on a box, green on the ground.

## Obstacles: what the rope touches

Read from each solid's registry record (ARCHITECTURE.md rule 1), built once
per layout into a flat list the rope loops over:

| `rope` | shapes | the rope |
|---|---|---|
| `wrap` | pole | circle push-out, side memory, pole grip |
| `snag` | box | rectangle push-out, snag grip |
| `slip` | box | rectangle push-out, no grip |
| `none` | any | passes through |

Bars (the handrail) are left to backlog 15b: lying capsules, wrapped in
the plane across the bar. A box's push-out uses the solid's yawed footprint
(`Collide`'s local frame) plus the 0.035 m clearance. Each step the list is
cut to the obstacles within the rope's bounding box plus 1 m (the
broadphase the research measured at a fifth of the cost).

## Drawing it

`RopeView` (view/) ports `ropeTube.ts`: a Catmull-Rom curve through the
points, two rings a segment, swept by a 6-sided ring of radius 0.018 m with
parallel-transport frames, rebuilt every frame as one `ArrayMesh` surface
(about 280 vertices; the arrays are reused, the surface is not). The points
are the sim's, heights included (draft 1 drew a made-up sag; Height
replaced it). The first six points bend out from the dog's centre to her
collar ahead of her. Interpolated between the last two ticks like the
bodies. Colour from the art direction's rope palette (saffron first pair,
turquoise second). A drive's `state` step records each rope's stretch,
contacts, winding, and its lowest and highest point above the floor, so a
proof run can be checked without reading pixels.

## Tests (before the code)

Ported from PoLR 1 `tests/test_wrap.gd` and the walk, driving `RopeSim`
alone or the pair through `SimWorld`:

- A rope between still ends settles straight: length equals the chord, no
  contacts.
- **Wrap:** the dog runs a full circle round a lamppost: the angle the
  rope sweeps, seen from the pole, grows by one turn (`winding` is the
  rope's own bending, which depends on where the hand is, so it is not the
  measure); it touches the pole; no point inside the pole's clearance.
- **Unwrap:** she runs the circle back: the sweep returns to where it
  started, no contacts.
- **No tunnelling:** she sprints past a bollard with the rope across it
  for 50 steps: the rope ends on the side it started.
- **Grip:** the slip curves: a pole keeps at most 0.25 of a contact's
  move at rest and grips harder than a snag box, and a snag box lets go
  (at least 0.95) at the cap (PoLR 1 `test_furniture_recovery`, the
  terrace soft-lock).
- **A hard pull holds a coil:** wound nearly twice, then the dog pulls
  straight away for 10 s: the coil stays, the rope holds at the cap, no
  point cuts into the pole. PoLR 1 tested the opposite (a hard pull
  unwinds, its guard against the "magnetic owner"), but it had no side
  memory: its coils slid through poles. In the walk's model a coil only
  comes off when an end goes round the pole, so the guard moves to where
  ends move: the human stepped round a pole by the pull (16) and the whirl
  (17).
- **No NaN**, in any point, after any of the above.
- **Slack:** dog and hand 1 m apart with no pole near: the rope's widest
  sideways deviation from the chord stays under 0.1 m.
- **Stretch cap:** the human walks away from a planted dog: stretch never
  exceeds 1.15 (+ solver tolerance) and the dog is dragged, the human held
  back about a fifth as much.
- **Determinism:** the rope is in `state_hash`; a recorded session with
  wraps replays to the same hash.
- **Cost:** two ropes, 1,000 steps on the test street, mean step time under
  the budget (generous on CI).

Height (15):

- **Sag:** collar and hand still, 3 m apart, nothing near: the middle
  hangs below both ends and above the floor, and the rope comes to rest
  (no point moves more than 1 mm a step after 3 s).
- **Lies on the ground:** both ends at the floor: every interior point
  rests at the floor plus the clearance, none below.
- **Kerb:** a rope from the road over a sidewalk: points over the sidewalk
  sit at its top plus the clearance, points over the road at the road's.
- **Dragged over a kerb:** a slack rope pulled sideways over it at walking
  speed never rises more than 0.15 m above the floor (within a segment of
  the edge) and lies back down within a second.
- **Over a bollard:** a slack rope sagging over a bollard, above its top,
  crosses it without touching; the same rope at collar height bends round
  it.
- **On a thin pole's top:** a rope draped over a bollard stays on its top.
- **A steep cap:** with the end 30 degrees up, the cap's ground-plane move
  takes out the dog's share of the overshoot along the rope.
- **Across a bench:** a slack rope dropped across a bench lies on its top
  and touches it.
- **State:** the points' heights are in the state.
- **The street:** two pairs walking the test street for 20 s: no point
  below its floor; the cost test holds.

## Proof

A drive, `tools/drives/rope_wrap.json`: the dog winds round a lamppost and
back, shots from a fixed camera at the start, one turn, and unwound; a
budget sample with the rope wound. Height adds `tools/drives/rope_height.json`:
side-on shots of the sag between dog and human, the rope over a kerb, over
a bollard and across a bench. The proof comment shows the before (no
rope) and after.

## Out of scope here

Horizontal bars (15b); the rope catching on a kerb's edge (it steps up
and down with the floor); tension forces, plant
grip, pulley, shield, the yank (16); the whirl and fling (17); the camera
reacting to winding (18); the outline and the final rope material (20).
