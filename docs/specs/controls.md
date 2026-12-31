# Spec: keys and buttons

What steers the dog, how a player changes it, and how the screens name it.
Code: `app/input_setup.gd` (the action map), `app/key_binds.gd` (the player's
own), `app/session_menus.gd` (the wiring), `app/session_keys.gd` (a pad on the
screens), `ui/controls_menu.gd`, `ui/key_names.gd`.

## The defaults

| What | Keyboard | Pad |
|---|---|---|
| walk | WASD, and the arrows when alone | left stick |
| run | Shift | RB |
| plant | Space | A |
| sniff, mark, dig | E, Q, F | X, Y, B |
| look at something (`look-at.md`) | Y | LB |

The second player at a shared keyboard has the arrows and the keys by them.

## A pad off the leash

| Button | In play | On a screen |
|---|---|---|
| Start | pause | go back |
| Back | the metro map | |
| A | plants | press |
| B | digs | go back |
| D-pad | up overview, right camera, down the list, left the legend | move |

With one dog walking, Start on a pad that is not the first one connected opens
the pause menu on "Two dogs (couch co-op)", and A there joins (`coop.md`).

The engine's own "accept" action has no pad button, so `InputSetup` gives it
A. In a playtest's try Start and Back are the hub's.

## Choosing your own

Settings, then Keys and buttons: pick a cell, press the new one. Esc or Start
leaves it as it was.

- A key another action has swaps with it, so no action is ever without one
  and no key does two things.
- A key with a job already is refused (`KeyBinds.TAKEN`): what opens a screen
  or toggles something, the arrows and the second player's. A test reads the
  code for keys and fails when a new one is not on the list.
- Keys are kept by where they are on the keyboard, as the defaults are.
- They are the first player's keys, and the buttons of every pad.
- They live in `settings.cfg`, only what differs from the defaults. A file
  edited by hand into two actions on one key gives the defaults.

## Naming them

A line that names a control says `{sprint}`, and `KeyNames.fill` puts in what
the player has there: a key, or a pad's button once a pad is what they last
touched, by its maker's name for it (Cross, not A). With two players it is the
pad's only when both hold one; the business prompt follows each player's own.

## Checks

`tests/unit/test_controls.gd`, `tests/unit/test_input_setup.gd` and
`tests/tools/test_pad_walk.py`, which plays `tools/pad_walk.gd`: every screen
opened, walked and left with a pad alone.
