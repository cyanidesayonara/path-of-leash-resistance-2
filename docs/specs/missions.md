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
   - `visit`: a dog within `radius` (default 1.5 m) of `anchor`.
   - `wrap`: a leash wound `turns` (default 1) round the solid `solid`,
     counted as the leash's turns round its centre, dog to hand, so a coil
     lying on another leash's coil counts (backlog 23b).
   - `scatter`: the pigeons burst `count` times (default 1) since the start.
   - `whirl`: `count` whirls (default 1) begun since the start.
   Dog business (sniff, mark, dig) joins as kinds in backlog 25.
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
from the mission, so `--layout` is not needed. R restarts it at any time.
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
- Drive `tools/drives/mission.json`: the HUD at the start, mid-way with
  goals done, and at the finish with the stars.

## Out of scope here

Mission select and the order of missions, saves, main missions and side
quests as tracks (they come with the barri, backlog 32-34), a timer, signature
events, dog business goals (25), hazards (27).
