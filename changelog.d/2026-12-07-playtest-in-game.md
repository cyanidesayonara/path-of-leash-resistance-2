## 2026-12-07 - The playtest inside the game

- `play.py` starts the game once and the game walks the feel card: a list of items, a fresh session
  per item with its options, Esc to finish a try, then Enter to pass, `f`, `s` or `r` with an
  optional note, or a pad's A, X, Y, B. Builds from before this get the terminal walk;
  `--console` asks for it.
- `tools/playtest_keys.gd` plays a card with real key events in every test run.
