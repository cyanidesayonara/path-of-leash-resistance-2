# Spec: the rope (backlog 14, 15, 15b)

Status: draft 3, 2026-12-06. Draft 1 was the rope on the ground plane
(14); draft 2 gave it height: gravity, the ground and kerbs, the tops of
things (15, Height below); draft 3 adds horizontal bars and body clearance
(15b, Bars and bodies below). Tension and the yank are 16, the whirl 17. Sources: the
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
   hash, replayable. Two ropes cost at most 0.60 ms a step on the high
   target, two dogs circling apart on the open test street: 0.55 ms for
   the ropes (0.53 ms in December 2026, backlog T8b) and 0.05 ms for
   leash on leash (backlog 23), the leashes being in reach of each other
   about half the walk. A guard against slowing down, not a measure of a
   rope wound round a handrail. The test asserts 0.65 ms, because the fixed reference loop that scales
   the budget up on a slower machine (a CI runner), never down, tracks the
   rope only to about 10%. It scales by the reference's slowdown r to the
   power 1.2, not by r: a slow core is slower at the rope than at the loop.
   On the i7-14700HX playtest laptop pinned to a P-core the rope costs 20.0
   times the loop (0.58-0.61 ms), pinned to an E-core 22.1 times (1.03 ms,
   r 1.55), and Windows sometimes runs the tests on E-cores unpinned (1.19
   ms, r 1.8, failing every attempt when scaled by r alone). With r ** 1.2
   a planted 13-19% slowdown (17 iterations, December 2026) fails on both
   kinds of core. On a hybrid laptop CPU the rope costs about
   17.5 times the loop in its fast state and 19-21 times in its slow one,
   against 18.3 at 0.55 ms. The walk is timed in ten chunks, each with the
   loop and the bare world beside it, and the fastest of each chunk over
   four runs repeats to about 2.5% (0.51-0.53 ms, December 2026). Up to
   three such estimates; a planted 20% slowdown (0.61-0.63 ms, before
   leash on leash) fails every one. This is about as far as GDScript goes: each last change
   gained 1-3%. A C++ port is the route to 0.5 ms or to more ropes.

## The model (ported from the walk, constants unchanged)

The verlet step takes no `dt`: its feel belongs to the tick rate. PoLR 1
ran at 60 Hz; the walk retuned the same constants at 120 Hz, which is ours,
so the walk's numbers come over as they are.

A `RopeSim` per pair. Everything in this section works on XZ; Height
below adds y:

- **24 points**, the first at the dog's collar, the last at the human's hand
  (`HumanSim.hand()`: at hip height, held out 0.45 m from the body's axis
  on the side the leash leaves, following it round the body; `leash.md`).
  Each point keeps its previous position (verlet) and the obstacle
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
- **Leash kinds.** The reel, both stiffnesses, the stretch cap and the
  damping are per rope, defaulting to the constants above; a chain or a
  bungee sets its own (`docs/specs/leash-types.md`).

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
- **Under a deck.** The floor is asked for at the point's own height: a deck
  whose underside is over the point is a ceiling, not its floor, so a leash
  in Park Güell's hall is not flung up onto the square above it. Nor is a deck
  a floor once its underside is over both ends: a leash left lying on the
  storey they have both dropped from slips down after them, for its length up
  there and back would hold them a meter apart.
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
  end still takes out its share of the overshoot. Each end takes at most
  its reach, the distance to the rope point its tangent aims at: a longer
  move runs past that point and folds the rope. A body the move pushes
  into a solid, or past its reach, passes the rest to the other end;
  whirling, or riding over a snag box (below), the human takes it all
  first: the dog is the anchor. A dog whose move a solid takes back by
  more than half loses her speed: circling the bollard her leash winds on,
  she would wind it past its cap. Only a move of 1 mm or more counts
  (`CAP_HOLD_MIN`): 50 m out a single-precision position keeps about 4
  micrometers, so a move of one rounded away and read as taken back
  whole, which took her speed every few steps of a hard pull and pulled
  her back 1 m in four seconds (backlog 19b, the `pull_far` scenario). What neither end could take (more than 0.05 m) is
  stretch the grips hold between two contacts: the tension is past what
  friction holds, so for the next step nothing grips (`let_go`, side
  memory kept) and the rope slides. Where the rope wraps round the human's
  own body, the hand's tangent starts where it leaves the body
  (`RopeEnds`). A point snagged on a box that keeps part of its move round
  a corner is pushed back out of the box, and a point a pole's side push
  moves is left outside that pole.
