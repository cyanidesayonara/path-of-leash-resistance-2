# app/: boot, the loop, input, the test API

- `Session` owns one play session: load, build, step, draw, record. The sim
  advances only through `Session.step_sim`.
- Devices become `InputFrame`s here and nowhere else (`InputSetup` builds the
  action map from code).
- Every session saves a replay on exit; `--replay=` plays one back. A bug
  report is a replay file.
- `Drive` is the test API (`--drive=`). Add a step type there rather than a
  one-off debug flag. An `expect` step (`DriveExpect`) checks a path in
  the state a `state` step would record (`Drive.state_of`); a drive with a
  failed expect exits 1, so a feel card's Expect line can be a drive
  (`tests/tools/test_drive_expects.py`, tools/proof.sh). `--proof=1` is
  its fast mode for CI's proof shots; a shot always calls
  `Session.settle_view` first. Under a drive nothing
  in the view reads the wall clock: the camera and fades step by
  `Drive.FRAME_DT`, so the same drive gives the same shots every run
  (`tests/tools/test_drive_repeat.py`).
- A drive may name its `"layout"`. Engine physics (loose props) steps by
  frame time, so drives run with Godot's `--fixed-fps N` plus the session
  option `--fps=N`, and `Drive.pace_physics` runs each frame's ticks as
  1/60 s physics steps; a budget's frame time is the wall clock's. A
  teleport snaps the prop stand-ins (`PropPushers.snap`).
- `--card=` and `--save-replay=` serve `tools/play.py`; `BuildInfo` names
  the build in the window title.
- `--playtest=<card.json> --playtest-out=<dir>` hands boot to
  `PlaytestRunner` (docs/specs/playtest.md): one window, a fresh `Session`
  per try with `Session.options` set instead of the command line.
  `--capabilities=<file>` tells play.py what this build can do.
