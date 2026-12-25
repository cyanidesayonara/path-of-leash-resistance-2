# Spec: Weather, and the wind first

Status: the wind is being built, 2026-12-25 (decision 52, backlog 79). Rain has its look
(`view/weather_view.gd`) and no rules; night is not started. Santtu: "various
kinds of weather, like strong wind that blows the leash around, and as well as
people's clothing and umbrellas and whatnot."

## What the wind is for

The leash is the game, so the wind is about the leash. A gust takes hold of
the slack and carries it downwind in a long belly, round whatever stands
there. Done when a gust changes what a player does with the leash: pull it
taut, or stand so that it blows clear, or use it to throw a turn round a pole
they could not have walked.

## The gust

`sim/wind_sim.gd`. The wind blows one way for a whole walk (a mission's
`"wind"`, in degrees from north), and comes and goes:

1. **Calm**, 6 to 10 s, the length from the walk's seed.
2. **Coming**, 1.4 s: the warning. Leaves and paper run along the ground, the
   laundry lifts and the sound rises, all from upwind. Nothing pushes yet.
3. **Blowing**, 2.6 s, rising fast and dying slowly.

## What it pushes

- **A slack leash.** While it blows, a leash that is not near taut has its
  whole reel to belly with, floats, and is pushed downwind. A taut one has
  nothing to give. A point held by a pole stays held.
- **A light dog** drifts a little, a heavy one not at all. Planted, none does.
- **The human** is not pushed: a player must never lose a phone to something
  they could not have stopped.

Nothing that breaks a phone comes from the wind alone. The leash it wraps
round a pole does what a leash round a pole does.

## In the sim, and in the picture

The rope's part, the dog's and the gusts are in the sim and in its state hash,
so a replay blows the same. A walk without `"wind"` makes no `WindSim`: its
replays and goldens do not change by a bit. Leaves, laundry, palms and trees
read the sim's strength (`view/wind_view.gd`, the `gust` shader global) and write
nothing. Coats, awnings and umbrellas are still to come.

## Where

First on one walk that wants it: the Badalona promenade is the open coast. Then
a second walk in the hills.

## Checks

- With no `"wind"` the state hash is what it was.
- The same seed blows the same gusts; there is always a warning.
- A slack leash ends up downwind of where it hung, a taut one within a hand
  of where it was.
- A gust carries a slack leash against a pole downwind of it.
- The bots still finish the windy walk.
