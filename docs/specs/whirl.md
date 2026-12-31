# Spec: whirl and fling (backlog 17)

Status: draft 4, 2026-12-08, tuned after the PR 12 playtest, untangled
after the PR 13 playtest, the dog made the anchor after the PR 15 playtest. The other way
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
   the coil slips smoothly off the pole. The leash hand follows the leash
   round the body (`HumanSim.follow_leash`, `leash.md`), so the leash runs
   straight in, never round the body. The stretch cap moves the human,
   never the dog: she is the anchor they swing from (PR 15 playtest: each
   lap reeled her in towards the post).
3. **Flinging (`FLUNG`).** After spinning through the turn budget
   (`0.6` to `3.25` turns, scaled by the initial wrap) or hitting the `3.5 s`
   timeout, the human launches at `2.5` to `7.0 m/s` along the orbit's
   tangent turned `FLING_OUT` (35 degrees) outward, so they leave the post
   instead of skimming round it (a stumble of about two meters, not a
   launch; the leash, not the throw, has the last word on where they
   land, and the dog stays put), sets
   `rope.free_slip = 1.2 s` so the remaining leash slides free, and glides
   to a damped stop (colliding cleanly with solids).
4. **Cooldown (`COOLDOWN`).** After the fling ends, `0.9 s` elapses before
   the human can arm another whirl, preventing immediate re-whirl loops.
   A leash on the pavement passes under the human's shoes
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
| `TURN_BUDGET_MAX` | `3.25` | turns, maximum spin before fling (leaves a full 360-deg sweep once Super Whirl charges) |
| `WHIRL_TIMEOUT` | `3.5` | s, safety cap on orbit duration |
| `FREE_SLIP_TIME` | `1.2` | s, `rope.free_slip` granted on launch (a slower fling needs longer) |
| `FLING_DAMP` | `3.5` | 1/s, damping on fling slide velocity |
| `FLING_OUT` | `35` | degrees the fling turns outward of the orbit's tangent |
| `FLING_STOP_SPEED` | `0.5` | m/s, speed below which fling ends |
| `FLING_MAX_TIME` | `2.0` | s, safety cap on fling slide duration |

## Aimed Super Whirl (Hammer-Throw + Soft Magnetism)

