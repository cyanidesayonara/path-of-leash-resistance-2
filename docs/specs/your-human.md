# Spec: your human

Santtu, 2026-12-24: "We should probably have some kind of proper character
editor/selector, not just a boy/girl switch like we've had so far in these
PoLR games" (backlog 73). Code: `view/human_look.gd` (the parts),
`ui/human_picker.gd` and `ui/look_row.gd` (the screen), `view/human_stage.gd`
(who stands on it), `app/session_humans.gd` (what a choice does).

## What it must do

1. **Fourteen parts, each chosen by itself**: height, build, size of head, hair (eight, as in PoLR 1), its
   color, face, skin, glasses, headphones, top (six, from a hoodie to an open jacket) and its color, bottoms
   (four, from jeans to a skirt over tights) and their color, and shoes. Nothing
   is him or her, so nothing goes only with one of them.
2. **Two ways in**: Choose your human on the title and in the pause menu. Esc
   or Done goes back where it came from.
3. **A choice lands at once**, on the stage and in the walk behind. It is
   saved when the screen closes. The films show the same human.
4. **The camera comes to what is being chosen**: near for the head, back for
   the clothes. They look up from the phone for once.
5. **Surprise me** makes somebody else, never the one who was there. **The
   usual** brings back the series' own.
6. **In co-op each player has a human**, on two tabs. The reel's color is not
   a choice: it tells the pairs apart.
7. **Until somebody chooses, it is the series' him** (`SERIES.md`, Your
   human): the first screen, the key art and the store pages show him.

## The save

`human_looks` holds {part: index} for each player. Options are only ever added
at the end of a list in `HumanLook`, never moved or removed. A part that is
missing or makes no sense is as usual (`HumanLook.valid`), and a save from before the
tops has its hoodie's and pants' colors under their old names (`HumanLook.ONCE`). A replay says
nothing about looks.

## Sizes

`HumanBody.tall` scales the whole of them, `_broad` the trunk's bones (limbs take half of
it) and the face its own. The sim knows nothing of it: the same capsule, and the hand with
the reel is where the leash ends whatever the arm (Santtu, 2027-01-01: "give the player
free hands in the character editor to make up any kind of character they want").

## The models

`tools/sculpt/human.py hair` bakes the five hairs that no head brings into
`view/models/human_hair.glb` (then `slim.py --limit 0.0012`, and an import without
LODs, tangents or shadow meshes, for the web); the bed hair and the bun come with the two
heads. Glasses are drawn by code.

## Not yet

Hats and beards. Whether the other games share the list
of parts is a question for `polr-series`.

## Checks

`tests/unit/test_human_look.gd`; `tools/drives/your_human.json`.
