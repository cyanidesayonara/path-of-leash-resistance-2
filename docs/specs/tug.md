# Spec: tug of war, plant grip, eased yank and the leash conversation (backlog 16)

Status: draft 1, 2026-12-06. Sources: PoLR 1 (`main.gd` tug, `human.gd`
conversation) and the walk (`applyTug`, eased yank), ported via
`docs/research/2026-12-06-port-audit.md` at 68 px = 1 m.

## What it must do

1. **Tug of war.** When the leash stretches past its reel (`stretch > 1.0`),
   spring tension pulls the dog and the human along the rope's end tangents,
   split by inverse effective mass.
2. **Plant grip.** Holding Plant (`Space` / `A`) digs the dog in (Mochi
   does not move at all, `docs/specs/dog-traits.md`): her
   effective mass jumps by `PLANT_GRIP` (14), so she anchors against her
   human's walk instead of being dragged effortlessly.
3. **Pulley and pole shield.** Winding around obstacles adds mechanical
   advantage for the dog (`pulley = 1 + 0.4 * min(turns, 3)`) while
   contact friction shields the human (`shield = 1 / (1 + 0.3 * contacts)`).
4. **No magnetic owner (`round_pole_dir`).** If the human is pulled directly
   into a pole they are coiled around, the pull rotates tangentially around
   the pole in the unwinding direction so the human steps around it instead
   of gluing to its back.
5. **The leash conversation and eased yank.** Sustained hard pulling drains
   the human's patience: they pause (`WAIT`), telegraph a warning (`WARN`),
   and if the dog does not give slack, execute an eased yank (`YANK`) that
   braces the human and smoothly shortens the reel to reel the dog back,
   followed by a grace period (`GRACE`).
6. **Deterministic and cheap.** One `TugSim` per pair in `SimWorld`,
   stepped at 120 Hz, fully serialized in `write_state()`, under 0.05 ms
   per step for two pairs.

## Constants (68 px = 1 m)

| Constant | Value | Units / meaning |
|---|---|---|
| `LEASH_K` | `32.0` | 1/s^2, spring stiffness on overshoot `max(0, length - rest)` |
| `TENSION_CAP` | `23.5` | m/s^2 (1600 px/s^2), maximum spring acceleration |
| `DOG_MASS` | `1.0` | base mass when idle |
| `DOG_PULL_MULT` | `2.0` | mass multiplier when the dog holds a move input |
| `PLANT_GRIP` | `14.0` | mass multiplier when the dog holds Plant |
| `HUMAN_MASS` | `4.0` | base mass walking |
| `YANK_HUMAN_MASS` | `12.0` | braced human mass during `YANK` |
| `SHIELD_PER_CONTACT` | `0.3` | `shield = 1 / (1 + 0.3 * contacts)` |
| `PULLEY_PER_TURN` | `0.4` | `pulley = 1 + 0.4 * min(abs(static_winding), 3.0)` |
| `DOG_PULL_DAMP` | `6.0` | 1/s, damping on leash-induced dog pull velocity |
| `HUMAN_PULL_DAMP` | `12.0` | 1/s, damping on human tug velocity |
| `PATIENCE_HARD` | `13.2` | m/s^2 (900 px/s^2), tension threshold that drains patience |
| `PATIENCE_DRAIN` | `0.14` | 1/s while tension >= `PATIENCE_HARD` |
| `PATIENCE_REFILL` | `0.18` | 1/s while tension < `PATIENCE_HARD` |
| `WARN_PATIENCE` | `0.45` | patience level that enters `WARN` |
| `WAIT_MAX` | `4.0` | s, max time the human pauses while being tugged hard |
| `CORRECT_WARN` | `0.8` | s, telegraph before `YANK` (giving slack cancels it) |
| `YANK_TIME` | `0.4` | s, duration of the eased yank |
| `YANK_SHORTEN` | `0.65` | reel multiplier at peak yank (`5.0 * 0.65 = 3.25 m`) |
| `CORRECT_GRACE` | `8.0` | s, cooldown after `YANK` during which patience stays full |

## The model

### 1. Tug forces (`TugSim.step`)

- Overshoot: `over = max(0.0, rope.length - rope.rest)`.
- Raw tension: `tension = min(over * LEASH_K, TENSION_CAP)`.
- Effective masses:
  - `dog_mass = DOG_MASS * (PLANT_GRIP if dog.planted else (DOG_PULL_MULT if moving else 1.0))`
    A light dog (`DogKind` `heft`) has it times her heft, standing or planted;
    running she pulls as hard as any (`docs/specs/dog-traits.md`).
  - `human_mass = YANK_HUMAN_MASS if state == YANK else HUMAN_MASS`
- Share: `inv_d = 1 / dog_mass`, `inv_h = 1 / human_mass`,
  `dog_share = inv_d / (inv_d + inv_h)`, `human_share = 1 - dog_share`.
