# Spec: where each dog is met

Status: draft 1, 2026-12-22 (backlog 63, decision 39: dogs are met through
the story and the barris, not bought with stars). Code: `data/cast.json`
(who, where and what is said), `world/cast_files.gd`, `sim/meeting.gd`,
`view/waiting_dog.gd`, `app/session_cast.gd`. Checks:
`tests/scenario/test_meeting_dogs.gd` and the `meeting` drive.

## What it must do

1. **Millie is yours. The other eight are out there,** each in one barri,
   beside a walk: they have given their humans the slip, and the leash lies
   on the tiles behind them with nobody on the other end.

   | Dog | Barri | Where |
   |---|---|---|
   | Lola | Gràcia | on the first walk, between the two plazas |
   | Mochi | Tibidabo | on the summit, under the church, facing away from the view |
   | Pep | Eixample | the terrace on the cut corner |
   | Bruna | Santa Coloma | the lookout at the top of the hill |
   | Tito | Gòtic | the west street |
   | Perla | Barceloneta | by the palms |
   | Duna | Tarragona | up by the cathedral |
   | Pipa | Sitges | the sea side of the promenade |

2. **Meeting is standing nose to nose.** Within 1.8 m, nearly still
   (1.2 m/s), for 0.7 s. No button. Trotting past is not a meeting. Within
   6.5 m the dog gets up, turns to you and wags, so you know there is
   something to do; when you meet, she dances.
3. **It is said and saved at once:** a card with her name, breed and a line,
   whatever becomes of the walk. Save version 6 keeps `dogs_met`.
4. **Then she can be walked,** from the picker (`docs/specs/dog-picker.md`).
   Until then she is Somebody: a shape on the stage, and where to look.
5. **She stays in her barri** after, and is pleased to see you, unless she is
   the one on the leash.
6. **She gives way.** A dog on top of her makes her step back and round, up
   to 1.1 m, never into a wall; then she goes back to her place.
7. **It does not touch the walk.** A meeting reads the sim and writes
   nothing, so replays, goldens and the bots are as they were.
8. **In reach, in nobody's way:** within 4.2 m of a walk's line, 1.4 m off
   every line anybody walks, 2.5 m off traffic, 0.6 m clear of solids.
9. **The metro map says** how many are still to be met at a station, and
   Millie smells a stranger as she smells the cat, in teal.

## Who has whom

- The second player starts with Lola, met or not: a friend who sits down to
  play should not have to be Millie too. Beyond her, what one player has met
  both may walk.
- **A save from before version 6** keeps the dogs it had on the leash and
  meets the rest: all nine could be picked then, but nobody had earned them.
- `--dog=` walks anybody, and `--unlock=1` opens the picker as it does the
  map.

Nine dogs stay nine, spread from the first barri to the last (decision 47):
two of the four that open after Gràcia have one, then the Gòtic and Sitges,
then Barceloneta, Santa Coloma and Tarragona. A barri with nobody to meet is
meant. A save that had met one keeps her.

Left for the feel play: is 0.7 s of standing noticed, or does it happen
before you meant it; and does a walk with a phone to save leave time to stop?
