# Spec: something lost, something buried

Status: draft 1, 2027-01-01. Backlog 90 asks for a hidden item to find, as
PoLR 1 had its hidden ham. A search is a goal a dog is better at than a
person, and it makes the walk go round a whole square.

## What it must do

1. **Patches.** A barri may have a few patches of loose earth (kind
   `loose_earth`, four of them, in one square or on one beach). Each is an
   ordinary spot to dig (`dog-business.md`), with its prompt, and is left with
   a hole in it.
2. **One has something under it.** `BuriedFind` (`sim/buried_find.gd`) picks
   it from the walk's seed. What it is, is the patches' `variant`: a cured ham
   in Plaça del Diamant, an old key in Plaça Reial, a bottle with a letter in
   it on the beach (`world/lost_things.gd`).
3. **Any dog can smell it.** With Sniff held within `SCENT` (14 m) a ribbon of
   scent comes from the right patch to her nose. It is the one Millie has for
   everything (`dog-traits.md`), who smells this too, from anywhere.
4. **Up it comes.** Dug up, it rises out of the hole and turns in the air for
   five seconds, and the dog who did it has the trick BURIED TREASURE, 400. It
   is there on every walk in the barri, asked for or not, once a walk.
5. **A goal.** Kind `find` is met when it is out (`missions.md`). The Gràcia
   Loop, the Gòtic's way back and Barceloneta's way back ask for it, each in
   place of a plain sniff or dig.
6. **In the hash.** Which patch, and who found it.

## Good to know

Every play of a walk has the same seed (`--seed`, 1), so until walks are dealt
different ones it lies in the same place each time. Another seed hides it
under another patch.

## Tests

- `tests/unit/test_buried_find.gd`: seeds hide it under different patches; the
  wrong patch gives nothing; the right one is the trick and the goal, once; a
  plain dog smells it near by with Sniff held, and no further; every walk that
  asks for it has patches she can stand at, near the way.
- `tests/tools/test_mission_bots.py`: the three walks, by a bot who digs patch
  by patch.
- Drive `tools/drives/buried_find.json`: the scent, and the ham up in the air.
