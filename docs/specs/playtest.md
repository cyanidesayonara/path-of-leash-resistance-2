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
   item. Enter or A starts it (not Space: it is also "plant"); Up and Down (or the pad) move the cursor; F
   starts free play; Q or the pad's Back finishes.
3. **An item.** A fresh session with the item's options, the item's text in
   the corner (the feel card panel, F1 hides it). Esc or the pad's Start ends
   the try: the session pauses and the verdict line opens over it.
   A `(no game)` item opens the verdict line straight from the hub.
4. **The verdict line.** One text line with the same grammar as `play.py`'s
   terminal walk (`answer` in both): Enter alone passes; `p`, `f`, `s` or
   `r` alone or before a note pass, fail, skip or retry. Any other text is a
   note alone, and it never passes by itself: the line asks for its result
   with no default. Only `p`, `f`, `s` or `r` (or the whole word), or the
   pad's A, X, Y or B, answers; Enter or a sentence asks again ("fine, it
   was the layout" is not a fail). Retry starts the item again and drops
   the note. A note may say what went wrong, and a playtest once recorded
   three of those as passes. A fail with no note asks once for what felt
   wrong (Enter again leaves it empty). A pad answers with A pass, X fail,
   Y skip, B retry, no note; at the note question any button keeps the
   fail. Retry starts the
   item again from scratch. The line keeps the keyboard however it is left
   (Esc, a click elsewhere): typed text never goes nowhere.
5. An item whose session cannot start (a bad layout or replay) is skipped
   with the reason as its note, and the playtest goes on.
6. After a verdict the session ends (its replay goes to
   `<dir>/item-<n>.plr2`), the results are written, and the hub comes back
   with the cursor on the next unplayed item. When every item has a result,
   Enter on the hub finishes.
7. The game quits; `play.py` reads `verdicts.json`. Items left unplayed (the
   window closed, a crash) are offered in the terminal walk, and only on a
   yes (Enter is no): an item may ask for what the terminal walk cannot do,
   such as Esc or the verdict line, so it is never a silent fallback. A
   game that closes without a verdict says how the game is played. Then the
   summary, `results.json` and the post (Enter posts).

Free play has no verdict: Esc returns to the hub.

## Files

`card.json`, written by `play.py`:

    {"title": "PR 7: ...", "build": "CI build of c1040a1",
     "items": [{"do": "...", "expect": "...", "no_game": false,
                "options": ["--players=2", "--overlay=1"]}]}

`verdicts.json`, written by the game after every verdict, so a crash keeps
what was played (`play.py`'s own `results.json` goes beside it):

    {"items": [{"result": "pass", "note": "", "replay": "item-1.plr2"}, ...]}

`result` is `pass`, `fail`, `skip` or `""` (not played), one entry per card
item, in order.

## Rules

- **Options are allow-listed in the game too:** `layout`, `players`, `seed`,
  `overlay`, `camera`, `replay`. A card never sets an output path or a drive,
  and `layout` and `replay` must be `res://` or `user://` paths, never a disk
  or network path (in `play.py` as well).
- **One window for the whole card.** A new session per try; the hub and the
  verdict line are a `CanvasLayer` above it.
- **Old builds still play.** `play.py` asks a build whether it knows
  `--playtest` (`--capabilities=<file>`, headless, quits at once); a build
  that does not gets the terminal walk. `play.py --console` forces it. The
  probe also passes a missing `--replay`, so an old build quits before it
  records over `user://replays/last.plr2`.
- Tuning: font 18 px, panel width 640 px, selection in saffron.

## Tests

- `tests/unit/test_playtest_card.gd`: reading a card and refusing a bad one;
  the option allow-list; the answer grammar (the same cases as
  `tests/tools/test_play.py`); paths kept to the game's folders; the cursor moving to the next unplayed item;
  results written after each verdict and read back.
- `tests/scenario/test_playtest_runner.gd`: a whole card played on Enter
  alone with stand-in sessions; retry starts a new session; a `(no game)`
  item starts none; a fail asks for a note once; the pad keeps a typed
  fail; a note alone waits for pass or fail; a session that cannot start
  skips its item.
- `tools/playtest_keys.gd` (in `run_tests.sh`): a card played by real key
  events, headless, including a second Esc on the verdict line and an item
  whose layout is missing.
- `tests/tools/test_play_in_game.py`: `play.py` writes the card and folds
  the verdicts back into its items; unplayed items go to the terminal only
  on a yes, and a game with no verdicts never falls back by itself; an old
  build falls back to the terminal; the probe cannot overwrite the last
  replay. `tests/tools/test_play.py`: a note alone asks pass or fail, and
  Enter is not an answer.

## Cost

Nothing while not in a playtest: the runner exists only with
`--playtest`. One session at a time.
