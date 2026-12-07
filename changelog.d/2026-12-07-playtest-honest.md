## 2026-12-07 - Playtest notes ask pass or fail

- A note typed on its own no longer passes an item: the game's verdict line and the terminal walk
  ask pass or fail, and Enter is not an answer (a playtest recorded three failure notes as
  passes). When the game closes before every item is played, `play.py` asks before playing the
  rest in the terminal instead of falling back by itself.
- `play.py` run from a git worktree finds Godot in the main checkout (or `GODOT`), and says what
  to do when there is none, instead of crashing.
