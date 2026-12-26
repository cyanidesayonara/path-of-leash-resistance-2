# Spec: Sagrada Família

Status: rebuilt, awaiting its feel play, 2026-12-24 (backlog 76). The fifth
barri, laid out by `tools/gen_sagrada.py`. The church was one box in an empty
square; now it is a building, with the city round it.

## What it must do

1. **The church is sculpted** (`world/basilica.gd`), in three parcels: the
   crossing, the apse and the nave. The Nativity faces west over Gaudí's pond,
   heavy with carved stone; the Passion faces east, a bare porch on leaning
   bones; the Glory front faces south, unfinished, its towers under nets.
   Pointed windows of colored glass, fruit on the pinnacles, pierced towers
   and the crane.
2. **It is one mesh a parcel**, made by code, with its patterns in shaders
   (`temple_stone`, `broken_tiles`): nothing to download.
3. **The collider is the parcel.** Nothing a body can reach sticks out past it
   (`world/layout_audit.gd`); what leans out does so overhead.
4. **A street on each of its four sides**, paved with kerbs and lined with
   plane trees, and Eixample blocks beyond them.
5. **A park either side** with a pond in a low rim, lawns, hedges and seats.
6. **It is not twice in the picture**: no sight stands beyond a barri in
   the city (`docs/specs/skyline.md`).
7. **Lighter dust than before** (`haze_density`), so the towers read from
   the street.

## The map

220 x 178 m, open to the south. The south is Mallorca, the north Provença, the
west Marina and the east Sardenya.

## Tests

- `tests/unit/test_sagrada.gd`: the layout and its routes audit clean.
- `tests/unit/test_landmarks_dressing.gd`: three parts, the towers over the
  crossing the tallest.
- The bots play its three walks and its Llista to the end.
