# Spec: Weather, and the wind first

Status: the wind is being built, 2026-12-25 (decision 52, backlog 79). Rain is a look with
no rules (below); night is built (`night.md`). Santtu: "various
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

## Rain

A mission's `"weather": "rain"`, with `"light": "cloudy"` for its sky. Santtu,
2026-12-27: "each individual walk could have different weather, different time
of day". It is a look and nothing else for now: no rule reads it.

- **The sky** (`view/cloud_light.gd`): the sun behind clouds, shadows a third
  as deep and some lights on indoors.
- **The street** (`world/shaders/wet.gdshaderinc`, the `wet` shader global):
  stone darkens and shines, and puddles stand in the same dips every time, fewer
  and muddier on earth. Every floor shader calls `rain_on` or `rain_on_soil`, and
  a test finds one that does not. A street takes 9 s to soak and 75 s to dry.
- **The rain** (`view/weather_view.gd`): streaks, rings and a patter. J
  toggles it anywhere.

- **It clears up.** A walk's shower lasts until half its goals are done, or 4
  minutes: the clouds part over 14 s into the barri's own noon, and a rainbow
  (`view/rainbow.gd`) stands opposite the sun until the street has dried.
- **The people** (`view/umbrellas.gd`): most of those on their feet put an
  umbrella up. Whoever sits has the terrace's parasol.

First on La Volta de Gràcia. Still to come: people who hurry, and a wind that
takes an umbrella.

## Clouds

On a fair day the shadows of clouds drift over the ground of every barri, big and
soft, the way the wind goes (`cloud_light` in `world/shaders/wet.gdshaderinc`, the
`cloud_shade` shader global; `view/weather_view.gd`). None at night or in the
rain, when all is in the shade.

## Where

First on one walk that wants it: the Badalona promenade is the open coast. Then
a second walk in the hills.

## Seasons

A mission's `"season"`: `"autumn"` or `"winter"`; with none it is summer. The
layout carries it to whoever draws the barri (`Layout.season`,
`world/seasons.gd`); no rule reads it.

- **Autumn:** each plane tree has turned its own shade, a few hold out green,
  leaves lie in heaps under them and all over the streets, and more come down
  round the dog (`view/falling_leaves.gd`).
- **Winter:** plane trees are bare, with the last leaves on the
  ground.
- Palms, pines, cypresses and holm oaks look the same all year.

El Barri is walked in autumn. Not yet: coats, lights over the streets, what the
stalls sell, and snow on Tibidabo.

## Checks

- With no `"wind"` the state hash is what it was.
- The same seed blows the same gusts; there is always a warning.
- A slack leash ends up downwind of where it hung, a taut one within a hand
  of where it was.
- A gust carries a slack leash against a pole downwind of it.
- The bots still finish the windy walk.
