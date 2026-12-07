# The playtest inside the game (backlog T2)

Santtu plays a pull request's feel card in one game window, mostly on Enter
or a pad's A button. `tools/play.py` fetches the build, writes the card,
starts the game once and posts what comes back. A developer tool: never in a
release, not translated.

## Flow

1. `play.py` writes `card.json` and starts the game with
   `--playtest=<card.json> --playtest-out=<dir>`.
2. **The hub.** A list of the card's items with their results so far, the
   build's label and the controls. The cursor sits on the first unplayed
   item. Enter or A starts it; Up and Down (or the pad) move the cursor; F
   starts free play; Q or the pad's Back finishes.
3. **An item.** A fresh session with the item's options, the item's text in
   the corner (the feel card panel, F1 hides it). Esc or the pad's Start ends
   the try: the session pauses and the verdict line opens over it.
   A `(no game)` item opens the verdict line straight from the hub.
4. **The verdict line.** One text line with the same grammar as `play.py`'s
   terminal walk (`answer` in both): Enter alone passes; `f`, `s` or `r`
   alone or before a note fail, skip or retry; any other text is a note on a
   pass. A fail with no note asks once for what felt wrong (Enter again
   leaves it empty). A pad answers with A pass, X fail, Y skip, B retry, no
   note. Retry starts the item again from scratch.
5. After a verdict the session ends (its replay goes to
   `<dir>/item-<n>.plr2`), the results are written, and the hub comes back
   with the cursor on the next unplayed item. When every item has a result,
   Enter on the hub finishes.
6. The game quits; `play.py` reads `results.json`, shows the summary and
   asks to post it (Enter posts).

Free play has no verdict: Esc returns to the hub.

## Files

`card.json`, written by `play.py`:

    {"title": "PR 7: ...", "build": "CI build of c1040a1",
     "items": [{"do": "...", "expect": "...", "no_game": false,
                "options": ["--players=2", "--overlay=1"]}]}

`results.json`, written by the game after every verdict, so a crash keeps
what was played:

    {"items": [{"result": "pass", "note": "", "replay": "item-1.plr2"}, ...]}

`result` is `pass`, `fail`, `skip` or `""` (not played), one entry per card
item, in order.

## Rules

- **Options are allow-listed in the game too:** `layout`, `players`, `seed`,
  `overlay`, `camera`, `replay`. A card never sets an output path or a drive.
- **One window for the whole card.** A new session per try; the hub and the
  verdict line are a `CanvasLayer` above it.
- **Old builds still play.** `play.py` asks a build whether it knows
  `--playtest` (`--capabilities=<file>`, headless, quits at once); a build
  that does not gets the terminal walk. `play.py --console` forces it.
- Tuning: font 18 px, panel width 640 px, selection in saffron.

## Tests

- `tests/unit/test_playtest_card.gd`: reading a card and refusing a bad one;
  the option allow-list; the answer grammar (the same cases as
  `tests/tools/test_play.py`); the cursor moving to the next unplayed item;
  results written after each verdict and read back.
- `tests/scenario/test_playtest_runner.gd`: a whole card played on Enter
  alone with stand-in sessions; retry starts a new session; a `(no game)`
  item starts none; a fail asks for a note once.
- `tests/tools/test_play.py`: `play.py` writes the card and folds the
  results back into its items; an old build falls back to the terminal.

## Cost

Nothing while not in a playtest: the runner exists only with
`--playtest`. One session at a time.
