# Spec: street life

Status: built, 2026-12-25, awaiting his look. Santtu: "Many of the levels look
very barren. Like we need stuff on the ground, more people around, more
hustle and bustle."

## What it is

A street somebody lives on has things against its walls, people who are not
going anywhere, and something underfoot. All three are filled in by rule, the
same each time, in every barri.

## Against the walls

`tools/street_life.py` runs last in every barri's generator (`dress`), so what
was placed by hand always wins. It takes each house front near a walk and
stands things with their back to it: crates, bags put out too early, mopeds,
bicycles, a menu board, gas bottles, pots, a greengrocer's stand, postcards,
and in the old town a sofa nobody wanted. What a barri has more of is its bag
in `BARRIS`: the old town, the seaside, the sights, the works. Models are in
`world/street_life.gd`, five versions each, picked by id.

Where nothing goes: within 2 m of any walk's line, 1 m of where passersby and
traffic go, 1.4 m of anything a mission names, 0.75 m of another thing (a
narrower gap wedges a human), on or beside a stair, on a carriageway.
Nor in a passage: 2 m stay free in front of everything, after bin bags and
crates closed both ends of the one behind Sant Adrià's painted wall. A pot is
too low to be a post: one a human was pinned beside broke a phone in 5 s.

They are ordinary solids: the leash slides on a crate and snags on a moped,
the sweeper throws what is `plowable`, a dog can sniff most of it.

## People who stay

Benches and cafe chairs get sitters; twos and threes stand talking where there
is room beside a walk; a few wait alone (`people.md`, Standing about).

## Passing through

Santtu, 2027-01-01: "Everything still looks very barren and empty to me."
`tools/passing.py` runs last of all. It lays the free ground of a barri out in
rows, finds the long straight lanes in them and sends somebody round each: up
one side and down the other. Lanes by a walk are twice as likely. Nobody's lane
meets a thing, a wall, a rug at Els Encants or the line of a walk except across
it, and no wheel goes on sand or a court. How many, and what they ride, is a
row for each barri (`BARRIS`).

Strollers (`crowd_pass_*`, `CrowdSim`): one every 18 m of a loop, each at a
pace of their own, one in three with company beside them.

Riders (`crowd_ride_<kind>_*`, `RiderSim`): bicycles, electric scooters,
skaters and joggers, one to a loop, slow round its ends. They are no hazard:
they brake for a dog, a human, a leash or a passerby in their way and wait. All
of them are bodies the leash catches.

What it costs, on the machine that builds this, for a frame at 60 FPS in
Gràcia: 220 people where there were 77, the sim 2.26 ms against 2.29, drawing
them 0.47 ms against 0.35, their shadows a third of the triangles. It is paid
for by `InView`, which leaves out whoever no camera sees, and by
`CrowdSim.AFAR`: a passerby's leash farther than 45 m from every dog only hangs
there.

Some of them go in company (`people.md`, Company).

## Sellers

Santtu, 2027-01-01: "there's like food carts and rugs on the ground, but there's no
sellers there. We should have those hawkers there and many different kinds of people."
`tools/sellers.py`, before those who pass are laid out:

- **Behind every stall, cart and kiosk** that is near a walk stands somebody, with a
  customer or two before them, and behind every second rug at Els Encants.
- **Blankets** (`manta`): bags, sunglasses, football shirts without a badge or fans in
  rows on a white sheet with a string at each corner, and whoever sells them.
- **A whistle** every minute or two, or when a dog barks within 7 m of one of them: whoever
  hears it, 26 m about, has the blanket over the shoulder in half a second and is only
  standing there. After 11 s or more it is laid out again, one by one (`BlanketSim`,
  `BlanketView`). Nobody comes after them, and there is nothing to sniff meanwhile.
- **A shell game** (`shell_game`): a cardboard box, three cups and a ring of people.
- **Beer and water** out of a cool box, up and down where the tourists are.

How many a barri has is `HAWKERS`. What they call out when a dog comes near is
`StreetCries`, in whatever gets a tourist's attention. Hawkers, blanket sellers and
tricksters are nearly all men and none of them is old (Santtu, 2027-01-01). Their faces
are as mixed as the rest of the street's: what somebody does shows in what they carry
and where they stand, never in the color of their skin.

## Cars

Decision 61, backlog 98. In the Eixample they drive: down Passeig de Gràcia and round into
Carrer d'Aragó, up it in two lanes, and straight along Aragó (`CarSim`, the `car` anchors of
`tools/gen_eixample.py`). They come in from the haze and go out into it, 70 m past the ends.

- **They are no hazard.** They brake for a dog, a human or anybody else in the road, and for
  one about to step into it. They stand as long as that takes. What breaks a phone is still
  the scooter and the van (`docs/specs/hazards.md`).
- **They are solid.** You walk round one that stands, and the leash goes round it. A car
  the leash touches stays where it is.
- **They give way** where the Passeig comes into Aragó, and never drive into each other.
- **Fewer at dawn**, as with everybody (What is on today).

Parked ones (`parked_car`) stand at the curbs of the Passeig, with a rank of taxis, and along
the streets of Santa Coloma, Sant Adrià and Poblenou (`tools/parked.py`): in a street and not
on a square, off the walks, away from a market, with room to walk between them and the houses.
The other barris' streets here are closed to cars, as most of them are in life.

