# Spec: Badalona

Status: built, awaiting its feel play, 2026-12-24 (decisions 43 and 44). The
ninth barri, after PoLR 1's walks 4 and 27 (`systems/passeig.gd`,
`systems/cremada.gd` and `entities/dimoni_threat.gd` there): from the town
square to the end of the pier, in the week of the Cremada.

## What comes from PoLR 1

| PoLR 1 | Here |
|---|---|
| The traca across the street, lit by whoever comes near | `sim/traca_sim.gd`, the goal kind `traca` |
| Red, black and gold pennants from wall to wall | garlands whose ids begin `dimoni_flags` |
| The underpass, the train rumbling over it | `sim/coast_train.gd`, the goal kind `train` |
| The Dimoni parked on his float before he burns | the kind `dimoni`, on the beach the night he burns and on no other walk (Santtu, 2026-12-27) |
| The volleyball court, the churro cart, the showers | the net, a kiosk, the kind `beach_shower` |

New here: the Pont del Petroli to walk out on, over real water, the bronze monkey
with his bottle at the top of its ramp, and a bronze dog at its end.

Left out for now: the Dimoni at large at night, the kite flyer, players on the
court (`docs/IDEAS.md`).

## What it must do

1. **The traca.** A layout with anchors `traca_west` and `traca_east` has one
   string of firecrackers between them. A human within 5.6 m of it lights the
   fuse. It fizzes for 2.2 s, then the bangs cross the street in 2 s. A human
   within 1.5 m of it on the ground while it bangs drops back and the phone
   takes one crack, never more than one a string. Left alone they walk right
   under it. The dog can hold them back until it is over or hurry them through
   before it starts: both count as a save. After 20 s, and once everybody is
   9 m off, a neighbor has hung another.
2. **The warning is readable.** The spark climbs the fuse, the fuse gets
   louder and the ground under the string glows, faster as it nears.
3. **The goal `traca`**: `count` strings (default 1) gone off with no phone
   knocked, since the walk began.
4. **The train runs by the clock.** Anchors `train_west` and `train_east` are
   the ends of the line. Every 34 s a train of four cars crosses, one way and
   then the other. It depends on the tick alone and adds nothing to the state
   hash. At both ends the line runs on through the pale city (`PaleRails`), and the
   train comes out of the haze there and goes back into it: no tunnel, no building
   across the tracks (Santtu, 2026-12-27).
5. **The goal `train`**: a dog within `radius` (default 3.5 m) of `anchor`
   while any of the train is over her.
6. **The open coast.** A style with `"coast": true` ends its tabletop at the
   beach: the sand shelves down to a sea 1.4 m lower than the streets, which
   runs to the horizon, and the pier stands in it on piles. One can swim in it as
   far as a line of floats (`swimming.md`); a rope along the sand closes it only
   beside the pier and the port. Nothing of the city stands on the horizon
   (`docs/specs/skyline.md`).
7. **Public places only.** The square, Carrer del Mar, the Rambla, the
   promenade, the beach and the pier keep their names; every other street has
   none. The works is ANÍS DEL GOS, nobody's brand.
8. **Six walks, a festival and a Llista**: Down to the Pier, the same backwards,
   Under the Railway through the lanes and over the sand, and All the Way to the Harbor: along the
   Rambla, over the red bridge and out on the breakwater. First Swim of the Year goes past the
   pools to the dogs' beach and into the sea. From Square to Square goes from square to square and
   round the park, and ends at the basketball court. The night is
   `cremada.md`. L2 opens it with the Sagrada Familia's stamp.

## The map

310 x 251 m, open to the south, the sea at the bottom of the map as Barcelona
draws itself: west is down the coast towards the city. From north to south: the
square under the town hall, the street across, Carrer del Mar between two lanes and over
two side streets,
the Rambla under its palms, the railway between its walls, the promenade, the beach, the
sea.

Along the shore, after the portfolio walk's seafront, which was laid out from
photos (Santtu, 2026-12-27: "look like it does in real life, more or less"). It is
shorter than the real one and in the real order. Going west from Carrer del Mar:

