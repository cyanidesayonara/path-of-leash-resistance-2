# The playtest inside the game (backlog T2)

Santtu plays a pull request's feel card in one game window, mostly on Enter
or a pad's A button. `tools/play.py` fetches the build, writes the card,
starts the game once and posts what comes back. A developer tool, not
translated. In the web build it opens only from an address
(`docs/specs/web-release.md`).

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
   M or the pad's Back flags a moment (below) and play goes on.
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

Every try is timed (`app/frame_meter.gd`): `verdicts.json` keeps, per item,
`frames`: the frames a second on average, the time 95 of 100 frames stay
under, and the percent slower than 30 a second, from two seconds in.

## Flagging a moment (backlog T2b)

Something worth keeping happens, good or bad, in the middle of a try:
press M. The game pauses and one line asks what happened; Enter keeps the
flag with whatever was typed (empty is fine) and play goes on. Esc keeps
it too, and so does a pad button on its release, so the press never
reaches play as a plant: typed text never goes nowhere. M held long
enough to repeat types nothing into the line. The pad's Back flags
without the line and without a pause, showing "Flagged at 0:42." at the
top for two seconds. Flags are kept across retries; a session that has
not ticked yet has nothing to flag.

A flag saves the session so far as a replay beside the item's own:
`item-<n>-flag-<k>.plr2`, or `free-flag-<k>.plr2` in free play. A replay
always starts at tick 0, because the world it starts from is made from
the seed and layout alone and nothing else can be saved, so the moment is
the last 20 s of the replay (`from` in the flag) rather than a replay of
20 s. Three bytes a player a tick: a ten-minute try is 216 KB a player.

The flag and its replay are written the moment M is pressed, before the
note, so a crash with the line open keeps them; the note is filled in
when the line closes. In `verdicts.json` it is with its item
(`free_flags` for free play):

    {"replay": "item-2-flag-1.plr2", "tick": 5040, "seconds": 42.0,
     "from": 22.0, "note": "the human spun twice"}

`play.py` lists every flag under the results ("Flagged moments", with the
item, the time, the note and the file) in `results.md`, `results.json` and
the post, and saves a run with only flags (free play with `--here`).
Flags alone are no verdict: their post leaves the pull request's labels
as they are.
`python tools/golden.py add <run> <item> --flag <k>` keeps one as a golden
(`tests/goldens/README.md`). Outside a playtest there is no flag: plain
play has no results folder to put one in.

## Files

`card.json`, written by `play.py`:

    {"title": "PR 7: ...", "build": "CI build of c1040a1",
     "items": [{"do": "...", "expect": "...", "no_game": false,
                "options": ["--players=2", "--overlay=1"]}]}

`verdicts.json`, written by the game after every verdict and every flag,
so a crash keeps what was played (`play.py`'s own `results.json` goes
beside it):

    {"items": [{"result": "pass", "note": "", "replay": "item-1.plr2",
                "flags": [...]}, ...],
     "free_flags": [...]}

`result` is `pass`, `fail`, `skip` or `""` (not played), one entry per card
item, in order.

## Rules

- **Options are allow-listed in the game too:** `layout`, `players`, `seed`,
  `overlay`, `camera`, `replay`, `mission`, `unlock`, `light`, `lang`, `save`
  and the look's. A card never sets an output path or a drive, and `layout`,
  `replay`, `mission` and `save` must be `res://` or `user://` paths, never a disk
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
  skips its item. A flag pauses, asks, saves the session so far and lists
  it at once; the pad flags without a note; flags outlast a retry; free
  play flags apart from the items; nothing to flag before the first tick;
  the flag is in verdicts.json before its note; the "Flagged at" line is
  gone once the hub is back.
- `tests/unit/test_replay.gd`: a replay cut at a tick plays to the same
  state as the whole one at that tick.
- `tools/playtest_keys.gd` (in `run_tests.sh`): a card played by real key
  events, headless, including a second Esc on the verdict line, an item
  whose layout is missing, a flag with a typed note and one left with Esc,
  M held long enough to repeat (no m typed), and a pad A on the flag line
  that keeps the flag on release and never reaches play as a plant.
- `tests/tools/test_play_in_game.py`: `play.py` writes the card and folds
  the verdicts back into its items; unplayed items go to the terminal only
  on a yes, and a game with no verdicts never falls back by itself; an old
  build falls back to the terminal; the probe cannot overwrite the last
  replay; flags fold into their items and free play, flags with a missing
  or mistyped field are dropped, an old build's verdicts still read, a
  run with only flags is saved and its post leaves the labels alone, and
  a `|` in a name cannot break the table. `tests/tools/test_golden.py`: a flagged moment becomes a
  golden. `tests/tools/test_play.py`: a note alone asks pass or fail, and
  Enter is not an answer.

## Cost

Nothing while not in a playtest: the runner exists only with
`--playtest`. One session at a time.
