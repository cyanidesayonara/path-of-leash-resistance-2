# Spec: missions as data

Status: draft 1, 2026-12-12 (backlog 24). A mission is an authored walk
through a barri (VISION.md, Content flow): a start, the route your human
wants, goals, a finish, the soft failure and stars. Sources: decision 19
(5-8 goals, stars a score not a gate, main missions and side quests as
separate tracks) and PoLR 1's walks
(`docs/research/2026-12-06-polr1-content-catalogue.md`). Numbers are
starting points; lines marked [inference] are our own design reasoning.

## What it must do

1. **A mission is a JSON record** in `data/missions/<id>.json`, loaded by
   `MissionFiles` (world/) into a `Mission` (sim/), checked against its
   layout: every anchor, route and solid it names must exist, or it does
   not load and says which.
2. **A start and a route.** The human starts at the anchor `start_human`
   and walks the route of anchors `<route>_0`, `<route>_1`, ... (default
   `spawn_human` and `route`, as a layout's own walk); the dog starts at
   `start_dog` (default `spawn_dog`). In co-op every pair starts and walks
   it side by side, as on a layout (SimWorld.PAIR_OFFSET).
3. **Goals.** A list, about 5-8 in a real mission (decision 19), each with
   an id, a label the HUD shows and a kind. A goal is done once and stays
   done; any pair's dog counts in co-op. The kinds, each measured from
   what the sim already keeps:
   - `visit`: a dog within `radius` (default 1.5 m) of `anchor`; or, with an
     `area` (a ground's id: a plaza's paving), a dog stepping onto it anywhere
     along its edge, having been off it this walk (Santtu, PR 116's playtest:
     "dont make me walk too deeply in there").
   - `wrap`: a leash wound `turns` (default 1) round the solid `solid`,
     counted as the leash's turns round its centre, dog to hand, so a coil
     lying on another leash's coil counts (backlog 23b).
   - `scatter`: the pigeons burst `count` times (default 1) since the start.
   - `whirl`: `count` whirls (default 1) begun since the start.
   - `funicular`: a dog within `radius` (default 9 m) of the funicular as it
     goes by; `anchor` is where to stand (`docs/specs/tibidabo.md`).
   - `traca`: `count` strings of firecrackers (default 1) gone off with no
     phone knocked (`docs/specs/badalona.md`).
   - `domino`: `count` domino slams (default 1) held up for a human and
     catching nobody (`docs/specs/santa-coloma.md`).
   - `spray`: `count` of the muralist's bursts (default 1) gone off with a
     human near and none in the cloud (`docs/specs/sant-adria.md`).
   - `wave`: `count` big waves (default 1) broken with a human near and none in
     the wash (`docs/specs/sitges.md`).
   - `castell`: `count` times (default 1) a human got past the colla without
     being swept up in its pinya (`docs/specs/tarragona.md`).
   - `chairs`: the chair tower held up `count` times (default 1) by a leash
     round it (`docs/specs/poblenou.md`).
   - `train`: a dog within `radius` (default 3.5 m) of `anchor` while the
     train is over her.
   - `swim`: a dog and her human both afloat for `seconds` (default 10) in all;
     `anchor` is where the markers point (`docs/specs/swimming.md`).
   - `find`: what lies buried in the barri dug up by any dog
     (`docs/specs/buried-find.md`).
   - `scene`: `count` times (default 1) a dog did what the small scene `what`
     is for: `grill`, `bury`, `lunch` or `photo`
     (`docs/specs/street-scenes.md`).
   - `coop`: `count` times (default 1) the two pairs did `what` together, in
     the mission's `coop_goals`: a bonus the stars never count (`coop.md`).
   Dog business (sniff, mark, dig) joins as kinds in backlog 25.
   A mission with `"lessons": true` is taught a goal at a time: a goal's
   `hint`, `shown` and `waits` are `docs/specs/first-walk.md`'s.
4. **A finish.** The mission is finished when every human has walked to the
   end of the route (a human a drive told to stand still has not). Then it scores: one star for finishing, two with at
   least half the goals (rounded up) done, three with all of them. Stars
   are a score, never a gate (decision 19).
5. **The soft failure: the phone breaks.** Each human's phone takes
   `cracks` (default 3) before it breaks. A crack is a yank: each time the
   human's patience runs out and they yank the leash (TugSim enters YANK),
   the phone slips in their hand [inference: PoLR 1 cracked the phone on a
   yank while planted, bumps and falls; bumps and falls come with hazards,
   backlog 27]. When any phone breaks the mission has failed: the sim stops
   scoring, the HUD says so, and R restarts the mission at once (VISION.md
   pillar 4: nobody dies, instant retry).
6. **In the sim, in the hash.** `MissionSim` steps last in `SimWorld.step`
   and writes its state into the state hash: the goals done, each phone's
   cracks, the state (playing, finished, failed), the tick it ended and
   the counters it compares (bursts and whirls at the start, each pair's
   tug state last step). A world with no mission hashes as before.
7. **Replays carry the mission.** A replay records the mission's path
   (format version 2, still reading version 1); playing one back starts the
   same mission, so its hashes match.
8. **A minimal HUD** (`ui/MissionHud`): the mission's title, each goal with
   whether it is done, each phone's state (whole, cracked once or twice,
   broken), and at the end the stars or the broken phone with "R to try
   again". Text only for now; ART_DIRECTION.md's look for it comes later.

