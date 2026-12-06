# AGENTS.md: Path of Leash Resistance 2

You are the dog, your human walks on autopilot with their phone, and the
leash is a real rope. This is the 3D sequel to Path of Leash Resistance
(`../path-of-leash-resistance`), set in a living miniature Barcelona.

**Status: planning (M0).** There is no game code yet. Read in this order:

1. `docs/VISION.md`: the pillars and the open questions
2. `docs/DECISIONS.md`: what is settled; never re-argue an entry
3. `docs/ARCHITECTURE.md`: the layers and the rules, each enforced by a check
4. `docs/LESSONS.md`: what PoLR 1 and the portfolio walk taught
5. `docs/ROADMAP.md`: milestones
6. `docs/research/`: dated research notes

Once code exists: `docs/BACKLOG.md` says what to work on (take the top item
you can) and `docs/MAP.md` (generated) says where things are. Read the map
before you read code.

## Rules carried from PoLR 1

- Santtu plays for feel and fun, never to find bugs. When he finds one, the
  first fix is the missing check.
- Every player-facing change carries a feel card: 3-5 concrete things to try,
  with the flags that get there fastest. A WIP limit applies to changes
  awaiting his acceptance.
- Commits are authored by Santtu Nykänen only. No `Co-authored-by` trailers
  and no AI or tool acknowledgements anywhere.
- No emoji. Plain comments that state constraints, not narration. American
  English; the game's voice is dry, fond and from the dog's side of the leash.
- Real places, parody businesses. Nothing may identify Santtu's home.
- CI is small: test locally first, run picks on a PR and everything on a tag.
  Do not poll.
- Changelog fragments in `changelog.d/`, never edits to the top of one file.
- No handover files. The backlog and the docs carry state.

## Godot 3 traps (models still write these)

Godot 4.7 only: `await` not `yield`; `CharacterBody3D` not `KinematicBody`;
`set_shader_parameter` not `set_shader_param`; `FileAccess` not `File`;
`@export` and `@onready` annotations; `super()` not `.method()`; typed
arrays `Array[T]`; `Callable` and `signal.connect(callable)`, not string
connections. Add a trap to this list whenever you find one.
