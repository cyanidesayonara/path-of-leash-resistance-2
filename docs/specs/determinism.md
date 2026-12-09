# The same sim everywhere (backlog T8)

A replay must play to the same state hash on every platform the game and
its tests run on: Windows (where Santtu plays and every change is tested
before its commit) and Linux (CI). ARCHITECTURE.md rule 2 promised that;
T7 found it was not so. PR 15's playtest replays leave each other at tick
3 on Windows and Linux, by the last bit of the human's hand direction, and
grow centimeters and whole leash numbers apart within seconds. It is a
test-and-sim change: nothing a player sees should change, beyond the
last-bit drift every golden is blessed again for.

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
`+ - * /` and `floor` only, which makes them bit-identical everywhere. `wrapf`, `fposmod`,
`snappedf`, `floor`, `sqrt`, `normalized` and `length` stay: they are exact.
`tools/check.py determinism` fails a call to any of the others in `sim/`,
outside `sim_math.gd`.

## The functions

The polynomials and constants are fdlibm's (Sun's freely distributable
libm, the source of most C libraries' versions), in double precision:

| Function | Method | Error against the C library |
|---|---|---|
| `sin`, `cos` | reduce by pi/2 in three parts (Cody-Waite), then fdlibm's kernels on [-pi/4, pi/4] | none against Windows' over 200,000 inputs in [-2000, 2000]; under 1e-15 against Linux's |
| `atan2` | fdlibm's `atan` with its four breakpoints, quadrants as `atan2` | the same |
| `exp` | reduce by ln 2 in two parts, fdlibm's rational kernel, scale by an exact power of two | the same, relative, for `x` in [-30, 30]; clamped to [-700, 700] |

Godot reads a float literal to within an ulp, not exactly: ten of the 37
constants came out one bit off, the same way on both platforms, but not
fdlibm's. So each constant is written as an integer over a power of two
(`1686629713 / float(1 << 30)`), which Godot folds exactly, with its
decimal beside it.

`angle`, `angle_to`, `turn` and `rotated` take their components as doubles
and do in double precision what Godot does in single, so their results move
in the last bits against the engine's; every golden was blessed again for
it. `RopeSim._turn` and the rope's coil now take one `turn` (an `atan2` of
the cross and dot products) where they took the difference of two angles.

## How it can fail

- A constant read differently: written as exact expressions, above. The
  unit test pins every function's output bits for a table of inputs, so a
  difference shows on CI's Linux run as a failed test, not as a drifting
  replay.
- A new call to the C library in `sim/`: the `determinism` check.
- A call hidden in an engine method not on the list above: the golden pins,
  now held on Linux as well, fail on CI.

## Tests

- `tests/unit/test_sim_math.gd`: each function against Godot's own to
  within its error above over a sweep of inputs, the special cases (zeros,
  the axes, the quadrants of `atan2`), and the output bits of a fixed table,
  the same on every platform.
- `tests/tools/test_check.py`: the `determinism` check catches a planted
  `sin(`, `.angle_to(` and `exp(` in `sim/` and passes `SimMath`.
- The goldens (`tests/goldens/`), blessed on Windows, hold their pins on
  CI's Linux on every pull request: the cross-platform check, every time.
  Measured before that: PR 15's five playtest replays and the four goldens
  play to the same hash at every checkpoint on both.

## Cost

A GDScript call instead of a C one: about 0.6 microseconds against 0.1. The
sim made over 300 a step in the rope budget test, nearly all of them the
cos and sin of a solid's yaw, which bodies recomputed on every test against
a box; `Solid` now works them out once. Two ropes cost 1.52 ms a step
against `main`'s 1.53 on the same machine, the world 1.96 ms against 2.0
(`tests/scenario/test_rope_pair.gd`).