## How to play one

`--mission=res://data/missions/<id>.json` starts it; its layout comes
from the mission, so `--layout` is not needed. R restarts it at any time;
after a lost boss fight, at the part it was lost in (`docs/specs/bosses.md`).
A drive names one with a top-level `"mission"`.

## Tests

- `tests/unit/test_mission.gd`: a mission loads; a missing anchor, route,
  solid or kind fails with its name; stars from goals done; a yank cracks
  the phone and the third breaks it and fails the mission; a finished or
  failed mission stops scoring; the mission is in the hash.
- `tests/scenario/test_mission_plaza.gd`: the test mission on the plaza,
  played with inputs (and teleports where a goal sits far off the route)
  from the start to three stars; a replay of a mission session plays back
  to the same hash.
- `tests/tools/test_mission_bots.py`: every mission to three stars by
  its bot with noise, every phone broken, PR 44's hard fall planted back
  failing the plaza's fall run.
- Drive `tools/drives/mission.json`: the HUD at the start, mid-way with
  goals done, and at the finish with the stars.

## Bots

A bot per mission proves each goal and star can be had by play, and that
the phone can be broken (backlog T13; `tests/lib/mission_bot.gd`, run by
`tools/mission_bots.sh`). She plays by input only, as a player would: no
teleports.

- **Goals.** She takes the nearest goal not met: a path (A* over open
  cells, `tests/lib/bot_nav.gd`) to its spot, dragging her human by the
  leash; a business spot she stands beside and holds the act's button,
  planted; a solid to wrap she laps; pigeons she charges; a whirl she
  winds round a tall pole with nothing within 3.2 m, fling reach, then strains away;
  a near miss she waits for beside a lane, inside the margin; El Gegant
  she laps, wider while he twirls. A try lasts 45 s; after four she gives
  the goal up and the run fails.
- **Road sense.** A vehicle whose lane will pass within 0.6 m of touching
  her or her human in the next 2.5 s: she pulls off its lane, her human after
  her (`tests/lib/bot_traffic.gd`).
- **Something buried.** She digs up the nearest patch of loose earth she has
  not dug, then the next: she does not know which one it is under.
- **LEASH letters.** She goes to the nearest one left, then the next. One on a
  slide comes last: it takes her off the floor.
- **Pests.** She barks at a pest near her human as soon as one is in reach,
  and goes on with the goal (`tests/lib/bot_pests.gd`).
- **Floors.** In a house of floors she plans over the stairs and keeps off the
  edges, and leaves a goal on a floor above to the walk, which gets there by
  itself; so too a flock the walk will pass far off. A fallen human she goes
  back to. She leads at the leash's full length past a post, since a floor is
  too shallow to steer from the side.
- **Backing off.** Eight seconds with no step nearer and she goes back to heel
  for five: her human is held by something she cannot see from there. Not in the
  water, where nothing catches. A try still bringing her nearer is not failed
  by the clock.
