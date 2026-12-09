## 2026-12-09 - Fast and full test tiers

- Added: `bash tools/run_tests.sh --fast`, a run of about 16-19 s for
  every edit, which warns past 30 s. The full run, goldens and soak included,
  still comes before every commit (backlog T9).
- Changed: `tools/check.py` takes about 4 s, from 17 s, and no longer
  checks the files of another checkout inside this one, such as a
  worktree in `.claude/worktrees`.
- Fixed: `tests/tools/test_drive_repeat.py` could not start Godot in a
  checkout with `godot/`, where `run_tests.sh` passes it a relative path.
- Added: `tools/check.py uids`, which fails a script committed without its
  `.uid`; `tests/unit/test_solid_grid.gd` had none.
