## 2026-12-11 - Checks the docs already claimed

- Added: `tools/check.py writes` fails when view/ or ui/ assigns through
  the sim, and `autoloads` fails an `[autoload]` in `project.godot`
  (ARCHITECTURE.md: the view never writes, rule 3).
- Removed: `SimRng.set_state` and `FollowCamera.snap_to`, which nothing
  called. `get_state` stays; the state hash reads it.
- Fixed: scratch repositories in the tool tests commit with signing off,
  so a machine whose git signs commits can run them.
- Changed: the status line, the README, the M2 look-test line and the
  tilt-shift bullet follow decision 23, and LESSONS names the 600-line cap.