- **Posts in a house.** A floor is too shallow to pull anybody far aside, so at
  heel she leads on past a post with the leash out, on the side her human is on
  or else the open one, and keeps to that side once past it
  (`BotTraffic._past_a_post`).
- **What is here first.** In a house the goals on her human's floor come before
  those on another, a letter on a chute waits until their walk comes by it, and
  a floor below them she keeps under them until they come down.
- **Walls.** Round the end of a wall with the leash taut against it, she pulls
  on along the wall until her human has come round too
  (`tests/lib/bot_walls.gd`).
- **Unwinding.** A wrap met leaves the leash wound round its solid; she
  laps back the other way until the rope is free. Heeling, a human held
  to under 0.5 m in 3 s with the rope on something is a snag: she laps
  back round the contact nearest the hand, turning round if the winding
  grows. A wall, over 4 m, she does not lap: she goes back to them round its
  end, or heels if that is far, and they walk out of it themselves.
- **Home.** With every goal met she heels just ahead of her human until
  they arrive.
- **Noise.** A seed above 0 turns her stick by up to 25 degrees and now
  and then lets it go, re-rolled every 0.4 s.
- **Breaking the phone** (`tests/lib/mission_break_bot.gd`). Up to six
  whirls off poles with a solid 0.6 to 2.4 m off their edge (room to lap
  between; bollards included), those with nothing in the straight way first, then
  she lines her human up for lampposts on the way to their next route
  point and lets them walk in. On the plaza
  lap a fling found by search (`tools/mission_bots.gd` FLINGS), once,
  must end in a hard fall: that run fails if the fall is out of reach
  (PR 44).
- **Report.** When each goal was met and in how many tries; three tries
  or more is flagged FEEL, a candidate for a feel item. The run's stars,
  cracks, bumps, falls and traffic hits, and its time in the bot and the
  sim.
- **Tier.** The full tier plays every mission with seed 1 and breaks
  every phone with seed 0, in parallel processes; the tool plays seeds
  0, 1 and 2 by default. CI's pull request job skips them (15 minutes is
  too short); its `mission-bots` job plays them on a version tag, weekly
  and by hand. A run is about as long as the walk: the Volta's
  five plazas take the bot about 20 minutes of sim time.

## Second walks

Backlog 59. Each barri past Gràcia has a second walk, `<barri>_back`: its
first walk run backwards. The layout's generator adds the route with
`tools/barri_routes.py`: the human starts where the first walk ends
(`back_human`, the dog 2 m west at `back_dog`), walks its corners in
reverse (`back_0`, ...) and ends where the first walk starts (the Sagrada Família
at its first corner: walked backwards, the leg home puts the co-op pair
into a wall), so every leg
is a street the first walk already proved clear. Its goals are new ones in
the same streets: other props, other plazas, two flocks where the first
walk asks one. A second walk is never core: it adds stars and its share of
the barri, not the stamp. `tests/unit/test_second_walks.gd` checks each one
reverses its first, and the bots play each to three stars.

## Third walks

Backlog 61. Each barri past Gràcia has a third walk, `<barri>_far`, drawn
through the streets its first walk never takes: the Gòtic's east alley,
Park Güell's dragon stairs and gate pavilions, the length of Mallorca, the
Eixample from Aragó to the top of Granados, Montjuïc's mirador and outer
gardens, Barceloneta's plaza street and the whole beach. `tools/plan_walk.py`
plans the corners (the shortest clear path through chosen targets, both
pairs kept clear of blocks, props and barriers), the generator keeps them
as `FAR_WALK`, and `drawn_walk` writes the `far_*` anchors from spawn. Its
goals sit on the new ground. The phone breaks at two cracks, as on the
second walks (decision 37). Never core. `tests/unit/test_second_walks.gd`
checks that over half of each third walk lies more than 8 m from its first
walk, and the bots play each to three stars.

## Out of scope here

Mission select and the order of missions, saves, main missions and side
quests as tracks (they come with the barri, backlog 32-34), a timer, signature
events, dog business goals (25), hazards (27).
