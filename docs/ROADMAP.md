# Roadmap

Draft, 2026-12-06. Each milestone ends in a decision, not a date.

## M0. Plan (now, while PoLR 1 finishes)

- Vision, lessons, research, architecture and decisions written (this folder).
- Santtu answers the questions in `VISION.md`.
- In PoLR 1, when quiet: keep separating simulation from drawing, proven by
  the behaviour snapshot. That is the code PoLR 2 ports first.

Done when: `DECISIONS.md` records world structure, first barri, tone, look.

## M1. Foundations (about 1-2 weeks)

No art, no content. The skeleton every later session works inside.

- Godot 4.7 project, typed GDScript, warnings as errors, lint and format.
- `sim/` with a fixed step, seeded RNG, input as named actions, and a
  headless runner; `view/` reads it.
- Input recording and exact replay; a replay is a test.
- World registry schema and a loader for layout data (TownMapV2-compatible).
- Test runner, the scenario test format, file-size and boundary checks,
  the generated `docs/MAP.md`, the small CI.
- Agent kit: `AGENTS.md`, skills, hooks, the Godot MCP or equivalent.

Done when: an empty street loads from data, a capsule dog and capsule human
walk it, a recorded input replays byte-identical in CI.

## M2. The toy (about 2-4 weeks)

Answer "is the rope fun in 3D?" with grey boxes.

- 3D rope with height, wraps, snags, stick-slip; port PoLR 1's rope tests.
- Tug of war, the leash conversation, the whirl and fling.
- The follow camera and street camera from the walk's rules.
- A grey-box plaza with poles, benches, a terrace, a kerb, a few rigid props.
- The look test: the same plaza lit as a diorama. The tilt-shift lens is
  for the zoomed-out view; play stays sharp (DECISIONS.md 23), with a
  frame-time check on low-end hardware. Santtu picks the light by playing
  it (`docs/specs/tilt-shift.md`).

Done when: Santtu plays it and the rope is fun to fool around with for ten
minutes with no goals. If not, fix this before anything else. Passed
2026-12-12 (backlog 20c, `docs/play/m2-toy.md`).

## M3. Vertical slice (about 4-8 weeks)

Gràcia at full quality: art, animation, people, sound, two or three
missions, one set piece, a free walk, co-op for two pairs.

Done when: it is something Santtu would show strangers, budgets hold on the
target hardware, and every mechanic has spec, scenario tests and feel card.

## M4. Decide

Go, rescope, or stop, with the slice in hand. Also: Steam page, a playtest.

## M5. Production in seasons

One barri per season, each shipped like a PoLR 1 release.