- **Measures** stay on XZ (winding, coils); `length` and `stretch` are 3D.
- **Debug overlay** (`--overlay=1`): every rope point as a small cross,
  white when free, red on a pole, orange on a box, green on the ground.

## Bars and bodies (backlog 15b)

Horizontal bars (such as handrails) and the characters' own bodies keep the
rope honest in 3D without inventing a second solver.

- **Horizontal bars** (`shape: bar`, `rope != none`). Stored in
  `RopeObstacles` as lying capsules along local x, centered at `center`
  with half-length `half.x` and radius `radius()` (0.04 m for a handrail).
  - **Point push-out.** Transform each interior point into the bar's local
    frame `(lx, dy, lz)`. Clamp `lx` to `[-half.x, half.x]`; if the point
    lies within `radius + 0.035 m` of that closest centerline point, push
    it radially outward to `radius + 0.035 m`, record the contact, and mark
    any upward push as lifted so resting on top of a bar keeps no upward
    velocity.
  - **Segment side memory.** A handrail is 0.08 m across while segments are
    0.22 m long, so segments use side memory in the 2D cross-section plane
    `(lz, dy)` perpendicular to the bar. Skip segments whose crossing lies
    past the bar's ends (`|lx| > half.x + radius + 0.035 m`). Trust last
    step's side only when last step's segment also lay alongside the bar
    within its length. Lock turns off in free slip and above 1.35 stretch.
    Push is capped by the same `3 |delta| + 0.05` rule as poles, and any
    upward push marks the point lifted.
  - **Grip.** Read from the registry (`handrail` is `slip`, so the leash
    slides freely along a handrail; a `snag` or `wrap` bar grips by
    distance on XZ).
  - **Free chord mode.** A bar near the dog-hand line (within 0.8 m in XZ
    and overlapping `[min(d.y, h.y) - 0.5, max(d.y, h.y) + 0.5]` in y)
    turns off free chord mode so the rope has its full reel to pass over or
    under the bar.
