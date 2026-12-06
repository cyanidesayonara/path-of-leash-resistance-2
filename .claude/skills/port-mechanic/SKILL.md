---
name: port-mechanic
description: Port a mechanic from PoLR 1 (../path-of-leash-resistance) into PoLR 2's deterministic sim, with its feel constants and tests. Use when asked to bring over a PoLR 1 system such as the rope, tug, whirl, moods or a gag.
---

# Port a mechanic from PoLR 1

1. **Find it.** Check `docs/research/2026-12-06-port-audit.md` (mechanics,
   source lines, verdicts, key constants) and
   `docs/research/2026-12-06-polr1-content-catalogue.md` (content and
   Santtu's calls). Read the PoLR 1 source and its tests before writing
   anything; do not port from memory.
2. **Write the spec first** if the mechanic has feel: `docs/specs/<name>.md`,
   readable in five minutes. Note what changes in 3D.
3. **Convert units.** PoLR 1 is in pixels at 68 px = 1 m; time constants carry
   as they are. Keep the settled constants and say where each came from in a
   comment (`# PoLR 1 entities/human.gd WALK_SPEED 92 px/s`).
4. **Shape it for the sim.** A `RefCounted` in `sim/` that takes its pair (dog,
   human, rope) as arguments, draws randomness from its own `SimRng`, and adds
   its state to `write_state`. No `main.gd`-style back references: inputs in,
   state and events out.
5. **Port the tests.** Each PoLR 1 test idea becomes a unit or scenario test
   driven by `InputFrame`s. Add a determinism check if the mechanic has
   randomness.
6. **Make it visible.** A view in `view/` and, if it is player-facing, a drive
   step in `tools/drives/` plus a contact sheet (`bash tools/capture.sh`).
7. **Finish.** `bash tools/run_tests.sh` prints ALL OK; update
   `docs/BACKLOG.md`; write a feel card (3-5 things to try, with flags) for
   Santtu.
