## 2026-12-15 - The rope budget on a slow core

- Fixed: `test_two_ropes_stay_within_budget` failed every attempt on the
  i7-14700HX playtest laptop when Windows ran Godot on its E-cores. The rope
  had not slowed down (0.58-0.61 ms on a P-core): on an E-core the rope
  costs 22.1 times the reference loop against 20.0 on a P-core, so scaling
  the limit by the loop's slowdown alone left it 2% short.
- Changed: the limit grows with the loop's slowdown r as r ** 1.2. A P-core
  keeps 0.65 ms; an E-core gets 1.10 ms for 1.03 ms. A planted slowdown
  (17 relaxation iterations, +13% on a P-core, +19% on an E-core) fails on
  both.
- Found: the fast tier takes about 65 s on that laptop when it is cool, up
  from 16-19 s, because nine Gràcia-era test files take 3-9 s each, and
  about twice that on the E-cores (backlog T9b).