One sculpt (`CarMesh`), a short and a long body and Barcelona's taxi, black with yellow doors,
in eight paints. The pale city's traffic has a car's outline where it had boxes.

Checked by `tests/unit/test_cars.gd`.

## What is on today

Santtu, 2027-01-01: "Maybe this is how we make every walk to the same barri a little bit
different", and "I want the streets to feel like they're actually crowded, at least at
some times of the day." `StreetDay` decides it as a walk starts, from its light, its
weather and the day (the world's seed, a new one for every walk that is played):

| When | Of what the layout has |
| --- | --- |
| dawn | 0.18 |
| day | 1 |
| cloudy | 0.85 |
| evening (`golden`) | 1.3 |
| night | 0.8 |
| a festival | 1.4 |
| rain | 0.12 of that |

and up to 15% either way from one day to the next. Parties and strollers are fewer or
more on the same loops, and so are those who stand about and sit. Whoever walks a dog
goes out whatever the day is like, and somebody minds every stall. At dawn and in the
rain nobody has anything laid out: the blankets and the shell game are not there.

**Giants and castellers** come out for a festival, for a goal that needs them, and on one
fine day in six, never in the rain.

**A boss has the square to himself:** nobody strolls or rides through while one is about,
and every dog can beat every boss (`tests/scenario/test_*_dogs.gd`). Who lives there stays
to look.

## Underfoot

`world/ground_bits.gd` paints manhole covers, drains, stains, gum and the odd
flyer on paved ground; pebbles, twigs and the prints of shoes and paws on
sand; daisies on lawns, with grass that stands up; and leaves round every
tree that sheds. Stains, gum and
paper grow with the barri's `grime`. Quads a hair
over the paving, nothing to trip on, not in the sim.

The foot of every wall is dirty, a dog has been at some of them, people who waited left
cigarette ends, pigeons sat over some spots and here and there a pipe was dug up and
the hole filled with mortar. All of it grows with `grime` but the covers and drains.
No chalk drawings (Santtu, 2027-01-01). `test_ground_life.gd`.

## Litter

Santtu, 2026-12-27: "empty paper cups and food containers on the ground,
wrappers and all kinds of throwaway stuff. As well as things to eat", as PoLR
1 had. Paper cups, food boxes, wrappers, cans, bags and pizza boxes
(`world/litter.gd`) are loose props (`layout.md`): the dog, the human and the
leash kick them about, and the sim never sees them. `street_life.py` drops
them after everything else (`_litter`), three in five near a bench, a table or
a bin, up to 19 for each 100 m of walks in the grimiest barri and 3 in a
spotless one (`filth`). No brands.

## Things to eat

A kebab, a croissant, a slice of pizza, churros, half a sandwich or croquettes,
as anchors of kind `snack` whose label is the food. A dog whose nose gets to one
eats it (`sim/snack_sim.gd`): no button, once, whoever comes first. It is a
SNACK in her pair's combo (`combos.md`), so it can keep a chain open. They lie
1.2 to 4.5 m off a walk's line: she has to pull for it. `view/snack_view.gd`
draws them half again their size, with a munch and crumbs.

## Neighbors

Every ten seconds or so somebody comes out on a balcony the camera sees the front
of, up to 24 m from the dog (`view/neighbors.gd`): to water the plants, which
drips on the street and leaves it wet a while, to shake a cloth out over it, or
to say hello to the dog. Then they go in again. One at a time, never above the
second floor, where nobody looks, and nobody in the rain. They are drawn only:
the sim does not know them. `tests/unit/test_neighbors.gd`.

## Surprises

Every quarter of a minute or so something small happens near the dog
(`view/surprises.gd`), one at a time and never the same twice running:

- **A football** rolls out ahead of her and off the walls. She sends it on by
  running into it, as often as she likes; left alone it is gone after a while.
- **Soap bubbles** come down from a balcony, drift her way and burst on her nose.
- **A paper plane** goes round over the street and lands.
- **A sheet** comes off its line. If she is under it, it lands on her, and for a
  few steps she wears it like a cape.
- **Swifts** come screaming down the street from behind her, round its bends.
  Summer only: in autumn they have left for Africa.

What needs a balcony starts on one the camera sees, ahead of her if there is one;
where a barri has none it is footballs and swifts. Nothing in the rain. Drawn only,
like the neighbors: a ball a sim knew would have to be in every replay, and nobody
scores with it. To see one: `--surprise=ball` (or `bubbles`, `plane`, `sheet`,
`swifts`), or a drive's `surprise` step. `tests/unit/test_surprises.gd`.

## Checks

`python tools/street_life.py` prints how full each barri is.
`tests/tools/test_street_life.py` keeps every barri above 10 things within
10 m of its longest walk for each 100 m of it and 3 people who stay, and
every thing clear of every walk, and the food within a leash of one.
`test_snacks.gd` eats it and checks the meshes. `test_street_life.gd` checks each kind's mesh
fills its collider. The bots walk every walk with all of it there.

## Not done

A human who says no, or food that costs patience (PoLR 1's Blai, "leave it");
pigeons and gulls that get there first; what Millie smells of it from afar.
Coats and awnings in the wind; market days; people who go in and out of
doors.
