## 2026-12-08 - A failed playtest item becomes a test

- Added: `python tools/replay_to_test.py <pr> <item>` keeps a failed item's
  replay in `tests/replays/` with what it should reach, and
  `tests/scenario/test_replays.gd` plays every kept replay into the current
  sim with the soak's checks each tick (backlog T4).
- Added: the first two, PR 15's tangle items. On the build Santtu played
  they wind the leash around the human for 20 s and 66 s; now for none.
