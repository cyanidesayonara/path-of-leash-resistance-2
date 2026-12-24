# tools/: checks, capture, the test runner

- `run_tests.sh --fast`: the fast tier after every edit; over the 30 s
  in docs/PROCESS.md (`FAST_BUDGET`) it warns and names the slow files. Files marked
  `const TIER := "full"` (GDScript) or `@full_tier` (Python,
  `tests/tools/tiers.py`) run only in the full tier. `run_tests.gd
  --tier=fast|slow` is the split.
- `run_tests.sh`: everything a change must pass (checks, Python tool tests,
  GDScript tests, smoke runs). ALL OK before a commit.
- `check.py`: every machine-checkable rule. A new rule gets a check here and
  a planted-violation test in `tests/tools/test_check.py` (skill
  `add-check`).
- `gen_map.py`: writes `docs/MAP.md`; the edit hook and `check.py map` keep
  it current.
- `capture.sh` + `contact_sheet.py` + `drives/*.json`: play a scripted drive
  in a window, write shots, a contact sheet and a budget report.
- `proof.sh` + `contact_sheet.py --before` + `proof_comment.py`: the
  before and after proof on a pull request: a text comment, the sheets as
  the `proof-sheets` artifact. Never pictures in git or comments.
- `play.py`: Santtu's playtest launcher (PR build from CI, feel card
  walk, results and labels). Its card parser is tested in
  `test_play.py`; keep it reading what the PR template asks for.
  `play_link.py` is its `polr2://` link (`--install`); a link carries a
  PR number or nothing, never options, since any web page can open one.
  Before "(no game)" items it offers to put the checkout at the PR's
  commit (`at_head`). The link runs a copy of play.py made by
  `--install`, which takes main's play.py, play_queue.py,
  play_link.py and look_round.py at each launch (`play_link.launcher_source`; raise
  `LAUNCHER_VERSION` when its file list or template changes).
  `play_queue.py` is what `play.py` with no number opens: open pull
  requests and local branches ahead of main in one list, look and none
  ones left out (tested in `test_play_queue.py`). `look_round.py` is
  `play.py --look-round`: the cards of merged `look` pull requests not
  yet `playtested` or `needs-work`, on main (tested in
  `test_look_round.py`). The "Play:" line has one reader,
  `play.play_level`, which `pr_check.py` uses too.
- `soak.sh` + `soak.gd`: the long soak (docs/specs/soak.md), seeds split
  over processes, the replay of every breach in out/soak/. The checks live
  in `tests/lib/soak.gd`; the short soak is a scenario test.
- `leash_lab.sh` + `leash_lab.gd`: every scripted leash scenario
  (`tests/lib/leash_scenario.gd`) measured by `tests/lib/leash_probe.gd`;
  a report, summary.json and per-tick CSVs in out/leash/
  (docs/specs/leash.md, Measuring it). The promises are asserted in
  `tests/scenario/test_leash_matrix.gd`.
- `replay_to_test.py` + `replay_case.gd`: a failed playtest item's replay
  kept as a case in `tests/replays/` (README.md there); the case runner is
  `tests/lib/replay_case.gd`, the test `tests/scenario/test_replays.gd`.
- `golden.py`: golden replays in `tests/goldens/` (README.md there): `add`
  pins a moment, `bless --reason` pins it again after a change that should
  move it. Played by `replay_case.gd --golden`; the golden is
  `tests/lib/golden.gd`, the test `tests/scenario/test_goldens.gd`.
- `monkey.sh` + `monkey.gd`: the overlay and key monkey
  (docs/specs/overlays.md): seeded key presses and clicks through the real
  input path, against Esc, walk-ending and camera-jump invariants;
  `--keys=` replays a failure's trail. Tested, with planted bugs, in
  `test_monkey.py`.
- `mission_bots.sh` + `mission_bots.gd`: every mission played by its bot
  (`tests/lib/mission_bot.gd`, docs/specs/missions.md, Bots), goals or
  `--break`, `--trace` for a line every 2 s. Tested, with PR 44's bug
  planted, in `test_mission_bots.py`.
- `plan_walk.py`: plans a barri walk's corners through new streets, clear
  of blocks, props and barriers for both co-op pairs
  (docs/specs/missions.md, Third walks); the corners go in the
  generator's `FAR_WALK`, and `barri_routes.py` turns them into anchors.
- `doctor.py`: checks a machine against CI (pins in `requirements.txt`,
  which CI installs; Godot 4.7; Git Bash; gh) and with `--fix` installs
  the packages and Godot. Bump a package pin in `requirements.txt` only.
- `godot.sh` finds the Godot binary; call Godot through it.
- Python here is stdlib plus gdtoolkit and Pillow, pinned in
  `requirements.txt`. Tools may read any layer;
  game code never loads `res://tools/`.
- `sculpt/`: the scripts that make `view/models/*.glb`: `human.py`,
  `cat.py` (Tofu), `crowd.py`,
  `traffic.py`, `piso.py`, `sets.py` on `kit.py` (distance fields) and `room.py` (one baked
  mesh); `slim.py` takes out what nobody can see as each is written. They
  need `pip install bpy scikit-image scipy meshoptimizer` in an environment of
  its own; nothing else in the repo does. Import after (`godot --import`).
- `paint_portrait.gd`: Millie's portrait in the flat, from the game's model.
