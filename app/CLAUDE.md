# app/: boot, the loop, input, the test API

- `Session` owns one play session: load, build, step, draw, record. The sim
  advances only through `Session.step_sim`.
- Devices become `InputFrame`s here and nowhere else (`InputSetup` builds the
  action map from code).
- Every session saves a replay on exit; `--replay=` plays one back. A bug
  report is a replay file.
- `Drive` is the test API (`--drive=`). Add a step type there rather than a
  one-off debug flag.
