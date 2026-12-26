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

## Underfoot

`world/ground_bits.gd` paints manhole covers, drains, stains, gum and the odd
flyer on paved ground; pebbles, twigs and the prints of shoes and paws on
sand; daisies on lawns, with grass that stands up; and leaves round every
tree that sheds. Quads a hair
over the paving, nothing to trip on, not in the sim.

## Checks

`python tools/street_life.py` prints how full each barri is.
`tests/tools/test_street_life.py` keeps every barri above 10 things within
10 m of its longest walk for each 100 m of it and 3 people who stay, and
every thing clear of every walk. `test_street_life.gd` checks each kind's mesh
fills its collider. The bots walk every walk with all of it there.

## Not done

Coats and awnings in the wind; market days; people who go in and out of
doors.