| What | How |
|---|---|
| The underpass from Carrer del Mar | bridge `deck_1` |
| Four bars between the line and the promenade, a palm between each two; two have a terrace on the roof | `bad_bar_*`, `world/seafront_town.gd` |
| The fàbrica and its chimney | `bad_works`: an anise distillery, nobody's brand. One long blank wall to the sea with the name painted on it; its windows look on the line |
| The Pont del Petroli in front of the fàbrica, high over the water, a ramp up to it, and an underpass on the way | `bad_pont`, `bad_pont_rampa`, `world/pont_petroli.gd`, `deck_0` |
| The monkey on his bench, up on the pier where the ramp ends, his back to the rail | `mono`, `tools/sculpt/statues.py`; ours, after the portfolio walk's |
| A house of restaurants | `bad_menjar` |
| The red footbridge over the line, a flight at each end | `footbridge()` in the generator |
| The port: the hotel, the quay, a pontoon of boats, the breakwater and its light | `bad_hotel`, `bad_moll`, `bad_mole`, `far_port` |
| The port's square: its name in blue letters on the west side, facing east, and palms in pots and in pits, a hedge and a row of palms behind its fence | `world/port_badalona.gd` |

On the Plaça de la Vila stand the town hall, on Carrer del Mar's axis, and the brick
market hall on its east side with stalls outside (`world/badalona_town.gd`), both after the
portfolio walk's, which were drawn from photos. Four real flags fly on the town hall:
Badalona's, drawn from its picture on Wikimedia Commons (its red bands lie across, though they stand
upright on the coat of arms; Santtu, 2026-12-27), Catalonia's, Spain's and Europe's
(`tools/make_flags.py`, `world/flag_cloth.gd`). They follow the weather: they lift and sink in a light breeze off the sea, a gust (`weather.md`) swings them
round and snaps them out straight, and rain weighs them down.

The town (Santtu, 2026-12-27: "make the buildings and the area look realistic", not the
exact layout) is a mix of houses (`barri-style.md`, Kinds): low ones and modernista
fronts on Carrer del Mar and the square, brick flats among them on the Rambla. One
front there ends in a round top with a sailing boat on it. The Rambla has two full rows of palms,
terraces under white canvas between boxes of green, the monument to Roca i Pi facing the
sea and the two boys at leapfrog by the line (`world/rambla_furniture.gd`,
`tools/sculpt/statues.py`: ours, plain figures, not copies). A steel arch with a round
blue sign opens Carrer del Mar, which is laid in gray slabs. Masts and wires run
over the tracks (`world/catenary.gd`).

Carrer del Mar was one block long until 2026-12-27. Santtu missed the streets that go off it to
both sides before the square, so it is 72 m now, and two side streets cross it, from the
Fàbrica's street in the west to the end of town (`side_streets()` in the generator). Houses
10 m deep face it, and behind them others face the side streets
(`between_the_side_streets()`).

Then he wanted more streets across, everything within reach and squares that break up the
blocks, so both side streets run from the west end of town to the park, and three places are
cut out of the blocks or stand where the map was empty (`world/town_squares.gd`,
`world/playground.gd`; `test_badalona_places.gd` walks to all of them):

- **Plaça Pep Ventura**, west, after the portfolio walk's: one half bare worn concrete, the
  other a garden laid in red and cream blocks (`lattice`), with plane trees, a round clipped
  bed and a playground on a blue floor. A ring of people dances a sardana on the bare half
  (`view/sardana_view.gd`; he whose name it has gave the dance its music). They make room for
  whoever comes through. A basketball court with painted lines is beside it, and no club's name.
- **Plaça de Pompeu Fabra**, east of Carrer del Mar: palms, benches and the way down to the
  metro's L2, 14 steps to a grille.
- **Can Solei**, the park at the east end, past the clock tower of brick and stone: a square of
  sand round it, a pond with a brick castle in it, pines, and lawns with a hedge to the street.

A passage crosses the three longest blocks. At the west end of the Rambla, by the red
bridge, is the dogs' green (`green_*`, `DogBeach`): grass in a fence with bars to jump, poles to
weave through and a table, and two dogs loose on it, as on the beach.

