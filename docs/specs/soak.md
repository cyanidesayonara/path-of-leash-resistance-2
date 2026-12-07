# Soak runs (backlog T6)

Seeded random play on every layout for thousands of ticks, with the game's
promises checked on every tick. It finds the bugs a person would find by
fooling around, before Santtu fools around (ARCHITECTURE.md, Verification:
"a stress soak"). It is a test, not a feature: nothing in the game changes.

## The player

Each pair's dog is driven by a seeded monkey (`SimRng` stream `soak_p<i>`),
so a soak is a replay: the same seed gives the same run. It switches
behaviour every 0.3-3 s:

| Behaviour | Intent |
|---|---|
| wander | one random direction, sprint now and then |
| circle | laps round the nearest pole, either way, 0.6-1.6 m out (wraps, whirls, flings) |
| tug | straight away from the human, then plant (tug, the conversation, yanks) |
| sit | no input, sometimes plant |

## What is checked, every tick

| Invariant | Holds when | Tolerance |
|---|---|---|
| finite | every body position and velocity, rope point, rope length, stretch and tension is a number | none |
| rope above its floor | every rope point is at or above the floor under it (`RopeObstacles.floor_at`) | 0.05 m; one tick in three |
| rope outside solids | no rope point lies inside a pole's or box's footprint below its top and above its bottom | 0.05 m |
| bodies outside solids | `Collide.push_out` leaves every dog and human where they are | 0.02 m |
| the leash holds | rope `length` at most `RopeSim.STRETCH_CAP` times the reel; during a yank the reel is `TugSim.base_rest` | 0.05 of the reel; over it for 12 ticks (0.1 s) |
| the dogs stay framed | while the screen is not split (one pair, or two pairs close together) the camera rig keeps every dog on screen; off screen at most 0.5 s at a time (sampled every drawn frame) | 0.5 s |
| whirls end | a whirl leaves `WHIRLING` within `WhirlSim.WHIRL_TIMEOUT` (a guard on the timeout itself, which `WhirlSim` already enforces) | two ticks |
| determinism | one run played twice gives the same final `state_hash` | none |

Why the tolerances are what they are (each found by the first soak):

- **One tick under the floor.** The rope looks up each point's floor once a
  step, before its iterations (`RopeSim._find_floors`), so a point that
  crosses a kerb mid-step sits under the new floor until the next step
  lifts it. Under it again within the next two ticks is a breach.
- **The reel during a yank.** A yank eases `rope.rest` down by 1.75 m in
  0.2 s, faster than the cap can bring the dog in; the leash itself never
  got shorter, so the check measures against the full reel then.
- **0.1 s over the cap.** `stretch` is measured inside the rope step, before
  the cap moves the bodies, and a fling moves the human up to 0.12 m a
  tick; spikes of a few ticks are the step order, not a leash that gives.
  Over the cap for longer than 0.1 s is a breach. The 0.05 itself is
  0.25 m on the 5 m reel: about two ticks of a sprinting dog and a walking
  human moving apart after the cap has run.

A breach is reported once per invariant per run, with the seed, the tick
and the values. The run records its inputs as a `Replay` (`Soak.replay`),
and the long soak saves it on a breach, so `--replay=` plays the breach
back in the game.

The first soak also found a real bug: a human pulled off their route walked
straight back through bollard_1 (the walk never collided). `HumanSim.step`
now collides, with a regression test in `tests/unit/test_sim_core.gd`.

## Found by the first long soak (2026-12-07)

50 seeds, 120 s, one and two pairs on the test street: 100 runs, 63 with a
breach. These are bugs in the game, left for their own change, so the
weekly soak stays red until they are fixed (`bash tools/soak.sh` saves the
replay of each):

- **The camera loses the dog** (60 runs: 15 with one pair, 45 with two):
  off screen for up to 1.8 s, every time with the follow distance at its
  1.5 m minimum, mostly round bollard_1 and the plaza (x 18-27). For
  example seed 9, one pair, tick 10845.
- **The cap does not hold round a pole** (11 runs): wound round a lamppost
  while the human walks on, the rope stays at 1.20-1.32 times the reel for
  seconds. For example seed 35, one pair, tick 5156.
- **A whirl that starts during a yank keeps the yank's reel** (seed 14, one
  pair, tick 6721): `WhirlSim` arms without looking at the tug, calls
  `tug.reset`, which leaves `rope.rest` eased in, and the next `tug.step`
  copies it into `base_rest`: the leash stays at 0.7 of its length.
- **A rope point inside a wall** (seed 15, two pairs, tick 11194): 0.13 m
  inside obstacle 20 at (46.0, 0.5, -4.5).
- **A risk, not yet seen:** a human whose route lies straight across a box
  face now stops against it (`HumanSim.step` collides but does not steer).

## Coverage

A soak that never wraps a pole proves nothing. Each run counts ticks with a
contact, a full wrap (|winding| >= 1), a whirl, a fling and a yank, and the
short soak fails if, over all its runs, any of them is zero.

## Sizes

- **Short**, in every `run_tests.sh` (`tests/scenario/test_soak.gd`): the test
  street, seeds 1-3 with one pair and 4 with two, 15 s of sim each, and one
  2 s run played twice and replayed. About 8 s of wall time: the sim itself
  is most of it (1.4 ms a tick with two pairs; the checks add a quarter).
- **Long**, weekly in CI and by hand (`tools/soak.gd`): every layout, 50
  seeds, 120 s each, one and two pairs, split over one process a core.
  `bash tools/soak.sh [seeds] [seconds] [jobs]`; out/soak/ holds each
  job's log, `summary.txt` and the replay of every breach. About 11 minutes
  on the laptop with 4 processes; CI uploads the replays as `soak-replays`
  when a breach fails the run.

## Tests

- `tests/unit/test_soak.gd`: each invariant catches a planted fault (a NaN, a
  point under the floor, a point inside a pole, a human inside a bollard, an
  overstretched rope, a dog off screen, a stuck whirl) and passes a clean
  world; the monkey is deterministic.
- `tests/scenario/test_soak.gd`: the short soak, with its coverage, and one
  run played twice and replayed to the same hash.
- `tests/unit/test_sim_core.gd`: the human walking back goes round a
  bollard (the bug the first soak found).
