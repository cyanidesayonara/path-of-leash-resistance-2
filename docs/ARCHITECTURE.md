# Architecture (draft, 2026-12-06)

The rules that keep PoLR 2 from growing a 13,700-line `main.gd`. Each one has
a check that fails, so it does not depend on anyone remembering it.

## Layers

```
data/      layout JSON (TownMapV2-compatible), level resources, tuning tables
sim/       pure rules on a fixed step: rope, pairs, moods, goals, threats,
           traffic, missions. No Node3D, no rendering, no engine physics.
           RefCounted classes over plain data. Deterministic.
world/     builds the 3D scene from data/ and the registry: merged chunks,
           colliders, streaming, stand-ins
view/      reads sim state and draws it: characters, rope tube, effects,
           camera, audio. Never writes to sim (tools/check.py writes).
ui/        menus, HUD, text (i18n from day one)
app/       boot, the frame loop, input mapping to named actions, saves
tools/     audits, bots, capture, perf, lint, map generation
addons/    editor plugins: one, which packs the exported data tight
tests/     unit, scenario, replay, budget
```

Allowed imports point down: `app -> ui, view, world -> sim -> data`.
`tools/check_boundaries` fails the build on an import against the arrow
(for example `sim/` mentioning `Node3D`, `Input` or `view/`).

## Rules

1. **One world registry.** Every placed thing is one record: id, shape,
   material, and what it does to the rope (wrap, snag, slip, none), to bodies
   (solid, low, walk-through), to threats (plowable, breakable, stops), and to
   the camera (fade or not). Physics, rope, routing, audits and drawing all
   read the same record.
2. **Fixed step, seeded, replayable.** The sim ticks at 120 Hz on its own
   clock. Each system has its own seeded RNG. The only input is a stream of
   named actions per player per tick. Recording a stream and replaying it
   gives a byte-identical sim state hash, on Windows and Linux (x86-64;
   docs/specs/determinism.md says what is not measured): the sim's
   trigonometry is `SimMath`, never the C library's
   (`docs/specs/determinism.md`). Engine rigid bodies (falling props)
   are presentation, or are replaced by our own simple bodies wherever they
   affect gameplay.
3. **N pairs.** The dog, human and rope always come in as arguments. There
   are no singletons for "the player" (`tools/check.py autoloads` fails an
   `[autoload]` in `project.godot`).
4. **Levels and missions are data.** A mission is a resource: barri, start,
   the route your human wants, goals, events, time and weather. It may have
   one small script for its signature event. Shared code has no per-mission
   branches.
5. **Positions live in data.** Gameplay binds to named anchors. A coordinate
   literal in code is a lint warning.
6. **Small files.** A hard cap of 600 lines (gdlint `max-file-lines`, a hook
   and CI). `docs/MAP.md` is generated: one line per module saying what it
   owns, and its public functions.
7. **Typed GDScript only.** Every warning that matters is an error
   (untyped declarations, unsafe access, unused). No C#.
8. **Scenes from code and data** where we can. Any `.tscn` an agent writes
   goes through the scene linter.

## Verification, per mechanic

What "done" means:

1. a spec in `docs/specs/` that Santtu can read in five minutes: what it
   does, the numbers, how it fails,
2. headless scenario tests: scripted input in, assertions out,
3. an audit where one applies: nothing passes through solids, every goal is
   reachable, every hazard is telegraphed,
4. a budget where one applies: draw calls and frame time at fixed camera
   spots, measured windowed on the reference PC,
5. a feel card for what only a person can judge.

## Tools built in M1, before content

- `tools/run_tests.sh` and test picking (from PoLR 1)
- the replay recorder and player; a replay file is attached to every bug
- a scenario bot (step manifest: set-state steps and real-input steps;
  JSONL out for agents, Markdown and a screenshot per step for Santtu)
- capture: Movie Maker at a fixed fps into contact sheets (from PoLR 1's
  shot sweep), with debug overlays for rope, colliders and grid
- linters: file size, layer boundaries, scene, coordinate literals (text
  voice is a person's call, not a pattern)
- a windowed perf benchmark over fixed camera paths
- a stress soak: random input from many spots, checking for NaN and leaving
  bounds (the walk threw its version away)
- `tools/gen_map` writes `docs/MAP.md`

## Engine and platform

Godot 4.7 stable (decided 2026-12-01). Forward+ renderer, since a web build
is not a target. Windows first (Microsoft Store, Steam). Test hardware is
Santtu's laptop: the discrete GPU is the high target, its integrated Intel
GPU at 800p the low-end proxy, weaker than a Steam Deck (DECISIONS.md 14).
