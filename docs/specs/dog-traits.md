# Spec: what each dog does differently

Status: draft 1, 2026-12-22 (backlog 63). Code: `sim/dog_kind.gd`. Checks:
`tests/scenario/test_dog_kinds.gd` and the mission bots
(`tools/mission_bots.sh --dog=bulldog`).

## The rules

1. **One physical difference each,** which a player notices within a
   minute without being told. Not a table of multipliers: PoLR 1 had those,
   and most of its dogs played alike.
2. **Every dog can finish every walk** with three stars. The bots prove it
   before Santtu plays.
3. **One dog at a time,** as a feel change.
4. **The replay carries the dog,** and every change of dog, since a walk
   may change dogs in the middle (`docs/specs/dog-picker.md`). A dog with no
   difference of her own hashes as Millie, so older replays still hold.
5. The picker says what a dog does (`does` in `view/dog_breeds.gd`) when it
   does it, and not before.

## Mochi: he will not be moved

Millie planted still skids: her human walking on takes a fifth of the
stretch out of her, and a yank reels her in. Mochi planted does not move
at all.

- The human at the end of the leash stops as if it were tied to a post.
- The yank still comes. It has to go somewhere, so the human comes to him,
  over their own feet: a stumble toward the dog and "Oh, come on." The phone
  survives it.
- He pays with pace: nine tenths of Millie's, at a trot and a sprint.
  PoLR 1's 0.84 left the bots short on three walks.
- The bots finish all 23 walks as Mochi with one seed of noise or another.
  On the seed the full tier plays (1), two end early on accidents Millie
  can have too, none while planted: a scooter in the plaza lap, the Gegant
  and a lamppost at the Festa. Both walks finish on seeds 0, 2 and 3.
- Off his feet he is pulled like anyone. A whirl is as it was: a planted dog
  never whirled.

Left for the feel play: is a yank that turns on the human funny the tenth
time, and does he need more than a stumble to show for it?

## The rest, in order

Tito fits through gaps and is easily reeled in. Pipa is fast and plants
badly. Duna clears a bench. Bruna steers the human by walking beside them.
Perla digs fast. Millie smells what the others miss. Pep and Lola have none
in PoLR 1; theirs are to be found.
