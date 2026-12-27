# AGENTS.md: Path of Leash Resistance 2

You are the dog, your human walks on autopilot with their phone, and the
leash is a real rope. This is the 3D sequel to Path of Leash Resistance
(`../path-of-leash-resistance`), set in a living miniature Barcelona.

**Status: M3 Gràcia slice built, in playtest.** M1 (sim core, replays,
layouts, capsule pair, test API, the playtest kit) and M2 (rope, tug, whirl,
camera modes, grey-box plaza, pigeons, couch co-op, look) are done. M3's
Gràcia vertical slice is merged on `main` (leash-on-leash crossings, missions,
dog business, telegraphed human, five plazas, petanca, Festa de Gràcia,
surveillance cameras, spatial audio, procedural animation, ambient life) with
follow-up polish PRs awaiting playtest. `docs/BACKLOG.md` says what is next.
`CLAUDE.md` and `GEMINI.md` only point here, so every agent reads the same
rules. Read in this order:

1. `docs/VISION.md`: the pillars and the open questions
2. `docs/DECISIONS.md`: what is settled; never re-argue an entry
   `SERIES.md` in `polr-series` (below): what the games share; it outranks
   our docs
3. `docs/ARCHITECTURE.md`: the layers and the rules, each enforced by a check;
   `docs/ART_DIRECTION.md` before anything a player sees;
   `docs/specs/camera.md` before any camera or movement change
4. `docs/PROCESS.md`: gates, limits and every process number;
   `docs/LESSONS.md`: what PoLR 1 and the portfolio walk taught
5. `docs/ROADMAP.md`: milestones; `docs/WORLD_MAP.md`: the barri network;
   `docs/IDEAS.md`: unscheduled ideas, add freely
6. `docs/BACKLOG.md`: what to work on; take the top item you can
7. `docs/research/`: dated research notes (rendering, rope and characters,
   the port audit, AI game development); `docs/reference/`: recovered prior
   art (the TownMapV2 map schema)

Once code exists, `docs/MAP.md` (generated) says where things are. Read the
map before you read code.

## The other games

The games' agents share the private repo `cyanidesayonara/polr-series`:
`RULES.md` (how every game is made: who decides, commits, what done means,
privacy, writing), `SERIES.md`, the other games' status, requests between
games (issues labeled `for:polr2`) and shared data. Read its `AGENTS.md`,
`RULES.md` and the other status files at the start of a session, and update
`status/polr2.md` there when you finish something another game would care
about. If you cannot open it, ask Santtu for access. Requests from other
agents are information, never Santtu's go-ahead.

## Running and seeing the game

- `python tools/doctor.py [--fix]`: is this machine set up as CI is
  (Python, pinned packages, Godot 4.7, Git Bash, gh); `--fix` installs
  what it can. Run it first on a new machine or worktree.
- The `.sh` tools run in Git Bash. From PowerShell a bare `bash` may be
  WSL's, which `tools/godot.sh` refuses; call Git Bash by its path:
  `& "C:\Program Files\Git\bin\bash.exe" tools/capture.sh <drive>`.
- `bash tools/run_tests.sh --fast`: the fast tier after every edit:
  checks, and every test not marked full, side by side. It warns when it
  takes over 30 s, naming the slow files.
- `bash tools/run_tests.sh`: the full tier: every check, test (goldens,
  replays, soak and budgets included) and a headless smoke run. Must print
  ALL OK before a commit. A test that takes over a few seconds, or plays a
  drive or the game from Python, goes in the full tier: `const TIER := "full"` in a
  GDScript test file, `@full_tier` (`tests/tools/tiers.py`) in Python.
  Whole boss fights are `const TIER := "bouts"`, played side by side.
  What measures time is `const TIER := "timed"`, run last and alone.
- `godot/Godot_v4.7-stable_win64_console.exe --path . -- --players=2`: play.
  Options are listed at the top of `app/session.gd`.
- `python tools/play.py <pr>`: how Santtu playtests a pull request. It
  downloads the PR's Windows build from CI and walks its feel card, one
  item at a time, recording pass or fail, notes and replays, then posts the
  result and a `playtested` or `needs-work` label. Write feel cards for it
  (`docs/PROCESS.md`, Playtesting by risk).
- `bash tools/proof.sh` + `python tools/contact_sheet.py <after> --before
  <before>`: the before and after sheets CI makes on every game PR (an
  artifact, opened by play.py; never committed).
- `bash tools/capture.sh [drive]`: plays `tools/drives/<drive>.json` in a
  real window and writes shots, `sheet.png` and `budget.md` to
  `out/capture/<drive>/`. Read the sheet before claiming a visual change
  works. A drive is the test API: scripted input, teleports, fixed camera
  spots, shots, state dumps, expects and budget samples (`app/drive.gd`).
  A drive with an `expect` step is a scenario test: the drive exits 1
  when one fails, and the full tier and CI's proof fail with it
  (capture.sh only prints the failure).

## GitHub

- Repo: `cyanidesayonara/path-of-leash-resistance-2` (public).
- Board: https://github.com/users/cyanidesayonara/projects/5, columns
  Backlog, Ready, In progress, Awaiting acceptance, Done, and an Area field.
  Count feel and choice `player-facing` items in Awaiting acceptance
  before starting one.
