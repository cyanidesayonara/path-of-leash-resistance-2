## 2026-12-09 - A cheaper rope

- Changed: two ropes cost about 0.53 ms a step, from about 1.0 ms, with
  every replay unchanged. Bodies collide only with the solids near them,
  and the rope skips the obstacles it cannot reach (backlog T8b).
- Changed: the rope's budget test asserts 0.55 ms on the high target,
  takes the fastest of four identical runs, and allows a slower machine
  proportionally more.
