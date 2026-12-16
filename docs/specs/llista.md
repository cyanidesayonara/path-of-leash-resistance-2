# The Llista: each barri's goal list

Backlog 54, decision 29. A barri's Llista is its list of to-dos: things to
do, find and reach, met whenever you walk there, in any of its missions or
the free walk, and kept in the save. It is the skateboarding game's goal
list; the walks' own goals stay the walks' (`docs/specs/missions.md`).

## The list

- `data/llista/<barri>.json`: the barri's station id
  (`data/network.json`), the layout its items are met on, and 10-15 items,
  some of them hidden. Gràcia's is the first: 11 to-dos and 3 finds.
  The network names each barri's Llista file (`llista`).
- The file is a mission record in shape (id, title, layout, route, goals),
  so the mission bot plays it like a walk; its route and cracks only serve
  the bot.
- An item is a mission goal record (`docs/specs/missions.md`, the same
  kinds and fields: visit, wrap, scatter, whirl, sniff, mark, dig,
  near_miss, boop, rosette, wrap_gegant) with an id unique in the barri,
  and `hidden: true` for a find.
- Nothing on the list is met by a walk nobody plays: the human walking
  the layout's route alone, the dog dragged along, as behind the title.
  A plaza is reached by walking onto its paving (`area`: the surface's
  id): met the moment a dog the player steers steps on from off it, at
  its edge, not deep inside (Santtu's PR 116 playtest: the place banner
  named Plaça del Sol and the item waited for its middle). Being dragged
  on by the human does not count, and a walk that starts on a plaza must
  leave it and come back: only the step she crosses the edge counts, and
  only if she walked it herself, moving the way she is steered. Other
  visits sit off the route or need a radius the route misses; a find is
  something the dog does (sniff, mark), not a place passed. (Gràcia's
  rosette was met that way, and left the list.)
- A **hidden** item shows as "???" until it is met; the count says how
  many there are ("LLISTA 12/14  (finds 2/3)").

## Meeting items

- `SimWorld.llista` checks the barri's items against the world every
  step, in a mission or the free walk: a `MissionSim` over the Llista,
  `endless`, so no phone breaks it and no arrival ends it. Items are met
  exactly as mission goals are. It only watches the world, never moves
  it, so it stays out of the state hash: a replay, a golden or a drive
  plays the same with it or without it, and an edit to the list moves no
  hash.
- Counts run over one walk and over every pair, as a walk's goals do:
  in co-op, one whirl each is two whirls.
- Behind the title nothing is met or kept: the title's walk plays itself.
- The session (`app/llista_ui.gd`) loads the Llista whose layout the walk
  plays on, and saves each item met at once (`SaveProgress` version 4: `llista`, station to
  met item ids; versions 1-3 migrate with none met).
- An item met for the first time shows a line on screen for a moment
  ("Llista: Reach Plaça del Sol"), at the top centre, wrapped past 560
  px; a find says "Found:". Meeting it again on a later walk says
  nothing: the list is kept, not replayed.

## Shown in the game

The metro map lists the selected station's Llista under its walks: each
item met or not, finds as "???" until found, and the count. The results
card names the items first met on that walk. The map's list follows the
save as items are met, without waiting for the walk's end. Three columns
of fixed width, a long line ending in "..."; the panel fits a 1280x720
window (`tools/loop_walk.gd` checks it).

## The core

The barri's core stays its core walks (`docs/specs/loop.md`): the Llista
is the barri's to-dos and finds, and stars stay a score (decision 19).
Which Llista items, if any, should join the core is a later call for play.

## Tests

- `tests/unit/test_llista.gd`: every list loads and belongs to the barri
  that names it, ids unique, 10-15 items with at least one hidden; an
  item is met in the world and nothing ends the list; it moves no hash;
  two minutes of a walk nobody plays meet nothing; no Gràcia walk starts
  on an item; a session keeps, saves, shows and maps what is met, and
  nothing behind the title; hidden items read "???"; the save migrates.
- `tools/mission_bots.gd` plays every Llista too (`tests/tools/
  test_mission_bots.py`, full tier, as the walks): the mission bot (T13)
  plays Gràcia's whole Llista as one walk and meets every item (its run
  ends when the last is met; it took about 11 minutes of wall time, so
  its run gets 40). Three
  flocks in one walk was out of its reach in four tries, as the Volta's
  pigeons nearly are; the list asks for two.