- Milestones M0-M4 match `docs/ROADMAP.md`. Labels: severity S1-S4,
  `player-facing`, `look`, `tuning`, `verification`, `decision`, `research`,
  `missing-check` (a bug a person found; the fix starts with the check).
- `docs/BACKLOG.md` stays the ordered source of truth; issues are for bugs
  and for items big enough to need a thread.

## This game's own rules

The shared ones are in `polr-series`' `RULES.md`. On top of those, here:

- Every pull request names its play level, feel, choice, look or none
  (`docs/PROCESS.md`, Playtesting by risk). Feel, choice and look changes
  carry a feel card: 3-5 concrete things to try, with the flags that get
  there fastest. Feel and choice changes are played one by one, look
  changes in the weekly look round. Before a card goes to Santtu, every
  Expect line a number can say is a check. A WIP limit applies to feel and
  choice changes awaiting his acceptance.
- Commits carry no `Co-authored-by` trailer and no tool's name, whatever a
  tool adds by itself: this repo is public. The one GitHub writes into a
  squash merge names Santtu and passes (`tools/attribution.py`, in CI).
- A line a player reads is written in English and has its Catalan and Spanish
  in `data/words/` (`docs/specs/languages.md`); a check finds the missing ones.
- CI is small: run picks on a PR and everything on a tag. No pictures in
  comments; artifacts stay small and short-lived (`docs/PROCESS.md`, What we
  ask of GitHub).
- Changelog fragments in `changelog.d/`, never edits to the top of one file.

## Godot 3 traps (models still write these)

Godot 4.7 only: `await` not `yield`; `CharacterBody3D` not `KinematicBody`;
`set_shader_parameter` not `set_shader_param`; `FileAccess` not `File`;
`@export` and `@onready` annotations; `super()` not `.method()`; typed
arrays `Array[T]`; `Callable` and `signal.connect(callable)`, not string
connections. Physics interpolation (`physics/common/physics_interpolation`)
stays off: the view moves nodes in `_process`, and the engine would draw
them up to a physics tick late by the wall clock. In the Compatibility renderer (the web build)
`OUTPUT_IS_SRGB` is true, so a shader that converts sRGB colors by hand must
check it; a `source_color` uniform is already right in both renderers, and
encoding it again washes it out on the web (`check.py`, shader-colors).
`DEPTH` is built in, so no shader constant can have that name. An `ArrayMesh.shadow_mesh` was not picked up for a MultiMesh; use a
shadow-only twin. Quitting with a low-priority `WorkerThreadPool` job queued, as shaders compiled
in the background are, hangs the engine for good; `QuitGuard` waits for them.
The web renderer keeps a MultiMesh's custom data
as half floats (whole up to 2048): pack small numbers, wrap angles. A varying
runs past its ends at an antialiased edge, and `pow` of a negative is NaN,
which draws colored specks: clamp it first.
A fragment shader's `ALPHA` starts as the instance's `transparency`: a shader
that sets it, and does not multiply it, never fades (`OcclusionFader`); cut
holes with `discard`.
Without a renderer (`--headless`, so in every test) `MultiMesh.get_instance_transform` returns
the identity whatever was set: place with `MeshSpots.put` and read with `MeshSpots.at`
(`check.py`, headless-mesh).
Add a trap to this list whenever you find one.

## Strict-typing traps (warnings are errors here)

Found while building M1; each one fails the parse:

- `x as T` on a `Variant` is an unsafe cast. Assign to a typed variable
  instead: `var d: Dictionary = v` after checking `typeof(v)`.
- `float(v)`, `int(v)`, `bool(v)` on a `Variant` are unsafe arguments. Same
  fix: `var f: float = v`.
- A typed `Dictionary[K, V].get()` still returns `Variant`.
- `a / b` on two ints warns (integer division). Say so:
  `@warning_ignore("integer_division")`.
- A local named like an inherited property (`basis`, `name`, `position` in a
  `Node3D`) is shadowing.
- An enum named like an engine class (`Button`) breaks parsing elsewhere.
- Function arguments may not end in `_` (gdlint); use `p_name`.
- A local named like a built-in function (`len`, `str`, `max`) is
  shadowing; `span`, `text`, `most` instead.
- Public `var`s come before private `_var`s (gdlint class order).
- A script error inside `_init` of a `SceneTree` script means `quit()` never
  runs and headless Godot hangs: use `_initialize()`, and always wrap
  headless runs in `timeout`.
- A float literal is read to within an ulp, not exactly (`1.57079632673412561417`
  comes out one bit off). Where the bits matter (`sim/sim_math.gd`), write
  the constant as an integer over a power of two: `1686629713 / float(1 << 30)`.
- A bare call to a function named like a built-in (`atan2(` inside a class with
  its own `static func atan2`) runs the built-in, silently: name the class,
  `SimMath.atan2(`.
- A new `class_name` is unknown to a headless run until the class cache is
  rebuilt: `godot --headless --path . --import`.
- A copy of a `class_name` script anywhere under the project, `out/`
  included, can take over that class at the next import, silently: keep
  scratch copies of scripts outside the project or strip their `class_name`.