- **Body clearance.** The rope never passes through the dog's or human's
  body (or another pair's bodies in co-op). `SimWorld` passes active bodies
  into `RopeSim.step()` as upright cylinders `(x, top_y, z, radius)`:
  - **Human:** centered at `human.position`, radius `0.28 m` (matching
    `CapsuleView.HUMAN_RADIUS`; `0.28 + 0.035 = 0.315 m` stays inside
    the hand, held out at `HumanSim.HAND_OUT` 0.45 m and stopped on the
    human's side of anything at its height, `HumanSim.fit_hand`), height
    `HumanSim.HEIGHT` (1.75 m).
  - **Dog:** centered at `dog.position`, radius `0.22 m` (matching
    `CapsuleView.DOG_RADIUS`), height `DogSim.HEIGHT` (0.55 m). Point 1
    (immediately adjacent to the dog's collar at her center) is exempt from
    her own body so the leash leaves the collar cleanly without jitter;
    points 2..N-2 clear her body (sideways or over her back).
  - **Feet:** a body more than `LEG_ROOM_FROM` (1 m) above a rope point's
    floor (a person, not the dog) leaves the bottom `FEET_GAP` (0.25 m) of
    it free, so a leash on the pavement slides under the shoes instead of
    ringing the feet (PR 13 playtest: slack after a fling cinched round the
    human's legs).
  - **Slip-only, non-contact.** Like the ground, bodies never count in
    `contacts`, never trigger `nearest_pole`, and never grip or lock coils,
    so the leash slides smoothly around a waist or legs.
- **Debug overlay** (`--overlay=1`): bar contacts draw cyan.

## Obstacles: what the rope touches

Read from each solid's registry record (ARCHITECTURE.md rule 1), built once
per layout into a flat list the rope loops over:

| `rope` | shapes | the rope |
|---|---|---|
| `wrap` | pole, bar | circle/capsule push-out, side memory, pole grip |
| `snag` | box, bar | rectangle/capsule push-out, snag grip |
| `slip` | box, bar | rectangle/capsule push-out, no grip (bars keep side memory) |
| `none` | any | passes through |

A box's push-out uses the solid's yawed footprint
(`Collide`'s local frame) plus the 0.035 m clearance. Each step the list is
cut to the obstacles within the rope's bounding box plus 1 m (the
broadphase the research measured at a fifth of the cost).

**Riding over a low snag box (backlog 19b, `RopeLift`).** A leash pulled
the same way from both ends round a snag box has nothing to slide off by:
in the PR 24 playtest a terrace chair held it through the 0.175 m gap to
its table, and neither the dog nor her human could go on. A determined
pull lets it go: the dog straining against the leash
(`WhirlSim.dog_strains`) at `TugSim.PATIENCE_HARD` or more, held 0.8 s
while the rope winds a quarter turn or more round one low snag box (past
that, both ends pull on the same side of it; counted as the rope counts a
coil), lifts the rope over every low snag box for 0.6 s. A leash that
brushes a row of chairs while the dog drags her human past them winds
little round each and keeps their grip. Low is a top at most 0.1 m above
the rope's higher end: cafe chairs, tables and benches, and a rail fence
that low; never a pole, a bar or a slip box. While lifted, the push-out
stands a point inside such a box on its top instead of pushing it out
sideways, snag boxes stop gripping, and the stretch cap moves the human
first, so the release does not pull back the dog it frees. A pole keeps
its grip and holds a wrap, which the whirl needs. A snag box taller than
the hand still holds a leash caught round it.

## Leash on leash (backlog 23, 23b)

Two pairs' leashes touch: one catches on the other, drags it, drapes over
it, grips it where they cross, and never passes through it; round a lamp
they wind together and unwind. `RopeCross` runs once a step after every
rope has stepped (`SimWorld.step`), for every pair of ropes; with one pair
there is none.

- **Contact.** Each segment of one leash is held `MIN_SEP` (5 cm) from
  each segment of the other, centerline to centerline: two 18 mm tubes and
  a gap. The closest points of the two segments part along the line
  between them, each of the four points moving by its share (position
  based, as the rope's own constraints); a rope's end points are the dog
  and the hand, and never move here. Up to three passes, another only
  while the last one moved something. Near a fixed end only a small share
  is left to move, and dividing the correction by its square would throw
  that point metres: the shares' squares are floored at `MIN_DEN` (0.25),
  so no point moves more than four times its share (found winding a
  maypole, where a coil next to the collar snapped through the pole).
- **Sides.** A leash is thinner than a sprinting point moves in a step,
  so contact alone would let one pass through the other. Each segment pair
  within `MEMORY_RADIUS` (15 cm) remembers which side of the other it lies
  on (the sign along the cross product of the two segments), as a coil
  remembers its side of a pole; a step that carries it to the other side
  is pushed back. Only a crossing inside both segments has a side: near an
  end, or with the two near parallel, it has none and is forgotten. The
  sides are state, in the hash.
- **Caught.** Within `CATCH` (10 cm) of the other leash, a leash counts as
  caught (`RopeSim.crossing`): it drops free chord mode and hangs on its
  full reel, as it does near a pole, so a slack leash drapes over the
  other instead of hanging stiffly above it.
- **Grip** (23b). Where two segments touch (within `TOUCH`, 1 cm, of
  `MIN_SEP`), the crossing keeps only part of its slide along both leashes
  this step, as a coil keeps part of its slide round a pole: the pole's
  curve, `RopeSim.pole_slip`, of the tauter leash's stretch (0.15 slack,
  rising to 1 as it tightens), and no grip while either leash whirls or is
  in free slip. The two contact points move back together across the
  contact, never toward or away from each other, by at most `GRIP_CAP`
  (2 cm) a step; a point touching an obstacle keeps that obstacle's own
  grip and is not moved. Moving the points and not `prev` takes the same
  share off the velocity they carry into the next step.
- **What winds.** Round a pole: two dogs circling the centre lamp wind both
  leashes round it, the second coiling over the first where they cross,
  and circling back unwinds both. Not round a dog: two dogs circling each
  other wrap each other's bodies, and bodies are slip-only (15b), so the
  wrap slides off over a back instead of braiding the leashes (Santtu,
  2026-12-12: grip at crossings only, bodies stay slip-only).
- **Cost.** A quick test on the ends rejects two leashes that cannot reach
  each other (every point of a leash lies within half its length of the
  middle of its ends); then boxes round runs of four segments, then the
  segments' own boxes, find the few segment pairs close enough to test.
  About 0.05 ms a step in the budget walk, where the leashes are in reach
  half the time; two leashes lying side by side along their whole length
  are the worst case, about 0.2 ms.
- **Tests.** `tests/unit/test_rope_cross.gd`: a slack leash drapes over a
  taut one (and, without the cross, sags through it); pulled down, it
  drags the other down with it; lifted, it lets go; carried along the
  other, a gripping crossing stays within 0.25 m of where it was where a
  free one slides 0.4 m or more; a taut crossing slips; the sides are in
  the hash. `tests/scenario/test_leash_on_leash.gd`: on the plaza, two
  dogs circling each other and twenty seconds of two dogs sprinting round
  each other meet leashes and never pass one through the other
  (`RopeCross.slips`, a segment pair found on the wrong side, stays 0);
  two dogs circling the centre lamp wind both leashes more than 1.5 turns
  round it, pressing on each other, and circling back brings both under
  0.3 turns.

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
- **Cost:** two ropes, 1,000 steps on the test street in ten chunks, the
  fastest of each chunk over four runs, under 0.60 ms in one of up to
  three estimates (scaled on a slower machine, item 6).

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

Bars and bodies (15b):

- **Draped over a bar:** a slack rope dropped across a horizontal bar rests
  on top of it at `bar_top + clearance`, touches it, and comes to rest.
- **Passes under a bar:** a rope between low ends below a handrail stays
  under the bar and never jumps over it.
- **No tunneling across a bar:** a rope pulled upward or downward rapidly
  across a handrail stays on the side it started (side memory in `(lz, dy)`).
- **Slips off a bar's end:** pulling a rope sideways past a handrail's end
  frees it cleanly.
- **Clears the human's body:** with the dog behind the human and pulling
  taut, no interior rope point enters the human's torso cylinder (`0.28 m`),
  and the body does not count as a contact.
- **Clears the dog's body:** interior points `2..N-2` stay outside the dog's
  body cylinder (`0.22 m`, below `DogSim.HEIGHT`).
- **Yawed box and thin pole (audit):** a rope pulled against a 45-degree
  yawed box stays outside its rotated footprint; a rope sprinting past a
  0.04 m pole stays on its starting side via side memory; dropping a rope
  from above a bollard settles on its top instead of snapping sideways.

## Proof

A drive, `tools/drives/rope_wrap.json`: the dog winds round a lamppost and
back, shots from a fixed camera at the start, one turn, and unwound; a
budget sample with the rope wound. Height adds `tools/drives/rope_height.json`:
side-on shots of the sag between dog and human, the rope over a kerb, over
a bollard and across a bench. Bars and bodies adds `tools/drives/rope_bars.json`:
shots of the rope passing under and pulled taut beneath the plaza handrail, and
wrapping cleanly around the human's body when the dog runs behind them. The
proof comment shows the before and after.

## Out of scope here

The rope catching on a kerb's edge (it steps up and down with the floor);
tension forces, plant grip, pulley, shield, the yank (16); the whirl and
fling (17); the camera reacting to winding (18); the outline and the final
rope material (20).

## Cost (T8b)

Bodies collided against every solid in the street, about 40 microseconds a
call, and the tug and the stretch cap collide both ends every step:
`SolidGrid` hands `Collide` only the solids near a body (4 m cells), the
same answers bit for bit (`tests/unit/test_solid_grid.gd`). In the rope's
inner loops, a point outside the box round every near pole and box meets
only its floor, a segment skips a pole beyond its reach before any square
root, and the distance pass is unrolled. Every change keeps the
arithmetic: the goldens and replays did not move. Two ropes went from
about 1.0 ms a step to 0.53 ms.

Looking up what is near a leash went through every pole, box and bar in the
barri. `RopeObstacles` files them in the same 4 m cells (2026-12-26): a lookup
takes 1 to 3 microseconds instead of 17 to 33, and a whole tick with one pair
12 to 25 percent less in the four barris measured. It gives the same list in
the same order (`tests/unit/test_rope_grid.gd`). Posts a boss adds later are
not filed, and are always looked at.
