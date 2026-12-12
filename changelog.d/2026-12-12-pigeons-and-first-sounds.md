## 2026-12-12 - Pigeons, and the first sounds

- Added: a flock of pigeons on Plaça del Sol, the first temptation
  (`docs/specs/pigeons.md`). It pecks on one of four spots off your human's
  route, bursts when the dog charges it from within 3 m (or comes within
  1 m at any speed, or her human walks into it), and lands on the spot
  farthest from everyone. It is sim state, in the state hash and replays.
- Added: the first sounds, made in code so no audio file is in git: the
  flock's flutter as it bursts, a coo now and then while it pecks, and a
  thump when a slack leash snaps taut. Recorded CC0 sounds replace them in M3.
- Added: `tools/drives/pigeons.json`, the flock pecking, burst and landed;
  drive state dumps now carry the flock.
