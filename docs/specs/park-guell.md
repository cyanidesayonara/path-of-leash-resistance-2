# Spec: Park Güell

Status: grown to 242 x 240 m, 2026-12-26 (decision 55), awaiting his look and
a feel play. Rebuilt 2026-12-24 (backlog 76). The sixth
barri. It was an open field of sauló with a few props; it is now the park's
own climb, laid out by `tools/gen_park_guell.py`.

## What it must do

1. **Four levels, walked up and down.** From the south: the gate court
   between its two lodges, the hall of columns, the Plaça de la Natura on the
   hall's roof, the upper garden under the viaduct. Stairs join them, no
   step higher than `Collide.STEP_UP`.
2. **The square stands on the hall.** Its paving is a `deck`
   (`docs/specs/layout.md`, Floors over floors): people, dogs and the leash go
   under it as well as over it.
3. **The mosaic bench** winds along the square's front edge in one unbroken
   line. It is a barrier, so nobody falls off behind it, and it is drawn by
   `world/guell_furniture.gd` with the broken tile shader.
4. **The dragon** sits between the two flights of the stairs, in reach of a
   nose from the foot of them. Once the barri is stamped he is a boss up in
   the hall, and his plinth is empty meanwhile (`docs/specs/bosses.md`).
5. **Broken tile is a shader** (`world/shaders/broken_tiles.gdshader`), no
   picture, so it adds next to nothing to the download.
6. **Nothing here is a copy of a real drawing or photo.** The place is named,
   its shapes are ours.

## The map

242 x 240 m, climbing 12.5 m from the street to the wood. The first 160 x 150 m,
in the middle, are where they were: the gate, the dragon, the hall, the square
and the garden over it, with the first two walks, the Llista and El Drac's bout.
New round them, where the real park has them or near it:

| Where | What |
|---|---|
| North, over the garden | the viaduct: a road on two rows of leaning columns, to walk under and over, with stairs at both ends |
| Behind it | the path of stone balls, Casa Trias, and a wood |
| West, high | the hill of the three crosses, two terraces of rough stone |
| West, low | the Àustria gardens, in bloom all year because we like them so |
| East, low | the washerwoman's porch, a wave of stone on leaning columns; Casa Larrard, the school |
| East | a second long stair from the low garden to the high one |
| South | the street outside the gate, with its houses |

The third walk, *Volta pels Viaductes*, goes under the porch, up the long stair,
over the viaduct and home through the square: 535 m.

The lodges are `world/guell_lodges.gd`, the hedges, borders and agaves
`world/garden_furniture.gd`, the viaduct, the porch, the balls and the crosses
`world/guell_upper.gd`. Terrace walls show from any distance (`SIGHTS` in
`greybox_builder.gd`): from above they are what says that the park climbs.

## Tests

- `tests/unit/test_park_guell.gd`: the layout and its routes audit clean, a
  walk goes under the square and over it.
- `tests/unit/test_rope_height.gd` and `test_way_round.gd`: a leash and a
  human under a deck.
- The bots play its three walks and its Llista to the end
  (`tools/mission_bots.gd`).