The station (`world/station_house.gd`) follows the one of 1899: exposed brick in three parts,
round arches at the street, flatter ones on the first floor, square windows at the top, the
middle taller under a gable. The words are from a local-history paper and the shapes from the
portfolio walk's. Its name stands on a wall of its own over the middle, clear of the windows:
written over them nobody could read it (Santtu, 2026-12-27). On the line's side it has a
platform with an iron roof and the name on two boards.

East of Carrer del Mar (Santtu, 2026-12-27): the station on the town's side of the tracks,
between two underpasses and with the monument in an open square before it (it stood wall to
wall with the flats first), a row of flats on the same side past the next underpass, and on the sea's side a swimming complex between the promenade and the sea,
`bad_piscina` and `pool_deck` (`world/pool_club.gd`). Past it is the dogs' beach
(`world/dog_beach.gd`), fenced, its gate on the west down the lane beside the pools. Two dogs
run loose on it and in the sea off it (`view/loose_dogs.gd`; drawing only, they keep off
everybody). A groyne closes the shore.

Two beach bars stand on the sand. The names on the signs are made up.

The line runs at street level, as it does in the town, and the three underpasses go
down under it: 14 steps, a floor 2.66 m under the street, and 14 steps up
(`underpasses()`; `BarcelonaDressing.dips` leaves the hole in the ground's slab).
Under the line their walls end below the rails. All three are painted from the top step
to the top step (`world/underpass_art.gd`): sea life in two, and in Carrer del Mar's the
beach from above, the sand at both ends and deep water under the line. The murals are
Santtu's own, drawn in code for the portfolio walk. Until 2026-12-27 the line ran on a
bank 4 m high, which hid the sea from the Rambla.

The pier stood east of the street until 2026-12-27. Santtu saw that it was the wrong
side: facing the sea it is on the right. Then it was too near the hotel and lay flat on
the water. It carried oil once, so its deck is 2 m over the promenade, on pairs of
concrete piles with the pipes still under it. The ramp is 40 slabs that each rise 5 cm:
bodies climb them as steps, and `PontPetroli.sloped` draws them as one slope. Its foot is a
funnel, 13 m wide where it leaves the promenade and the pier's own 7 m from 12 m up
(`PontPetroli.half_at`, `ramp_half` in the generator).

The human walks to exact points, so every goal is within a leash of the walk
that asks for it. Cyclists keep to the promenade east of the first underpass,
which no walk goes along.

## How it looks

Badalona is not Barcelona, and the ground says so first. Santtu's own words,
and the 3D walk (`portfolio-site`) as the art direction:

- The promenade is big poured concrete slabs, 6 x 2.8 m, light and nearly
  neutral; the Rambla the same in 3 x 2.5 m, a little warmer. No red cycle lane:
  cyclists share the promenade.
- The slabs are floated smooth, with a slight sheen.
- The side streets and sidewalks are the gray tile of four pads, not a flower,
  with a gutter down a lane's middle. Carrer del Mar and the square are a guess
  until there are photos.
- The shared bikes are the metropolitan ones, never the city's. Here they are
  AmbiGos (Santtu, 2026-12-25), and the terminal says so.
- By the sea: concrete benches with a timber seat, floodlight masts, date palms
  along the railway wall and concrete ping-pong tables (`ping_pong`).

`test_badalona.gd` holds the ground and the bikes to it.

## Nobody to meet yet

All nine dogs have a barri. Badalona has none until there is a tenth or one
moves; `tests/scenario/test_meeting_dogs.gd` names it as waiting.

## Tests

- `tests/unit/test_badalona.gd`: the walks load, the map audits clean, the
  string waits for somebody, knocks once, is a save when they are held back
  and is hung again; the train takes its own length to pass and runs there and
  back; the view follows the sim.
- `tests/unit/test_way_round.gd`: a human pulled round a wall
  (`docs/specs/human-autopilot.md`).
- `tests/unit/test_collider_audit.gd` builds every new kind in every style.
- The mission bots play the walks and the Llista.
- Drive `tools/drives/badalona.json`.

## For the feel play

- Do you see the firecrackers in time, the first time? Is one crack fair?
- Is holding them back or running them through the more natural answer?
- Is the walk out on the pier worth its length?
- Is a train every 34 s too seldom to wait for?
