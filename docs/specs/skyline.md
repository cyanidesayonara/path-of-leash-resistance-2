# Spec: the skyline

Status: built (backlog 49, decision 27: landmarks are never stacked
primitives again). The art direction is `docs/ART_DIRECTION.md`.

## What it is

Four landmarks stand outside every layout's `world_bounds`, so a player
always knows which way they face: Tibidabo and the Collserola ridge to the
north-west, the Sagrada Familia and Torre Glories to the east, Montjuic
and the sea to the south. `SkylineLandmarks` (`view/skyline_landmarks.gd`)
places them from the layout's bounds and turns each to face the barri's
centre; small plazas pull them closer and scale them down.

On the coast at Badalona (`coast` in the style) the city is down the shore:
the Three Chimneys nearest, Torre Glories and the Sagrada Familia behind them
and Montjuic past the water to the south-west, Collserola inland. Sant Adrià
has the same view without the chimneys, which stand there.

On a train ride out of town (`excursion`) there are only low hills inland
(`docs/specs/sitges.md`, `docs/specs/tarragona.md`).

On a mountaintop (`hilltop` in the barri's style) `Hilltop` lays wooded slopes
and a city far below instead. The church, the needle and the wheel then stand
next door, without their ridges, and the other three are small in the city
(`docs/specs/tibidabo.md`).

## How they are drawn

Each landmark is one mesh, built by `SkylineShapes` (`view/skyline_shapes.gd`)
from parts:

- flat silhouettes extruded to a depth: ridges, the nave, castle walls,
  the crane, the Ferris wheel;
- lathes for round things: Gaudi's parabolic spires with their crowned
  finials, the Tower of Jesus, Torre Glories, the Torre de Collserola.

One material each, `view/shaders/skyline_backdrop.gdshader`: unshaded, so
the far city reads as a painted layer behind play, but shaded towards the
scene's sun (`Look.to_sun`, updated as K swings the light), with aerial
haze in the sky's horizon colour that thickens towards a landmark's foot.
A tag on every part picks its tone, a pattern (spire openings, stone
courses, windows, woods, louvres), extra haze for parts set further back,
and one of three colours. No landmark casts a shadow.

What each shows:

- Sagrada Familia: the Nativity spires in darker old stone, the Passion
  spires paler, two Evangelists and the Tower of Jesus with its cross
  above them all, and a tower crane reaching over the towers.
- Tibidabo: two ridges, the far one hazier; the Sagrat Cor on the summit
  with Christ on its tower; the Torre de Collserola's needle; the
  amusement park's wheel.
- Montjuic: a long slope from the west, the castle's walls and keep on the
  summit, the cliff to the port, the Palau Nacional's dome on the slope,
  Calatrava's leaning telecommunications needle with its ring, the sea.
- Torre Glories: the bullet, louvred, a red band under blue-grey.

## Tests and proof

- `tests/unit/test_skyline_landmarks.gd`: four groups outside the bounds,
  close enough to see on a small plaza, and every silhouette triangulates
  (a part that does not is dropped, so it would otherwise vanish quietly).
- Drive `tools/drives/skyline.json`: each landmark over Gracia's roofs by
  day and at golden hour, and the overview.

## Budget

Measured 2026-12-14, the Sagrada view over Gracia, GPU mean / p95, against
main on the same machine: RTX 3500 at 1600x900 2.65 / 4.95 ms (main
3.34 / 4.54 ms); integrated GPU at 1280x800 18.06 / 19.28 ms (main 18.01 /
19.01 ms). Eleven draw calls fewer than the primitives.

## Not done yet

- Palau Nacional and the castle are small at Gracia's distance; they read
  as a dome and walls, not as buildings.
- Torre Glories' skin is two bands, not its gradient of coloured louvres.
