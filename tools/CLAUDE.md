# tools/: checks, capture, the test runner

- `run_tests.sh`: everything a change must pass (checks, Python tool tests,
  GDScript tests, smoke runs). ALL OK before a commit.
- `check.py`: every machine-checkable rule. A new rule gets a check here and
  a planted-violation test in `tests/tools/test_check.py` (skill
  `add-check`).
- `gen_map.py`: writes `docs/MAP.md`; the edit hook and `check.py map` keep
  it current.
- `capture.sh` + `contact_sheet.py` + `drives/*.json`: play a scripted drive
  in a window, write shots, a contact sheet and a budget report.
- `godot.sh` finds the Godot binary; call Godot through it.
- Python here is stdlib plus gdtoolkit and Pillow. Tools may read any layer;
  game code never loads `res://tools/`.
