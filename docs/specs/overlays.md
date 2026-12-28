# Spec: overlays and the keys

Status: draft 1, 2026-12-15 (backlog T12). What happens when screens open
over a walk, and the monkey that checks it. Code: `app/session_ui.gd`,
`ui/pause_menu.gd`; the check: `tools/monkey.gd`, run by `tools/monkey.sh`
and `tests/tools/test_monkey.py`.

## What it must do

1. **One menu at a time.** The walks menu (the pause menu's Switch Walk,
   the title), the transit map (T, and the results card's button) and
   photo mode (P) show one at a time: opening one closes the others, and
   its own key (T, P) or Esc closes it again. The results card, the controls legend and
   the place banner are not menus: they take no keys and stay as they are.
2. **The pause menu goes on top.** Tab (and Esc with nothing open, outside
   a playtest) opens the pause menu over whatever is open. While it shows
   it takes every key: Tab and Esc close it, an item's key picks that item
   as a click would (P closes it and opens or closes photo mode; K,
   J, N and H close it and do their toggle; B goes on to the dog picker), and any other key does nothing. The walk is frozen under it.
   The dog picker (B, the pause menu, the title) and the settings go on top
   the same way, and Esc or Done goes back to the menu that opened them.
3. **Esc closes the top one and nothing else.** The pause menu first, then
   the one menu open. With nothing open, Esc pauses in standalone play and
   ends the try in a playtest (the hub asks for a verdict). The metro ride
   a map pick starts is skipped by Esc, Space or Enter.
4. **A walk ends only from its own prompt:** Esc with nothing open in a
   playtest, R (restart), a pick in a menu (a click, its number key,
   Space or Enter on its focused button), the end of a metro ride, or the
   walk's own rules (the results card). Never a stray key under a menu.
5. **A switch of walk keeps the kind of play.** A walk switched to in
   standalone play is standalone play: Esc still pauses. A session is a
   playtest's try only if its options carry `in-playtest`
   (`PlaytestRunner.IN_PLAYTEST`), which R and a switch carry over.
6. **The camera does not jump when an overlay opens or closes.** Photo
   mode starts from the camera's exact view and hands the view back to
   play's camera where it took it: the play camera does not move meanwhile,
   so C (camera mode) and V (overview) do nothing in photo mode.
7. **M is the playtest's flag key and nothing else.** It once opened the
   walks menu as well, so in a playtest one press flagged the moment and
   opened a menu (PR 105's playtest). Walks are picked from the metro map
   (T, which the results card's button also opens), the pause menu's Switch
   Walk and the title.

8. **A pad does all of it.** Start is Tab, Back is T, B is Esc while a screen
   is open, and A presses (`controls.md`). `tools/pad_walk.gd` holds it: the
   D-pad reaches everything on every screen and nothing outside it.
9. **A walk nobody looks at pauses.** When the window loses focus or a pad
   comes loose, the pause menu opens over a walk with nothing else open: not
   over a film, a metro ride, the title, a results card or a playtest's try
   (`SessionMenus.nobody_looks`; a setting turns it off).

## The monkey

A seeded run, headless, in the real input path: `Input.parse_input_event`
key presses (held two frames, then released) and clicks on the visible
buttons of the top overlay, through the real `PlaytestRunner` and its hub
(`--monkey-mode=playtest`, the default) or a bare standalone `Session`
(`--monkey-mode=standalone`). A press every 8 frames at 60 fps. Keys are
drawn by weight from those that open, close or work under overlays (Esc
most often), plus a click and "the walk ends by its rules" (the mission's
state set to failed, so the results card shows). Space and Enter are not
pressed in photo mode, whose snapshot a headless run cannot render.

After every press it checks, in the frames the press took:

- **Esc:** the open menus are the ones before minus the top one, the top
  being the one opened last (and plus the pause menu, when it opened the
  dog picker that Esc just closed); with nothing open, the pause menu opened
  (standalone) or the hub asks for a verdict (playtest). In a playtest
  that also proves R and a switch of walk keep `in-playtest`; in
  standalone play, that they do not add it.
- **Walk ends:** a hub verdict or a new session is allowed only from the
  prompts in rule 4: a click on a walk (walks menu, map, results card) or
  on the pause menu's Restart, never its other items; Space or Enter only
  with the walks menu or the map open; any key while a metro ride runs
  (its clock may end it in the same frames).
- **Standalone** needs `--mission`: a bare launch would open the title
  screen, which the monkey does not play.
- **Camera:** over a change in what is open, a frame that moves the
  camera `JUMP_RATIO` (1.5) times as far as the frames beside it and
  `JUMP_METERS` (0.3 m) more, or turns it that ratio and `JUMP_DEGREES`
  (2 degrees) more, is a jump. An eased move a pause held and let go is
  motion. Closing photo mode: the first frame that moves must be within
  those margins of the view photo mode took over.

A failure prints the press number, the seed, why, and the last 10 presses;
`--keys=V,M,M,Escape` plays a trail back in order, `click` and `end` for
the two pseudo-keys. `tools/monkey.sh` points user:// at a throwaway folder
(APPDATA, XDG_DATA_HOME), so the run never touches the real save or last
replay; it saves to `user://monkey_save.json` there.

## How it fails, and what proves it

Planted back, each of these fails the monkey (`tests/tools/test_monkey.py`
plants them in a scratch copy of the files):

- PR 65: Esc on the transit map not consumed, so the playtest's try ends.
- PR 69: Esc in photo mode not consumed, likewise.
- PR 69: photo mode entered from the dog instead of the camera's view, so
  the view tips up as it opens.

Found by the monkey when it was written, and fixed with it: menus stacked
(walks, map, photo and pause open together) and Esc closed them in a fixed
order, not the top one; photo mode closed under the pause menu left the
camera at the photo view until the pause closed, then cut; a walk
switched to in standalone play behaved as a playtest, so Esc stopped
pausing; C and V in photo mode changed the play camera underneath, so
leaving photo mode cut to another view (36 m and 67 degrees on seed 1).

Not checked here: what the overlays look like, and whether one reads
well. Gamepad buttons (Start, Back) are not pressed yet.

## Cost

Nothing in a frame: the rules are a few comparisons per key press. The
monkey costs 20-80 s a run of 150 presses on the laptop; the full tier
runs six side by side (seeds 1 and 2 unplanted, the three plants on seed 2,
which reaches all three; seed 1 misses PR 65's in 150 presses: a monkey
is a net, not a proof), about 2.5 minutes in all.

A cutscene (`docs/specs/cutscenes.md`) is above every overlay while it
plays and takes every key, mouse button and pad button, the playtest
hub's included: the first press after 0.25 s skips it, and the overlays
are back once it ends.
