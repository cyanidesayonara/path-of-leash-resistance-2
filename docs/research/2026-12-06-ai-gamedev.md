# How others build 3D Godot games with AI agents (research, 2026-12-06)

A web survey of 2025-2026 practitioner writeups. Almost all of it is blogs,
READMEs and vendor posts; there are no rigorous studies. Vendor claims are
marked.

## What the evidence agrees on

1. **Automated feedback loops matter most.** Caleb Leak's dog game (Godot
   4.6, C#, Feb 2026) named them the biggest factor in cutting bad output:
   a screenshot script, timed input-sequence playtests, a `.tscn` linter
   (reused node ids, broken resource refs), a shader linter and an input-map
   helper. https://calebleak.com/posts/dog-game
2. **Tools and traps, not orchestration.** Godogen (htdt/godogen, a Claude
   Code skill set for Godot) started with scripted plan, architecture and
   subagent steps and dropped them as models improved. What it kept: notes on
   engine traps that fail silently, and headless capture and asset tools.
   https://github.com/htdt/godogen
3. **The CLI comes first, MCP is optional.** Godot's text scenes plus
   `godot --headless` were enough for several authors, and agents broke fewer
   references than in Unity. Use an MCP only for live scene-tree inspection or
   screenshots of a running game.
   https://dev.to/abagames/godot-is-well-suited-for-game-development-with-ai-coding-agents-2lcm
   https://vivecuervo7.github.io/dev-blog/p/claude-code-godot
4. **The docs are the ground truth and must be precise.** In one RTS
   project the design docs and the code disagreed, the character controller
   broke, and the developer lost track of the code and abandoned the project.
   https://dev.to/datadeer/part-1-building-an-rts-in-godot-what-if-claude-writes-all-code-49f9
5. **Keep CLAUDE.md short and layered.** A short root file, per-folder
   CLAUDE.md files, a code map, skills for workflows, and hooks for anything
   that must always happen. Anthropic, May 2026:
   https://claude.com/blog/how-claude-code-works-in-large-codebases-best-practices-and-where-to-start
6. **Models still write Godot 3.** `yield`, `KinematicBody`,
   `set_shader_param`, `File`: keep a Godot 3 to 4 trap list. Don't mix
   GDScript and C#, or the names bleed across.
   https://dev.to/ziva/7-godot-4-api-calls-your-ai-assistant-still-gets-wrong-3ep6
   (that post is from a vendor)
7. **Show the agent a picture.** Debug-draw the collision shapes and rope
   before taking a screenshot. A described offset failed to get fixed; an
   annotated screenshot fixed it.

## Godot specifics

- `--headless` uses the dummy renderer, so it produces no images. Screenshots
  and GPU numbers need a real window (Santtu's PC) or Xvfb.
- Movie Maker mode (`--write-movie out.png --fixed-fps 30 --quit-after N`)
  gives a fixed delta and reproducible frames, usable for contact sheets and
  visual diffs.
  https://docs.godotengine.org/en/stable/tutorials/animation/creating_movies.html
- Physics engine determinism is not guaranteed (the Jolt README says so).
  Our rope is our own code, so we make it deterministic ourselves. Replays
  must not depend on the engine's rigid bodies, or must tolerate drift there.
- Tests: GUT 9.x or gdUnit4 5.x, both with a CLI. PoLR 1 uses its own
  runner (`tools/run_tests.sh`). Pin the exact Godot version in CI.
- Every GDScript warning can be made an error. Use gdtoolkit (gdlint,
  gdformat) with a `max-file-lines` cap.
- Building scenes in code avoids `.tscn` mangling. Where `.tscn` files are
  used, lint them.

## Assets

- CC0 kits: Quaternius Downtown City MegaKit (300+ modular glTF pieces, May
  2026), Kenney modular buildings and city kits, Quaternius animals.
- Mixamo is fine inside a commercial game, as long as the raw files are not
  redistributed (check the current terms). It is humanoid only, so the dog
  needs its own rig.
- AI 3D generation licences: Meshy's free tier is CC BY and a paid plan gives
  ownership. Tripo's free tier is non-commercial. Hunyuan3D's licence
  excludes the EU: do not use it. Quality claims mostly come from vendors.
  Plan on retopology, LODs and collision work either way.
- Blender MCP is good for blockouts and weak for characters, and it runs
  arbitrary Python. Plain `blender -b -P script.py` is more reproducible.
- No maintained OSM-to-Godot 4 importer was found. The walk's own pipeline
  (OSM projected to layout JSON) is the better path.
- Steam (Jan 2026): disclose AI-generated content that players see or hear.
  Code written with AI tools is exempt.

## Failure patterns reported

Unwinnable levels; style lock-in from memory files; reversed controls and
broken UI in a 3D rebuild; bugs piling up as features were added; developers
losing their understanding of their own code.

## What this means for PoLR 2

- Spend on tools: scenario bots, replays, Movie Maker contact sheets, scene
  and file-size linters, a windowed perf benchmark. Keep orchestration light.
- Typed GDScript only, warnings as errors, lint in a hook and in CI.
- A short root `AGENTS.md`, a `CLAUDE.md` per folder, a generated
  `docs/MAP.md`, a Godot 3 trap list.
- Prefer scenes built in code from data. Lint any `.tscn` an agent touches.
- Santtu stays the judge of feel, and understands the core systems himself.
  Specs are written so he can read them in five minutes.
