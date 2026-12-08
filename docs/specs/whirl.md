# Spec: whirl and fling (backlog 17)

Status: draft 3, 2026-12-08, tuned after the PR 12 playtest, untangled
after the PR 13 playtest. The other way
a coil comes off a pole (after `round_pole_dir` in backlog 16). Sources:
PoLR 1 (`main.gd` arming, `human.gd` whirl/fling), ported via
`docs/research/2026-12-06-port-audit.md` at 68 px = 1 m.

## What it must do

1. **Arming.** When the leash is wound round a pole (`nearest_pole >= 0`,
   `ARM_TURNS` measured, about a lap and a quarter run round it), pulled
   hard (`tension >= ARM_TENSION` to start, `ARM_TENSION_HOLD` to keep
   going) and the dog herself strains against it, for `ARM_TIME`
   (`0.6 s`; a gap counts back down at the same rate), the human begins
   whirling round that pole. The dog strains when she moves
   (`|move| >= STRAIN_INPUT`) within 60 degrees of straight away from
   where the rope leaves her collar (`WhirlSim.dog_strains`). A planted
   dog holds and does not strain: the human pulls. A dog that loops a
   post in passing while her human walks on is pulled taut by the human,
   not by her, and never whirls (PR 12 playtest: "way too easy to do even
   accidentally"). From the lap's end a whirl arms in about 0.75-1.75 s:
   the pull takes up the slack, then `ARM_TIME`.
2. **Orbiting (`WHIRLING`).** The human orbits the pole on the ground plane
   at `max(pole.radius + HumanSim.RADIUS + 0.15, 0.56 m)`, accelerating up
   to `12 rad/s` in the unwinding direction, with `rope.whirl = true` so
   the coil slips smoothly off the pole. The human faces so the leash hand
   (their right) points at the pole, whichever way the orbit turns: the
   leash runs straight in, never round the body.
3. **Flinging (`FLUNG`).** After spinning through the turn budget
   (`0.6` to `2.5` turns, scaled by the initial wrap) or hitting the `3.5 s`
   timeout, the human launches at `2.5` to `7.0 m/s` along the orbit's
   tangent turned `FLING_OUT` (35 degrees) outward, so they leave the post
   instead of skimming round it (a stumble of about two meters, not a
   launch), the leash hand still towards the post, sets
   `rope.free_slip = 1.2 s` so the remaining leash slides free, and glides
   to a damped stop (colliding cleanly with solids).
4. **Cooldown (`COOLDOWN`).** After the fling ends, `0.9 s` elapses before
   the human can arm another whirl, preventing immediate re-whirl loops.
   A human with the leash round their body (`body_wrap` at least
   `UNTANGLE_FROM`) turns out of it at `UNTANGLE_RATE`, the hand following
   the leash round. A leash on the pavement passes under the human's shoes
   (`RopeObstacles.FEET_GAP`, `docs/specs/rope.md`), so the slack from the
   landing cannot ring their feet.
5. **Deterministic and cheap.** One `WhirlSim` per pair in `SimWorld`,
   stepped at 120 Hz, fully serialized in `write_state()`, under 0.02 ms
   per step.

## Constants (68 px = 1 m)

| Constant | Value | Units / meaning |
|---|---|---|
| `ARM_TIME` | `0.6` | s, sustained coil + tension + strain needed to start whirling |
| `ARM_TURNS` | `0.75` | measured turns round `nearest_pole` (a lap and a quarter run reads about 0.7-1.1) |
| `ARM_TENSION` | `18.0` | m/s^2, tug tension to start arming (cap `23.5`) |
| `ARM_TENSION_HOLD` | `15.0` | m/s^2, tug tension to keep arming once started |
| `STRAIN_INPUT` | `0.6` | move magnitude that counts as the dog pulling |
| `STRAIN_DOT` | `0.5` | cos of the widest angle between her move and straight away from her rope |
| `STRAIN_REACH` | `0.3` | m from the collar to the rope point that gives the pull direction |
| `REARM_TIME` | `0.9` | s, cooldown after a fling |
| `ORBIT_RADIUS` | `0.56` | m (38 px), minimum orbit radius round pole |
| `ORBIT_PAD` | `0.15` | m, clearance beyond `pole.radius + HumanSim.RADIUS` |
| `OMEGA_START` | `5.0` | rad/s, initial angular speed |
| `OMEGA_ACCEL` | `10.0` | rad/s^2, angular acceleration while whirling |
| `OMEGA_MAX` | `12.0` | rad/s, maximum angular speed |
| `FLING_MIN` | `2.5` | m/s, minimum tangential launch speed |
| `FLING_MAX` | `7.0` | m/s, maximum tangential launch speed (PoLR 1's 14.0 read as violent) |
| `TURN_BUDGET_MIN` | `0.6` | turns, minimum spin before fling |
| `TURN_BUDGET_MAX` | `2.5` | turns, maximum spin before fling |
| `WHIRL_TIMEOUT` | `3.5` | s, safety cap on orbit duration |
| `FREE_SLIP_TIME` | `1.2` | s, `rope.free_slip` granted on launch (a slower fling needs longer) |
| `FLING_DAMP` | `3.5` | 1/s, damping on fling slide velocity |
| `FLING_OUT` | `35` | degrees the fling turns outward of the orbit's tangent |
| `WRAP_REACH` | `0.45` | m round the human's axis that `body_wrap` follows the leash |
| `UNTANGLE_FROM` | `0.25` | turns of leash round the body that make the human turn out of it |
| `UNTANGLE_RATE` | `8.0` | rad/s the human turns to unwind it |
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
  `rope.free_slip = 1.2 s` clearing the coil.
- **Accidental whirl:** a loop round a post in passing, then standing or
  trotting after the human, winds over a turn and the human's walk pulls
  it to the cap. Prevented by the strain gate: the human pulling is not
  the dog pulling.
- **A tangle after the whirl** (PR 13 playtest: "the human gets tangled on
  the leash while spinning and ends up in a tangle"): facing along the
  orbit put the hand outside it one way round, so the leash wrapped the
  body; a tangential fling skimmed the post and the dog's pull wound the
  human back onto it; slack from the landing ringed the feet and cinched.
  Prevented by the hand to the pole, the outward fling, the feet gap and
  the untangling turn.
- **Tug fighting the whirl:** `TugSim` is reset on whirl entry and skipped
  while `WhirlSim.is_active()` (`WHIRLING` or `FLUNG`).

## Tests (before the code)

- **Arming and orbit:** wrapping a lamppost and pulling taut arms after
  `ARM_TIME`, enters `WHIRLING`, sets `rope.whirl = true`, and orbits outside
  the pole's clearance.
- **Fling and free slip:** completing the turn budget launches the human
  tangentially at `[FLING_MIN, FLING_MAX]`, sets `rope.free_slip > 0`, and
  slides the human cleanly to a stop before entering `COOLDOWN`.
- **Not by accident:** a coil at the cap without the dog straining never
  arms; neither does a planted dog, a light wrap or a soft pull; a strain
  shorter than `ARM_TIME` does not; and looping `lamp_s1` 0.75 to 3.5
  times while the human walks on, then standing or trotting after them,
  never whirls. The 3.5-lap trot would arm without the strain gate, and
  the test says so.
- **No tangle:** wound either way round `lamp_s1` and pulled out or east,
  the leash never wraps the human (`body_wrap` under 0.3 turns) in the
  whirl or the fling; a second after the cooldown the human is at least
  1 m from the post, the coil is off it, the leash is off the human, and
  there has been one whirl.
- **On purpose:** a lap and a half round `lamp_s1` with the human
  standing, then pulling straight out from the post or away east, arms
  within `ARM_TIME + 0.5 s` of the lap's end; a pull that eases from
  `ARM_TENSION` to above `ARM_TENSION_HOLD` keeps arming; straining is
  judged against where the rope leaves the collar, not the human.
- **Timeout guard:** a whirl with `WHIRL_TIMEOUT` always terminates in
  `FLUNG` and never loops forever.
- **Determinism:** every `WhirlSim` field is in `write_state()` and a full
  wrap -> whirl -> fling session replays to the identical `state_hash()`.

## Proof

A drive, `tools/drives/whirl_and_fling.json`: dog laps `lamp_s1`, pulls taut
to trigger the whirl, captures the human whirling around the lamppost, then
flung down the sidewalk, plus budget sample on both GPUs.
