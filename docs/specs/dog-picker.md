# Spec: choosing your dog

Status: draft 1, 2026-12-22 (backlog 63). Code: `ui/dog_picker.gd` (the
screen), `view/dog_stage.gd` (the dog on it), `app/session_dogs.gd` (what a
choice does). Checks: `tests/unit/test_dog_picker.gd`, the monkey
(`docs/specs/overlays.md`) and the `menus` drive.

## What it must do

1. **Three ways in:** Choose your dog on the title, the same in the pause
   menu, and B in a walk. Esc or Done goes back where it came from.
2. **Looking is not picking.** Moving to a name, by arrows, pad or mouse,
   puts that dog on the stage. A press picks: the dog prances, the row
   says "on the leash", and the screen stays. Pressing the same name again
   is Done.
3. **A pick lands at once,** in the walk it was made over, and is saved.
   Nothing about the walk restarts, and the replay keeps the change
   (`docs/specs/dog-traits.md`).
4. **In co-op each player has a dog.** Two tabs say whose is being picked,
   both are saved, and two players may pick the same one. The second dog
   keeps the turquoise collar that tells the pair apart in play.
5. **It takes every key** while it shows, the walk holds still under it,
   and the walk's 3D is not drawn behind the stage.
6. **Only dogs you have met can be picked**
   (`docs/specs/meeting-dogs.md`). The rest are Somebody: a dark shape on the
   stage, "not met yet", and a line that says where to look. Pressing one
   does nothing.

The names, breeds and lines are in `view/dog_breeds.gd`. A line is about
who the dog is. What a dog does differently, once it does, is its own line
(`does`).

## The logo

The title's logo is `ui/wordmark.gd`: PoLR 1's box-art wordmark as
`docs/SERIES.md` sets it, drawn with the engine's own face as PoLR 1 draws
it, cut thick, with a "2" in the LEASH red. No other text uses that face.
