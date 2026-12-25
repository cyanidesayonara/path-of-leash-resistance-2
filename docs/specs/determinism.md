# The same sim everywhere (backlog T8)

A replay must play to the same state hash on every platform the game and
its tests run on: Windows (where Santtu plays and every change is tested
before its commit) and Linux (CI), both x86-64, and the browser (WebAssembly,
compared by hand: `docs/research/2026-12-21-web-build.md`). ARM (macOS, Linux on ARM)
is not measured: its compilers may fuse a multiply and an add in the
engine's single-precision vector maths, which IEEE's per-operation rounding
does not cover, so measure a build there before claiming it. ARCHITECTURE.md rule 2 promised that;
T7 found it was not so. PR 15's playtest replays leave each other at tick
3 on Windows and Linux, by the last bit of the human's hand direction, and
grow centimeters and whole leash numbers apart within seconds. It is a
test-and-sim change: nothing a player sees should change. The leash
numbers of a replay do move, since they are chaotic at single precision: a
turn of the hand one float32 ulp larger swings a golden's `reach_lost_max`
by half a meter. Every golden was blessed again for it.

## Why they differ

IEEE 754 makes `+ - * /` and `sqrt` give the one correctly rounded answer
on every machine, so Godot's vector arithmetic (single precision, SSE on
x86-64) and GDScript's `float` (double) agree everywhere. The C library's
transcendental functions do not: `sin`, `cos`, `atan2`, `exp`, `pow` and
`log` are only required to be close, and Windows' and Linux's C libraries
round differently in the last bit for some inputs. Godot calls them for
the GDScript built-ins and for `Vector2.angle`, `angle_to`, `rotated` and
`from_angle`, `Vector3.angle_to` and `rotated`, `Basis`, `Quaternion`,
`slerp`, `lerp_angle`, `ease` and `randfn`.

## The rule

The sim (everything under `sim/`) calls none of them. It uses `SimMath`
(`sim/sim_math.gd`) instead: `sin`, `cos`, `atan2`, `exp`, `angle(v)`,
`angle_to(a, b)`, `turn(ax, ay, bx, by)` and `rotated(v, a)`, built from
`+ - * /` and `floor` only, which makes them bit-identical everywhere.
Godot's `**` is the C library's `pow`. `wrapf`, `fposmod`,
`snappedf`, `floor`, `sqrt`, `normalized` and `length` stay: they are exact.
`tools/check.py determinism` fails a call to any of the others in `sim/`,
outside `sim_math.gd`.

### A bare call

Inside `sim_math.gd` the class is named too: `SimMath.atan2(`, never
`atan2(`. GDScript takes a bare name for its own built-in first, whatever
function of that name stands beside it. `angle`, `turn` and `rotated` did
that until 2026-12-23, so they were the C library's after all, one bit off
`SimMath.atan2` on 17% of angles. Linux and the browser disagree on some of
those, and La Gavina's circle drifted in the web build. The check reads
`sim_math.gd` as well now, and two goldens were blessed again.

## The functions

The polynomials and constants are fdlibm's (Sun's freely distributable
libm, the source of most C libraries' versions), in double precision. The
answers are not the C library's, only close to them: what matters is that
they are the same everywhere.

| Function | Method | Against the C library (200,000 inputs each, Windows) |
|---|---|---|
| `sin`, `cos` | reduce by pi/2 in three parts (Cody-Waite, without the reduction tail fdlibm hands its kernels), then fdlibm's kernels on [-pi/4, pi/4] | one ulp off on 10-16% of inputs in [-2000, 2000], never more than 1.1e-16 absolute; relative error up to 1e-12 right beside a multiple of pi, where the answer is near 0 |
| `atan2` | fdlibm's `atan` with its four breakpoints, quadrants and signed zeros as the C library | one ulp off on 18% of inputs in [-3, 3] squared |
| `exp` | reduce by ln 2 in two parts, fdlibm's rational kernel, scale by an exact power of two | one ulp off on 10% of inputs in [-1, 0]; within one ulp on [-30, 30]; clamped to [-700, 700] |

Godot reads a float literal to within an ulp, not exactly: ten of the 44
constants came out one bit off, the same way on both platforms, but not
fdlibm's. So each constant is written as an integer over a power of two
(`1686629713 / float(1 << 30)`), which Godot folds exactly, with its
decimal beside it. Godot also folds a written `-0.0`, and `0.0 * -1.0`
inside a test script, to `+0.0`: a test that needs negative zero builds
it from its bytes.

`angle`, `angle_to`, `turn` and `rotated` take their components as doubles
and do in double precision what Godot does in single, so their results move
in the last bits against the engine's; every golden was blessed again for
it. `RopeSim._turn` and the rope's coil now take one `turn` (an `atan2` of
the cross and dot products) where they took the difference of two angles.

## How it can fail

- A constant read differently, or mistyped: the unit test pins all 44
  constants' bits to fdlibm's. Pinning outputs alone would not do: a
  one-bit slip in a polynomial coefficient almost never changes a rounded
  answer, and a table of 16,000 outputs still missed 29 of the 44 slips.
- A platform that computes differently: the unit test also pins the bits
  of a table of outputs, every `atan` interval included, so it fails on
  CI's Linux run, not as a drifting replay.
- A new call to the C library in `sim/`: the `determinism` check.
- A call hidden in an engine method not on the list above: the golden pins,
  now held on Linux as well, fail on CI.

## Tests

- `tests/unit/test_sim_math.gd`: every constant's bits, each function
  against Godot's own to within its error above over a sweep of inputs, the
  special cases (zeros and negative zeros, the axes, the quadrants of
  `atan2`), the output bits of a fixed table, and `Solid`'s cached cos and
  sin following its yaw.
- `tests/tools/test_check.py`: the `determinism` check catches each planted
  route to the C library in `sim/` (`sin (`, `.angle_to(`,
  `.angle_to_point(`, `exp(`, `**`, `db_to_linear(` among them) and passes
  `SimMath`.
- The goldens (`tests/goldens/`), blessed on Windows, hold their pins on
  CI's Linux on every pull request: the cross-platform check, every time.
  Measured before that: PR 15's five playtest replays and the four goldens
  play to the same hash at every checkpoint on both.

## Cost

A GDScript call instead of a C one: about 0.6 microseconds against 0.1. The
sim made over 300 a step in the rope budget test, nearly all of them the
cos and sin of a solid's yaw, which bodies recomputed on every test against
a box; `Solid` now works them out when its yaw is set, and the sim makes
about five calls a step. Two ropes cost 1.52 ms a step
against `main`'s 1.53 on the same machine, the world 1.96 ms against 2.0
(`tests/scenario/test_rope_pair.gd`).
