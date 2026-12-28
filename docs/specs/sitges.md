# Spec: Sitges

Status: built, awaiting its feel play, 2026-12-25 (decisions 12, 43 and 48).
The twelfth barri and the first train ride out of town: a white town, a palm
promenade and a church on a rock in the sea, after PoLR 1's walk 39.

## What comes from PoLR 1

| PoLR 1 | Here |
|---|---|
| A wave over the seawall: spray first, then the wash | `sim/wave_sim.gd`, the goal kind `wave` |
| The promenade, the church, the xiringuito | the map |
| Flying napkins, the bell of Sant Bartomeu, the plate off the bar | not yet |

## The buildings

From photos, in `world/sitges_town.gd`:

- **The church** of Sant Bartomeu i Santa Tecla: a plain ochre front whose top
  is a wave with stone balls on it, a round window deep in its rings, a small
  white doorway. On its left a square clock tower with a bell in an iron cage;
  on its right the tall eight-sided bell tower, its open belfry, balustrade and
  dome. Chapels with a tiled roof down both sides.
- **The white palace** in the quiet corner behind it: rough white walls, windows
  of two and three lights out of older houses, a walk under
  the upper floor on seven old columns, each good for a leash (the kind
  `old_column`), beams painted red and blue, a tower with teeth.
- **The town** is low and white with blue shutters, blue plinths, awnings and
  pots of flowers (`data/styles/sitges.json`).
- **The rock** is walled all round and stands 5.4 m over the promenade. Below
  it are breakwaters of tipped blocks (the kind `breakwater`).

## What it must do

1. **The wave runs by the clock.** Anchors `wave_wall` and `wave_reach` are two
   corners of the ground it washes. It is calm for 6.4 s, heaps up for 1.6 s,
   washes for 1.3 s and runs back for 1.1 s, whoever comes. It depends on the
   tick alone.
2. **The warning is heard and seen**: a roar that rises, spray jumping the wall,
   the sea standing up behind it, a chalk line round the ground it will take.
3. **A human in the wash** is soaked, stumbles 2.6 m inland and the phone takes
   one crack, one a wave at most. The water that runs back does no harm. **A dog
   in it** drips for 9 s, and that is all.
4. **There is time to cross** at a walk, if they start with the calm. There is
   also a dry side along the houses.
5. **The goal `wave`**: `count` waves (default 1) broken with a human within 3 m
   of the ground and nobody human in the wash. Holding them back, hurrying them
   through and pulling them to the dry side all count.
6. **No city on the horizon**: `excursion` in the style leaves low hills and
   nothing of Barcelona (`docs/specs/skyline.md`).
7. **Three walks and a Llista**: The Church on the Rock, Down to the Sea and El
   Carrer Blanc. The R2 opens it from the Passeig de Gràcia.

## The map

240 x 168 m, open to the south. From west to east: the white lane between two
rows of houses, the promenade with the Fragata beach below it; the bend, where
there is no beach and the sea stands against the wall; the stairs; the rock with
the church, the quiet corner to its north and the bulwark with its cannons to
its south; stairs down to the little beach of Sant Sebastià.

The land ends at the seawall (`sea_water_cove`, `Coast.land`), further up than
the sand does, so there is water on three sides of the rock.

## Underfoot

The play camera looks down, so most of what a player sees here is ground: a
wave pattern down the promenade with the bars' terraces beside it, square
stone before the church with flower beds, two pines and a fruit stall, setts
in the quiet corner, raked earth with palms and hedges on the bulwark, and
three painters' easels (`easel`) looking at the view. All of it stands clear of the walks'
lines. A low wall over the sand was tried and taken out: it held the leash.

## Nobody to meet yet

All nine dogs have a barri (`docs/BACKLOG.md` item 75).

## Tests

- `tests/unit/test_sitges.gd`: the walks load, the map audits clean, the church
  stands over everything, the wave's round, what a soaking does, what counts as
  a save, that the view shows the warning and the water.
- `tests/unit/test_collider_audit.gd` builds every new kind in every style.
- The mission bots play the three walks and the Llista.
- Drive `tools/drives/sitges.json`.

## For the feel play

- Do you know the wave is coming before it is there?
- Is it fun to be the one who goes in?
- Is the climb to the church worth it when you get there?
