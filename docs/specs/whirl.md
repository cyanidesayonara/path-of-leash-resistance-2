# Spec: whirl and fling (backlog 17)

Status: draft 1, 2026-12-06. The other way a coil comes off a pole (after
`round_pole_dir` in backlog 16). Sources: PoLR 1 (`main.gd` arming,
`human.gd` whirl/fling), ported via `docs/research/2026-12-06-port-audit.md`
at 68 px = 1 m.

## What it must do

1. **Arming.** When the leash is wound at least `0.55` turns round a pole
   (`nearest_pole >= 0`) and pulled taut (`tension >= ARM_TENSION`) for
   `0.25 s`, the human begins whirling round that pole.
2. **Orbiting (`WHIRLING`).** The human orbits the pole on the ground plane
   at `max(pole.radius + HumanSim.RADIUS + 0.15, 0.56 m)`, accelerating up
   to `20 rad/s` in the unwinding direction, with `rope.whirl = true` so
   the coil slips smoothly off the pole.
3. **Flinging (`FLUNG`).** After spinning through the turn budget
   (`0.6` to `4.0` turns, scaled by the initial wrap) or hitting the `3.5 s`
   timeout, the human launches tangentially at `5.3` to `14.0 m/s`, sets
   `rope.free_slip = 0.8 s` so the remaining leash slides free, and glides
   to a damped stop (colliding cleanly with solids).
4. **Cooldown (`COOLDOWN`).** After the fling ends, `0.9 s` elapses before
   the human can arm another whirl, preventing immediate re-whirl loops.
5. **Deterministic and cheap.** One `WhirlSim` per pair in `SimWorld`,
   stepped at 120 Hz, fully serialized in `write_state()`, under 0.02 ms
   per step.

## Constants (68 px = 1 m)

| Constant | Value | Units / meaning |
|---|---|---|
| `ARM_TIME` | `0.25` | s, sustained coil + tension needed to start whirling |
| `ARM_TURNS` | `0.55` | turns, minimum wrap round `nearest_pole` |
| `ARM_TENSION` | `8.0` | m/s^2, minimum tug tension to arm |
| `REARM_TIME` | `0.9` | s, cooldown after a fling |
| `ORBIT_RADIUS` | `0.56` | m (38 px), minimum orbit radius round pole |
| `ORBIT_PAD` | `0.15` | m, clearance beyond `pole.radius + HumanSim.RADIUS` |
| `OMEGA_START` | `6.0` | rad/s, initial angular speed |
| `OMEGA_ACCEL` | `18.0` | rad/s^2, angular acceleration while whirling |
| `OMEGA_MAX` | `20.0` | rad/s, maximum angular speed |
| `FLING_MIN` | `5.3` | m/s (360 px/s), minimum tangential launch speed |
| `FLING_MAX` | `14.0` | m/s (950 px/s), maximum tangential launch speed |
| `TURN_BUDGET_MIN` | `0.6` | turns, minimum spin before fling |
| `TURN_BUDGET_MAX` | `4.0` | turns, maximum spin before fling |
| `WHIRL_TIMEOUT` | `3.5` | s, safety cap on orbit duration |
| `FREE_SLIP_TIME` | `0.8` | s, `rope.free_slip` granted on launch |
| `FLING_DAMP` | `3.2` | 1/s, damping on fling slide velocity |
| `FLING_STOP_SPEED` | `0.5` | m/s, speed below which fling ends |
| `FLING_MAX_TIME` | `2.0` | s, safety cap on fling slide duration |

## Visual feedback (`view/`)

- `CapsuleView`: leans the human capsule outward while `WHIRLING` (violet
  tint) and tilts along velocity while `FLUNG` (magenta tint).
- `RopeView`: tints the leash electric cyan while `rope.whirl` is active.

## Failure modes

- **Perpetual orbit:** prevented by `WHIRL_TIMEOUT` (3.5 s).
- **Clipping into thick poles (trees):** prevented by
  `orbit_r = max(ORBIT_RADIUS, pole.radius + HumanSim.RADIUS + ORBIT_PAD)`.
- **Immediate re-whirl:** prevented by `COOLDOWN` (`0.9 s`) and
  `rope.free_slip = 0.8 s` clearing the coil.
- **Tug fighting the whirl:** `TugSim` is reset on whirl entry and skipped
  while `WhirlSim.is_active()` (`WHIRLING` or `FLUNG`).

## Tests (before the code)

- **Arming and orbit:** wrapping a lamppost and pulling taut arms after
  `0.25 s`, enters `WHIRLING`, sets `rope.whirl = true`, and orbits outside
  the pole's clearance.
- **Fling and free slip:** completing the turn budget launches the human
  tangentially at `[FLING_MIN, FLING_MAX]`, sets `rope.free_slip > 0`, and
  slides the human cleanly to a stop before entering `COOLDOWN`.
- **Timeout guard:** a whirl with `WHIRL_TIMEOUT` always terminates in
  `FLUNG` and never loops forever.
- **Determinism:** every `WhirlSim` field is in `write_state()` and a full
  wrap -> whirl -> fling session replays to the identical `state_hash()`.

## Proof

A drive, `tools/drives/whirl_and_fling.json`: dog laps `lamp_s1`, pulls taut
to trigger the whirl, captures the human whirling around the lamppost, then
flung down the sidewalk, plus budget sample on both GPUs.
