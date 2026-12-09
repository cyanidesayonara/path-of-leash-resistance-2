# sim/: the rules

Pure, deterministic game rules on a fixed 120 Hz step. Read `docs/MAP.md`
for what each file owns.

- `RefCounted` classes over plain data only. No `Node`, `Input`, engine
  physics, rendering or `Time` (tools/check.py `layers` fails the build).
- Randomness only from a `SimRng` stream owned by the system that draws
  (`SimRng.for_system(seed, "name")`). Never `randf()` or `randi()`.
- Trigonometry, exp and angles through `SimMath` (`sin`, `cos`, `atan2`,
  `exp`, `angle`, `angle_to`, `turn`, `rotated`), never the built-ins or
  `Vector2.angle_to`/`rotated`: the C library rounds differently on Windows
  and Linux (`docs/specs/determinism.md`; tools/check.py `determinism`).
- Every piece of state goes into `write_state` / `SimWorld.state_hash()` in a
  fixed order, or replays and determinism tests silently stop covering it.
- Positions come from data (layout anchors, registry records). A coordinate
  literal outside a `const` fails `coords`; mark a deliberate one `# coord-ok`.
- N pairs: dogs, humans and ropes are arrays, never "the player".
- A new mechanic starts with a test in `tests/unit/` or `tests/scenario/`
  driven by `InputFrame`s (see `tests/scenario/test_capsule_pair.gd`).
- Units are meters and seconds. PoLR 1 constants convert at 68 px = 1 m.
