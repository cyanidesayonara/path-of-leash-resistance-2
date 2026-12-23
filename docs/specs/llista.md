# Spec: the Llista

Backlog 54, decision 29 and `docs/IDEAS.md`: each barri's goal list,
as in a skateboarding game of old. Things to do, find and reach, met in
any walk on the barri: a mission or the free walk. Its core items are the
barri's own; finds are hidden until found.

## What it must do

1. **A list is data:** `data/llista/<barri>.json`, one per barri. It is
   shaped as a mission (`docs/specs/missions.md`): `id`, `title`,
   `layout`, `route` (the layout's own walk) and `goals`, plus `station`
   (its metro station in `data/network.json`). So the mission bot (T13)
   plays a list as it plays a mission, and every goal kind a mission has
   is a kind of item.
2. **Each item** is a mission goal with, beside it:
   - `core` (true or false): the barri's core. A list needs one or more.
   - `hidden` (true or false): shown as its `hint` until met. A hidden
     item needs a hint.
   About 12 to do and 3 to find per barri [inference: IDEAS.md's 10-15].
3. **One more goal kind, `combo`:** a pair banks a combo worth `points`
   or more (`docs/specs/combos.md`). It reads `ComboSim.last_banked`.
4. **Met in any walk on its layout.** A session whose layout has a list
   watches it (`LlistaWatch`, `sim/llista_watch.gd`) with a `MissionSim`
   in watch-only mode: goals are checked and whirls counted, but no phone
   cracks and the walk never ends. The watch steps after the world,
   reads it and never writes it, so it is out of the state hash: a replay
   plays the same with or without it. Items met in an earlier walk start
   met. Only a walk somebody plays is watched: not the title's, whose human
   walks the whole barri, and not before the player's first move.
5. **Kept in the save.** `SaveProgress` version 4 keeps each list's met
   item ids (`llista`), migrated as empty from versions 1 to 3. An item
   met stays met; a save naming an item a list no longer has keeps it
   and ignores it (data changes never strand a save).
6. **Shown in the game.**
   - A toast at the top right each time an item is met: the item, and how
     many of how many ("FOUND ONE" for a hidden item).
   - The list (`ui/llista_panel.gd`): L in play, the pause menu's "La
     Llista", or a drive's `ui` step. A paper sheet, the title, the count
     and a bar; each item ticked when met, CORE on core items, a hidden
     one as its hint with a question mark.
7. **The core stamps the card** (decision 36). Past Gràcia a barri is
   stamped when its core walks are finished and its core items met
   (`Progression.items`, from each list's core); Gràcia stamps on its
   first walk. The panel's foot says which, and the metro map counts each
   barri's items met.
8. **Every place on a list is in reach.** A visit's circle comes within
   6 m of the layout's route (the leash's reel and a step past it), so a
   dog meets it on the walk with a pull and never drags her human across
   the barri. A hidden find sits off the route in a spot of its own: an
   anchor named `find_*`, kind `poi`, written by the barri's generator
   (`tools/gen_<barri>.py`), clear of every building, lamp and tree.
   The list, not the layout, carries the find's name and hint.

## Numbers

| What | Value |
|---|---|
| Items per barri | about 12, plus about 3 hidden |
| A hidden find's radius | 1.6 m [inference: close enough to mean you looked] |
| A plaza visit | its whole paving (`area`), from its edge |
| Another place's radius | 8 m, wider where the plaza's centre is off the route: the route's distance less 5 m (9 to 23 m) |
| A place's reach past the route | 6 m [inference: the 5 m reel and a step] |
| The toast's hold | 2.6 s |

## How it fails

A list that names an anchor, solid or kind its layout lacks does not load
and says which (`MissionGoal.from_dict`), an item listed twice, a hidden
item with no hint and a list with no core item also fail. A layout with
no list plays with no watch.

## Tests

- `tests/unit/test_llista.gd`: every list in `data/llista/` loads against
  its layout, has core items and three hidden finds, and names its own
  station; every place on a list is in reach of the route and a find is
  clear of solids; the watch ticks an item when the world meets it, once,
  and starts with the save's items met; watching leaves the state hash
  alone; a combo item; repeats, missing hints and no core are refused;
  the panel's hidden hints.
- `tests/unit/test_session_llista.gd`: nothing is met on the title or before
  the first move.
- `tests/unit/test_save_progress.gd`: version 4, the list round trip and
  the migrations (fixture `tests/fixtures/saves/v3_sample.json`).
- `tools/drives/llista.json`: the panel part met and all met, on a
  capture sheet.
- `tests/tools/test_mission_bots.py` (full tier): `tools/mission_bots.gd
  --llista` plays every list's items as one mission, less its combo,
  which a bot banks only by chance, and meets them all.

## Cost

One `MissionSim` step a tick: a loop over about 15 goals. No draw calls
in play beyond the toast.
