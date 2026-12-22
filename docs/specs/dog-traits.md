# Spec: what each dog does differently

Status: draft 1, 2026-12-22 (backlog 63). Code: `sim/dog_kind.gd`. Checks:
`tests/scenario/test_dog_kinds.gd` and the mission bots
(`tools/mission_bots.sh --dog=bulldog`, or any other id).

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

## Tito: under, not round

A bench is a wall to Millie. To Tito it is a roof.

- He goes under benches, cafe tables, chairs and handrails, and his leash
  goes under after him, so it does not snag there. What has room beneath it
  says so in the registry (`under`, `docs/specs/layout.md`).
- It shows: head down, ears back, and the leash drawn below the seat
  (`view/headroom.gd`).
- He is narrower too, 0.57 of Millie's width: gaps she squeezes through he
  does not notice.
- He pays with weight, 0.45 of hers, whenever he stands or plants: a yank
  takes him farther than it takes Millie, and a planted Tito gives ground.
  Running, he pulls as hard as she does. Light there too, he could not
  close a lap of a pole, and the bots failed every walk that asks for one.
- Pace 1.1, as in PoLR 1. PoLR 1 also cut his plant to 0.35; the light body
  already does that work, and on top of it he could not hold La Gavina.
- His human still walks round the bench. What he slips under, they do not.

The bots finish 22 of the 23 walks as Tito on the seed the full tier plays
(1), and Barceloneta's far one on seeds 0, 2, 3 and 4. On seed 1 it ends on
the way home, every goal met, with two bumps.

Left for the feel play: does he duck enough to see that he went under, and
is being light funny or only weak?

## Pipa: a run-up

Pipa has momentum. She trots like anyone; the galgo is in the sprint.

- Sprinting straight on, she gathers a gallop: 1.35 times a sprint after
  0.9 s of it. A sharp turn or a walk loses it.
- She cannot stop where she plants. She skids, 14 m/s2: under a meter from
  a trot, over four from a full gallop. That is PoLR 1's "weak
  plant", and it is only weak while she slides.
- **The haul.** A gallop of 0.85 or more that meets the end of the leash
  takes the human along: they come stumbling after her, and the phone
  survives. It needs the run-up, from a couple of meters behind them.

The bots finish 21 of the 23 walks as Pipa on the seed the full tier plays
(1). The other two, Barceloneta's second (the leash jams on the volleyball
post) and the Festa (two bumps and the giant), finish on seeds 0, 2 and 3.
She beats both bosses, once the bot brakes sooner than it does for Millie.

Left for the feel play: is the skid funny or only late, and does anybody
find the haul without being told?

## Duna: over, not round

Sprinting at a low thing, she goes over it.

- What she clears is no more than 0.92 m above her feet: benches, chairs,
  tables, bollards, hydrants, handrails, and a row of them up to 3.6 m
  deep. Not a bin, not a fountain, and never a fence at the map's edge.
- **No new button.** A sprint is the run-up; a trot stops at the bench as
  ever, so she can sniff it. From standing, hold sprint and push.
- She looks before she leaps: with a wall in the way, nowhere clear to
  land, or a landing farther off than her leash is long, she does not.
- It is one shape, 6.4 m/s and 1.05 m high, and is not steered in the air.
- **The leash goes over with her** and lies across the bench. Her human
  does not. They come round, or the leash is hung up on it, and that is
  what the leap costs.
- PoLR 1 gave every dog a hop on a button and Duna the bench on top. Here
  only Duna leaves the ground, until play asks for more.

The bots finish all 23 walks as Duna with three stars on the seed the full
tier plays (1), and she beats both bosses.

Left for the feel play: does a leap ever come when it was not wanted, and
is a leash over a bench a trick or a nuisance?

## Bruna: they thought it was their idea

Bruna herds. Trotting or walking within 1.7 m of her human, she presses
on them, and they give way at up to 0.95 m/s, straight away from her.

- Beside them she turns them, by a third of a right angle or more. Behind
  them she hurries them, to 1.7 times their walk.
- Ahead of them, within 60 degrees of their way, she only leads. Draft 1
  slowed them there, and since a dog on a leash is mostly in front, the
  bots ran out of time on walks all over Gràcia. Their way is how they
  move, not how they face: along a wall the two differ.
- It fades over most of a second, so weaving behind them, as a sheepdog
  does, drives them on.
- It works while they text, call or drift toward a lamppost, which is what
  it is for. Not on a human who is down, stumbling or waiting on the leash.
- A sprint past does nothing, nor does standing there or planting.
- It shows: she goes low, head down and ears back, and they say "This way,
  then."
- She turns them off a lamppost, never onto a line that meets one within
  3 m. Draft 1 did, and broke the phone more than twice as often as Millie
  on the plaza lap; now it is 15 bumps to 12 over twenty seeds.

The bots finish all 23 walks as Bruna with three stars on seed 1, and she
beats both bosses.

Left for the feel play: can you steer with a keyboard, which only trots,
and does she ever herd when you only meant to walk along?

## The rest, in order

Perla digs fast. Millie smells what the others miss. Pep and Lola have none
in PoLR 1; theirs are to be found.
