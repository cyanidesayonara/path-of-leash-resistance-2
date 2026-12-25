# Spec: Montjuïc

Status: rebuilt, awaiting its feel play, 2026-12-24 (backlog 76). The seventh
barri, laid out by `tools/gen_montjuic.py`.

## What it must do

1. **Two levels.** The gardens lie low; the castle stands on a terrace
   sixteen steps up, behind a balustrade, with four flights to it.
2. **The Font Màgica is the middle.** A basin with jets, four great columns
   behind it and a cascade falling between the two inner flights. The water is
   a shader and stops nobody but by its rim.
3. **Hedged gardens** either side, with paths wide enough for a pair and
   their leash, borders in flower, palms and agaves.
4. **The castle walk** has cannons, umbrella pines and seats, and looks down
   over everything else.
5. **The mirador** runs the whole south side behind a balustrade, with café
   tables, and pines on the slope below it.
6. **Two palaces** close the gardens to the west and the east.

## The map

190 x 150 m, open to the south. Hedges, borders, cannons, columns and water
are `world/garden_furniture.gd`.

## Tests

- `tests/unit/test_montjuic.gd`: the layout and its routes audit clean, its
  walks load.
- `tests/unit/test_pigeon_layout.gd`: no flock on the human's route.
- The bots play its three walks and its Llista to the end.
