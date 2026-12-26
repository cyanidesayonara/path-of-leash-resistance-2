# Spec: Park Güell

Status: rebuilt, awaiting its feel play, 2026-12-24 (backlog 76). The sixth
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

160 x 150 m, open to the south. The lodges are `world/guell_lodges.gd`, the
hedges, borders and agaves `world/garden_furniture.gd`.

## Tests

- `tests/unit/test_park_guell.gd`: the layout and its routes audit clean, a
  walk goes under the square and over it.
- `tests/unit/test_rope_height.gd` and `test_way_round.gd`: a leash and a
  human under a deck.
- The bots play its three walks and its Llista to the end
  (`tools/mission_bots.gd`).