- Obstacles:
  - `shield = 1.0 / (1.0 + SHIELD_PER_CONTACT * rope.contacts)`
  - `pulley = 1.0 + PULLEY_PER_TURN * min(abs(rope.static_winding), 3.0)`
  - Dog pull acceleration: `tension * dog_share` along `ends()[0]` (flattened on XZ).
  - Human pull acceleration: `tension * human_share * shield * pulley` along
    `human_dir`, where `human_dir` is `ends()[1]` flattened on XZ, rotated
    around `rope.nearest_pole` by `round_pole_dir` if `human_dir` points into
    that pole (within `radius + HumanSim.RADIUS + 0.35 m` and `dot(human_dir, to_pole) > 0.35`).
- Integration:
  - Dog: add pull acceleration `* dt` to `dog.velocity` (when planted, dog
    stays anchored except for stretch-cap skid, which uses the same
    `dog_mass` and `human_mass`).
  - Human: add pull acceleration `* dt` to `human.velocity`, damp by
    `exp(-HUMAN_PULL_DAMP * dt)`, integrate `human.position += human.velocity * dt`,
    and collide against solids.
- Stretch cap: `SimWorld` passes `tug.dog_mass` and `tug.human_mass` into
  `rope.cap(dog_mass, human_mass)`, so both spring tug and the hard cap
  respect plant grip and yank bracing.

### 2. Leash conversation and eased yank

States: `CALM`, `WAIT`, `WARN`, `YANK`, `GRACE`.

- `CALM`: human walks normally (`human.paused = false`). If
  `tension >= PATIENCE_HARD`, drain `patience` by `PATIENCE_DRAIN * dt` and
  enter `WAIT` (human pauses to see what the dog is doing) once `patience < 0.95`.
  Otherwise refill `patience` up to `1.0`.
- `WAIT`: human pauses (`human.paused = true`) up to `WAIT_MAX` while the
  dog holds them: planted on a taut leash (`stretch > 1.0`), or pulling with
  `tension >= PATIENCE_HARD * 0.85` (hysteresis, `WAIT_RELEASE_MULT`). A
  paused human stops pulling, so tension alone would let a planted dog off
  at once. When she lets go, or the leash goes slack, return to `CALM`.
  If `patience <= WARN_PATIENCE` (or `state_timer >= WAIT_MAX`), enter `WARN`.
- `WARN`: human pauses (`human.paused = true`) for `CORRECT_WARN` (0.8 s)
  telegraphing the yank. Held the same way, with tension at
  `PATIENCE_HARD * 0.5`; when she lets go or the leash goes slack, cancel
  back to `CALM`. When `state_timer >= CORRECT_WARN`, enter `YANK`.
- `YANK`: human braces (`human.paused = true`, `human_mass = YANK_HUMAN_MASS`)
  for `YANK_TIME` (0.4 s). `rope.rest` eases smoothly along a sine arch from
  `base_rest` down to `base_rest * YANK_SHORTEN` at `t = 0.5` and back to
  `base_rest` at `t = 1.0`. When `state_timer >= YANK_TIME`, restore
  `rope.rest = base_rest`, refill `patience = 1.0`, and enter `GRACE`.
- `GRACE`: human walks normally (`human.paused = false`) for `CORRECT_GRACE`
  (8.0 s); patience does not drain. When finished, return to `CALM`.

### 3. Visual feedback (`view/`)

- `RopeView`: interpolates leash color toward warm coral-red as tension rises
  (bright flash during `YANK`).
- `CapsuleView`: crouches the dog slightly when `dog.planted`; shows `WARN` and
  `YANK` on the human by bracing posture and face without recoloring the top.

## Failure modes

- **Infinite yank loop:** prevented by `GRACE` (8 s) and `patience = 1.0`
  reset on yank completion.
- **Planted dog un-yankable:** prevented by `YANK_HUMAN_MASS = 12` and
  `YANK_SHORTEN = 0.65`, which reels the stretch cap in 1.75 m so even a
  planted dog is pulled back.
- **Magnetic owner behind pole:** prevented by `round_pole_dir` rotating the
  pull tangentially in the unwinding direction when `human_dir` points into
  `nearest_pole`.
- **Reel drift:** `TugSim` stores `base_rest` and always restores
  `rope.rest = base_rest` when leaving `YANK`.

## Tests (before the code)

- **Plant grip:** a planted dog holds her human back far more than an idle
  dog (human walks much less distance; dog skids much less).
- **Active pull vs idle:** a dog holding move input resists the human more
  than an idle dog.
- **Pulley and pole shield:** formulas match the spec bounds (`shield < 1`
  with contacts, `pulley > 1` with winding capped at 3 turns).
- **Magnetic owner (`round_pole_dir`):** a human pulled into a coiled pole
  gets a tangential pull around the pole instead of directly into it.
- **Conversation & cancel:** hard pull drains patience -> `WAIT` -> `WARN`;
  giving slack during `WARN` cancels back to `CALM` without yanking.
- **Eased yank & grace:** holding hard pull through `WARN` triggers `YANK`,
  shortens `rope.rest` to `0.65 * base_rest` at peak, reels the dog toward
  the human, restores `rope.rest`, and enters `GRACE`.
- **Determinism:** every `TugSim` field is in `write_state()` and a session
  with planting and yanking replays to the exact same `state_hash()`.

## Proof

A drive, `tools/drives/tug_and_yank.json`: dog plants against the walking
human (showing plant brace and taut rope), holds through `WARN` into `YANK`
(showing human telegraph and dog reeled back), plus budget sample on both
GPUs.