Santtu, 2026-12-29: make the whirl a skill-based move that can be aimed at
targets, and add a stronger Crash Bandicoot-style spinning human ("Super
Whirl") that scatters loose props and wears down bosses.

1. **Hammer-Throw release.** While `WHIRLING`, `aim_heading()` gives the exact
   launch direction at the current orbit angle (`tangent` turned `FLING_OUT`
   outward). Once `turns_done >= MIN_RELEASE_TURNS` (`0.35` turns), a **fresh
   Plant tap** (`Space` / `A`, rising edge of `release`) launches immediately at
   that angle; holding Plant from before does not abort the whirl. Otherwise the
   human orbits until `turn_budget` (or `WHIRL_TIMEOUT`).
2. **Soft magnetism.** On launch, `WhirlSim.aim_snap(raw, from, targets)`
   checks active aim targets (a live boss, and future street pests) within
   `AIM_MAGNET_RANGE` (`7.5 m`) and `AIM_MAGNET_DEG` (`18` degrees) of the
   raw heading, snapping onto the closest-angled target.
3. **Super Whirl (`super_spin`).** Completing `SUPER_TURNS` (`2.2` turns,
   reached from a ~1.6+ lap wrap) before launch charges a Super Whirl
   (`super_charge()` reaches `1.0`). When launched charged:
   - `super_spin = true`: launches up to `SUPER_FLING_MAX` (`10.5 m/s`) with
     lighter damping (`SUPER_FLING_DAMP = 2.2`), spinning the human rapidly
     around their vertical axis (`spin_angle` at `SUPER_SPIN_RATE = 26 rad/s`).
   - **Loose props (`PropPushers`):** widens the human's kinematic
     `CapsuleShape3D` radius (`SUPER_PUSHER_SCALE = 2.4`) so loose chairs,
     cups, and cones are obliterated on contact.
   - **Boss damage (`BossSim.hit_by_spin`):** colliding within
     `SUPER_HIT_RADIUS + boss.spin_body_radius()` (`1.35 m` plus body radius)
     and `1.8 m` vertically of any live boss spin point in parts 1 or 2 deals
     `+1` `wear` (at most once per fling via `hit_boss`) and bounces the human
     off cleanly without cracking the phone.
   - **Risk/reward:** slamming a spinning human into a solid wall or another
     lamppost still triggers `hard_hit` and cracks/breaks the phone.
   - **Combo:** landing cleanly from a `super_spin` scores `SUPER WHIRL`
     (`600` points) in `ComboSim` instead of `FLING`.

| Constant | Value | Units / meaning |
|---|---|---|
| `MIN_RELEASE_TURNS` | `0.35` | turns before release-to-launch is enabled |
| `SUPER_TURNS` | `2.2` | orbit turns needed to charge a Super Whirl (~1.6+ lap wrap) |
| `SUPER_FLING_MAX` | `10.5` | m/s, peak launch speed of a Super Whirl |
| `SUPER_FLING_DAMP` | `2.2` | 1/s, lighter glide damping during a Super Whirl |
| `SUPER_SPIN_RATE` | `26.0` | rad/s, Crash-style vertical spin while `super_spin` |
| `AIM_MAGNET_DEG` | `18.0` | degrees, soft-magnetism cone around aim targets |
| `AIM_MAGNET_RANGE` | `7.5` | m, max target distance for soft magnetism |
| `SUPER_HIT_RADIUS` | `1.35` | m, base hit radius against a boss during `super_spin` |

## Visual feedback (`view/`)

- `CapsuleView`: leans the human outward while `WHIRLING`; during `super_spin`
  in `FLUNG`, spins the human rapidly around Y (`whirl.spin_angle`) with arms
  wide (`HumanBody.Mood.WHIRL`).
- `WhirlAimView` (owned by `CapsuleView`): while `WHIRLING`, draws a sweeping
  ground aim arrow from the human along `aim_heading()` — saffron while
  charging, magenta when `is_super_ready()`, and turquoise when magnetized
  onto a target. While `super_spin` is active in `FLUNG`, draws a spinning
  tornado ring around the human.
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
- **Double-hitting a boss on one spin:** prevented by `hit_boss = true` on
  the first contact, cleared on reset/re-arm.
- **A tangle after the whirl** (PR 13 playtest: "the human gets tangled on
  the leash while spinning and ends up in a tangle"): facing along the
  orbit put the hand outside it one way round, so the leash wrapped the
  body; a tangential fling skimmed the post and the dog's pull wound the
  human back onto it; slack from the landing ringed the feet and cinched.
  Prevented by the hand following the leash (`HumanSim.follow_leash`,
  `leash.md`), the outward fling and the feet gap.
- **Tug fighting the whirl:** `TugSim` is reset on whirl entry and skipped
  while `WhirlSim.is_active()` (`WHIRLING` or `FLUNG`).

## Tests (before the code)

- **Arming and orbit:** wrapping a lamppost and pulling taut arms after
  `ARM_TIME`, enters `WHIRLING`, sets `rope.whirl = true`, and orbits outside
  the pole's clearance.
- **Fling and free slip:** completing the turn budget launches the human
  `FLING_OUT` (35 degrees) outward of the orbit's tangent at
  `[FLING_MIN, FLING_MAX]`, sets `rope.free_slip > 0`, and
  slides the human cleanly to a stop before entering `COOLDOWN`.
- **Hammer-throw release:** a fresh Plant tap (`release = true` after `false`)
  past `MIN_RELEASE_TURNS` launches early along `aim_heading()`; holding Plant
  continuously or tapping before `MIN_RELEASE_TURNS` keeps spinning.
- **Super Whirl charge and spin:** orbiting past `SUPER_TURNS` sets
  `super_spin = true`, launches above `FLING_MAX` (up to `SUPER_FLING_MAX`),
  and advances `spin_angle`.
- **Soft magnetism:** `WhirlSim.aim_snap` / `snap_heading` snaps onto a target
  within `AIM_MAGNET_DEG` and `AIM_MAGNET_RANGE` (including dead-center
  bullseyes), and ignores targets outside the cone or range.
- **Boss hit:** a `super_spin` human colliding with a live boss deals `+1`
  `wear` once, bounces cleanly without `hard_hit`, and cannot double-hit.
- **Not by accident:** a coil at the cap without the dog straining never
  arms; neither does a planted dog, a light wrap or a soft pull; a strain
  shorter than `ARM_TIME` does not; and looping `lamp_s1` 0.75 to 4.5
  times while the human walks on, then standing or trotting after them,
  never whirls. The 4.5-lap trot would arm without the strain gate, and
  the test says so.
- **No tangle:** wound either way round `lamp_s1` and pulled out or east,
  the leash never wraps the human (`LeashProbe.body_wrap` under 0.3
  turns) in the whirl or the fling, and the human faces along the orbit
  and then the throw (the capsule's lean); a second after the cooldown the human is at least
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
