# Spec: Tarragona

Status: built, awaiting its feel play, 2026-12-25 (decisions 43 and 48).
The thirteenth barri, one more train ride down the coast: golden Roman stone,
a promenade on the edge of a cliff and a cathedral whose front nobody finished,
after PoLR 1's walk 47.

## What comes from PoLR 1

| PoLR 1 | Here |
|---|---|
| The castell crowd: the pinya closes round whoever is in the way | `sim/pinya_sim.gd`, the goal kind `castell` |
| The Rambla, the amphitheatre, the cathedral | the map |
| Touching iron on the Balcó for luck | goals at the railing |

## The buildings

- **The cathedral** (`world/tarraco_town.gd`): a wide golden front between two
  stepped buttresses with spires and saints, a pointed door of five arches under
  a steep gable, a great rose window, and over it the top the masons left
  jagged. Round Romanesque doors with small roses at both sides, an eight-sided
  lantern, a square bell tower that turns eight-sided on its way up.
- **The arcade** of the Carrer Merceria: houses over six pointed arches, shops
  in the shade behind them. Its piers (the kind `gothic_pier`) are good for a
  leash.
- **The amphitheatre** (`world/tarraco_arena.gd`): an oval of stone seats cut
  down the slope to the sand, whole on the land side, fallen low toward the sea
  so you see the water from it. Two ways in through the seats. In the sand lie
  the low walls of Santa Maria del Miracle, a church shaped like a cross.
- **The Roman wall** (the kind `roman_wall`): giant boulders below, Roman blocks
  above, a tower at its end.
- **The Balcó**: a long iron railing (`iron_rail`) over a cliff (`sea_cliff`),
  the admiral at its head.
- **The Rambla Nova**: plane trees, a walk down the middle, the bronze
  castellers (`world/tarraco_furniture.gd`).

## What it must do

1. **The colla keeps its own time.** The anchor `pinya_0` is the tower's foot.
   They stand about for 8 s, the gralla calls for 2 s, they run in for 1.5 s, the
   tower goes up in 3.6 s, stands 1.8 s, comes down in 2.2 s and they stroll off in
   1.9 s, whoever is there. It depends on the tick alone.
2. **The warning is heard and seen**: a gralla over a drum roll, every head
   turning to the middle, a chalk ring round the ground they will run in over.
3. **A human on that ground when they run in** is swept up and handed out over
   the edge, and the phone takes one crack, one a round at most. A human who walks
   into the standing pinya gets the same. **A dog among all those legs** comes out in
   the colla's spotted kerchief, and wears it for 24 s. One who tears through them
   makes the tower sway. It never falls.
4. **There is time to cross** at a walk, if they start when the colla rests.
5. **The goal `castell`**: `count` times (default 1) a human came on to the
   colla's square at one side, left it at another and was not swept up between:
   hurried through, held back until the tower stands and the lane beside it is
   free, or pulled round under the arcade.
6. **No city on the horizon**: `excursion` in the style.
7. **Three walks and a Llista**: The Way to the Arena, Touch Iron for Luck and La Porta
   dels Gladiadors. The R16 opens it from Sitges.

## The map

240 x 170 m, open to the south, on three levels. The Rambla comes down from the
north-west to the Balcó, 4.8 m over the beach. Behind the Roman wall, 4.5 m
higher, is the upper town: the arcaded lane, the square where the colla
rehearses, twelve steps up to the cathedral, gardens with cypresses. Below by
the water are the beach, the amphitheatre and the seawall.

Four flights join the levels, each along z: up through the wall in the west,
down through it in the east, from the Balcó to the beach, from the rim to the
arena's east gate.

## Nobody to meet yet

All nine dogs have a barri (`docs/BACKLOG.md` item 75).

## Tests

- `tests/unit/test_tarragona.gd`: the walks load, the map audits clean, the
  cathedral stands over everything, the colla's round, what being swept up does,
  what counts as a save, the kerchief, that the view shows the warning and the
  tower.
- `tests/unit/test_collider_audit.gd` builds every new kind in every style.
- The mission bots play the three walks and the Llista.
- Drive `tools/drives/tarragona.json`.

## For the feel play

- Do you know the pinya is closing before it does?
- Is it worth going in as the dog?
- Which would you tell a friend about: the Balcó, the cathedral or the arena?
