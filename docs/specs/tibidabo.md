# Spec: Tibidabo

Status: built, awaiting its feel play, 2026-12-24 (decision 43). The eighth barri, and the first
brought over whole from PoLR 1 (its walk 21, `systems/tibidabo.gd` and
`systems/unicyclist.gd` there): a mountaintop with a funfair, a road, a
balustrade over the city and a funicular climbing beside the walk.

## What comes from PoLR 1

| PoLR 1 | Here |
|---|---|
| The balustrade over the drop, the city in the haze below | the mirador along the south and west, `view/hilltop.gd` |
| Three coin viewfinders on the balustrade | the kind `viewfinder`, on the Llista |
| The funicular on the walk's clock, and the goal of watching it go by | `sim/funicular.gd`, the goal kind `funicular` |
| The trackside signal that flashes while the carriage is near | the kind `rail_signal` |
| The juggling unicyclist crossing the road | the hazard kind `unicycle` |
| The cotton candy cart, the bunting, the bulbs on the marquee | the kinds `candy_cart` and `fair_post`, garlands |
| The fairground band organ | heard from the carousel |

New here: a carousel, whose animals are the game's own nine dogs, and
cyclists who ride up the road, turn round and ride down again.

Left out for now: the pin that slips from the juggle and can be snatched, the
bark that startles the unicyclist into a pirouette and the human who
freewheels downhill on a dropped pram (`docs/IDEAS.md`).

## What it must do

1. **A mountaintop, not a tabletop.** A style with `"hilltop": true` has no
   wooden plinth: wooded slopes fall away from the paved ground on every side
   (`Funicular.drop`, so the track lies on the same slope) to a city of blocks
   `CITY_DEPTH` below, with the Eixample's grid, the Diagonal across it, the
   sea beyond and the other landmarks standing in it, far off and low. The
   church and the big wheel stand behind the summit to the north, painted
   backdrops as everywhere (decisions 27 and 34).
2. **The funicular runs by the clock.** A layout with anchors `funicular_0`,
   `funicular_1`, ... of kind `funicular` has one: up from `BELOW` m down the
   slope, over the edge, along the anchors to the last, a stop, and back. Where
   it is depends on the tick and nothing else, so it adds nothing to the state
   hash. It runs behind a fence: it never meets a dog, a human or the leash.
3. **The goal `funicular`**: a dog within `radius` (default 9 m) of the
   carriage while it moves on the level. `anchor` says where to stand, for
   the bot and for whoever reads the data.
4. **The unicyclist** (`hazard_unicycle_*`) rides a loop across the terrace at
   2.4 m/s. Between laps he stands rocking on the spot, which is the warning.
   Being ridden into knocks the phone once (one crack) where traffic breaks it.
   A close pass is a near miss, as with traffic.
5. **Cyclists** ride up and down the road as a pair and turn round before the
   crossing and before the road's end. No walk is sent into their lane: the
   bots were run over in one walk of five when it was. They are a danger to
   a human who is dragged there.
6. **The funfair is made up.** It is the Tibigós, no real park's name or logo.
   The mountain, the road and the funicular keep their public names.
7. **Three walks and a Llista**, as every barri has
   (`docs/specs/missions.md`, `docs/specs/llista.md`): The Funfair on the Mountain
   round the summit, the same walk backwards, and The Mountain Road along
   the road and through the pines. The FGC line opens it with Gràcia's stamp;
   Sarrià, on the way, has no barri yet and the train goes through.

## The map

170 x 140 m, open to the south. From north to south: the halls and the top
station, the summit's paved terrace with the carousel in the middle, the road,
the pine garden, the mirador and its balustrade. The funicular runs up the
east side.

## Tests

- `tests/unit/test_tibidabo.gd`: the layout and its routes audit clean, the
  walks load, the carriage comes up, stops and goes down on the tick, its
  goal is met by a dog at the fence as it passes, the juggler knocks a phone
  and counts no traffic hit, the carousel has one dog of each breed.
- `tests/unit/test_hilltop.gd`: no plinth, the slope never rises above the
  ground, the city lies below it, no treetop stands before the view south.
- `tests/unit/test_collider_audit.gd` builds every new kind in every style.
- The mission bots play the three walks and the Llista to three stars, with
  three noise seeds each.
- Drive `tools/drives/tibidabo.json`.

## For the feel play

- Is about nine minutes (the bot's) for the first walk too long? The route
  is 350 m; Montjuic's is 220, the Sagrada Familia's 380.
- Does the funicular come often enough to wait for?
- Is the unicyclist seen in time, and is one crack a fair price?
- Is the view worth stopping for?
