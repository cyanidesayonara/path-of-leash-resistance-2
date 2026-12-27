# Spec: the look button

Status: draft 1, 2026-12-27. Santtu: "similar to the GTA games, where it
prompts you to press a button to look at something, and that makes the camera
turn towards the thing", "so that the player can quickly focus on something
happening", and elsewhere in the game too where it works.

## What it must do

1. **Something is worth a look (`view/sights.gd`).** First what is happening
   and will be over: the drones and the burning Dimoni (`cremada.md`), the coast
   train going by, a castell going up. Otherwise the nearest landmark within
   `NEAR` of its wall, once a walk: `LANDMARKS` names them by their solid.
2. **A prompt says so (`ui/look_prompt.gd`).** The key and the thing, "Look at
   the drones", under the combo bar, for `SHOWN` seconds and then it lets be.
   The button works for as long as the thing is there.
3. **The button (`view/camera/sight_look.gd`).** Y, or LB on a pad; it can be
   changed like the others (`controls.md`). Held, the look lasts as long as it
   is held. A tap stays on till the next tap. It ends by itself when the thing
   is over or left behind, and when one thing leads to the next, as the drones
   do to the fire, the camera turns on to that.
4. **The camera** swings round behind the pair in `EASE_IN` seconds, low, till
   the thing is over them, and back in `EASE_OUT`. The dog and the human stay in
   the picture and the dog is steered as ever: a direction that is held stays
   what it was (`camera.md`, Input).
5. **The goals step aside** while it lasts.

It is off in menus, the overview, photo mode, the split screen and the side-on
and surveillance cameras. It is no act of the dog's: the sim, the replays and the
score never hear of it, and nothing in a walk needs it.

## Adding a sight

A landmark: its solid's id and its line in `Sights.LANDMARKS`, and the line's
Catalan and Spanish in `data/words/play.json`. Something that happens: a case in
`Sights.happening`. Only what the camera does not show by itself: above the
picture, or behind it.

## How it is checked

`tests/unit/test_look_at.gd`; `{"do": "sight"}` in a drive, as in
`tools/drives/badalona_cremada.json`.
