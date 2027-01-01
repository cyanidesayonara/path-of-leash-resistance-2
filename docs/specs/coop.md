# Spec: what two leashes do together

Status: draft 2, 2027-01-01. Backlog 92: couch co-op with things to do that
one leash cannot. The camera and the keys for two are `camera.md` (Co-op) and
`controls.md`. A walk alone is untouched: `SimWorld.coop` is null with one
pair and nothing here is hashed.

## The six

`CoopSim` (`sim/coop_sim.gd`) watches the two pairs after everything else has
stepped. The first four it only counts; the last two also change something: a
pickpocket stays down, a scolding ends. Each counts once until it is let go: a
coil left on a lamp or a leash left crossed never scores again by itself.

| What | When it counts | Trick |
|---|---|---|
| maypole | both leashes have `WOUND` (0.75) turns or more round the same pole for `MAYPOLE_HOLD` (0.25 s). It is let go when either has under `UNWOUND` (0.5), and no pole counts again for `MAYPOLE_COOLDOWN` (6 s) | MAYPOLE, 450 |
| sync_whirl | both humans whirl or fly at the same moment | SYNC WHIRL, 550 |
| team_save | a pair sees off the pickpocket that is after the other pair's human (`street-pests.md`). Saving your own is a Heroic Save only | TEAM SAVE, 600 |
| cross | the two leashes are caught on each other (`rope.md`, Leash on leash), both stretched to `CROSS_TAUT` (1.02) or more, for `CROSS_HOLD` (0.5 s) in all | none, a goal only |
| caught | a pickpocket one pair has put down (by leash or by shove) has the other pair's taut leash drawn across them before they are up again (3 s). They are tied up instead (`PestSim.tie_up`) | CITIZEN'S ARREST, 700 |
| bail | a dog stands within `BAIL_REACH` (1.2 m) of the other pair's human for `BAIL_HOLD` (0.25 s) while they scold their own dog. The scolding ends there and the human is charmed (`HumanMoodSim.bail_out`) | PUPPY EYES, 350 |

- **A touch is not a wrap.** A leash that runs straight past a lamp touches it
  with under half a turn. The turns are those of a `wrap` goal
  (`MissionSim.turns_round`), so a leash lying on the other one's coil counts.
- The poles are looked at every `LOOK_TICKS` (6 steps), as turns are dear to
  measure.
- **A slack leash rests at a stretch of 1.0**, so a crossing asks for more than
  that. The hold counts back down while the leashes are slack, so a contact
  that flickers for a step does not start it again.
- **Only the players' leashes.** `RopeCross.held` counts every leash near
  another, the passers-by's too. `RopeCross.pairs_close` is the two players'.
- **One leash alone never catches.** The pair that put the pickpocket down can
  pull across them again and nothing comes of it: they get up and run.
- Bailing a dog out is no Good Dog moment of hers: it does not count as one,
  and the scolding still counts as a scolding.
- Both pairs get the trick, in each one's own chain (`combos.md`).
- A new walk starts from nothing (`SimWorld.start_mission`).

## Goals

A mission may list `coop_goals` next to its `goals`, of kind `coop` with a
`what` from the table and a `count` (default 1). With two pairs they stand at
the end of the list under BONUS FOR TWO DOGS. They are a bonus: stars, the
results card's count and the way home look at the mission's own goals only
(`Mission.core_goals`), so two players are never asked for more than one is.

Two or more walks in every barri have one, and so has each dollhouse, never
the same one twice in a barri. Pickpockets and things to be told off at are
not everywhere, so a walk asks for `team_save`, `caught` or `bail` only where
one stands within 5 m of the way the humans go
(`test_every_bonus_can_be_had_on_its_walk`).

## A human scolds their own dog

Marks and digs are counted per dog (`DogBusiness.naughty`), so a second dog
digging in the same flower bed gets nobody else told off.

## Joining

The pause menu's "Two dogs (couch co-op)" starts the walk again with two
pairs, and "One dog (solo)" with one. Start on a pad that is not the first one
connected opens the pause menu on that row, so a second player joins with
Start, then A (`SessionKeys.asks_to_join`). It asks first because the walk
starts again.

## The dollhouses

When the pairs part there the screen is cut as anywhere, and each half keeps
the dollhouse's side camera (`dollhouse.md`): from the street camera's height
the floors above would hide the pair.

## Tests

- `tests/unit/test_coop_mechanics.gd`: each of the six, by input where input
  can do it, and what only looks like it; the bonus and the stars; the scold.
- `tests/unit/test_coop_systems.gd`: the dollhouses, pests, moods, letters and
  bell with two pairs, and the pause menu's row.
- `tests/unit/test_split_screen.gd`: a dollhouse cut in two, side on.
- `tests/tools/test_pad_walk.py`: a second pad joins with Start and A.
- Drive `tools/drives/coop_tricks.json`: a crossing slack and taut, and a
  maypole, with `expect` steps.
- Drive `tools/drives/coop_rescues.json`: a pickpocket tripped by one leash and
  tied up by the other, and a dog bailed out of a scolding.
