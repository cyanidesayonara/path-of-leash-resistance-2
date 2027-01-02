# Spec: round a barri, and its name

Status: built. The far sights were backlog 49; Santtu had them taken out of the
city on 2026-12-26, floating and out of place as they were, and the plaster
city and the names put in instead (DECISIONS.md 54).

## The plaster city

A barri is the one painted piece of a plaster model. Past its last street the
city goes on in one pale tone (`view/pale_city.gd`), with a breath of color in
the roofs and trees, and is gone in the haze 230 m out, so a barri never stands
on nothing. After dark a window in four is lit.

- Its houses are not all boxes: six in ten have a pitched roof with its ridge
  along the street, one in eight in the Eixample, which is a district of
  terraces.
- It is the neighborhood, not any block of one: `data/around.json` gives each
  barri its blocks, streets, heights, parks and hill. The Eixample's corners are
  cut, the old town's streets are alleys, Santa Coloma climbs.
- It lies high or low as the place does (`relief` in `data/around.json`).
  Montjuïc drops from the mirador to the harbor in a cliff, its cemetery in white
  rows up the west half and its name down by the water. Tarragona stands on its
  rock, higher beside the barri than in it, where stairs set the height.
- What runs through a barri runs on: the Besòs, La Rambla, Passeig de Gràcia
  (`PaleCity.RUNS_ON`).
- Toward the sea there is only sea. West of the Barceloneta lies the harbor
  (`basin`, m), and the city goes on across it.
- Only the traffic moves: pale cars and a yellow taxi in five.
- It is drawn in a handful of draw calls, has no collision and casts no shadow.
  Nothing in it asks to be looked at.

## The name

Zoomed out (V), the barri's name stands in front of it on a plate, as a model
town has one on its base (`view/barri_sign.gd`). One plain color for each barri
(`data/around.json`, `sign`), cream letters raised off it and a thin line round
the edge, like an enamel street sign. The letters used to be fat, striped and
patterned with a dark block behind, and looked like "Microsoft Word art from the
turn of the millennium" (Santtu, 2026-12-27): no patterns, gradients or outlines
on a name.

- It must read first and be pretty second: cream on the plate keeps a contrast
  of 4.5 to 1 (a test).
- The plate comes up as the camera pulls back, then the letters out of it one
  after another, and houses that would stand in front of it sink.
- The font is cut by `tools/cut_letters.py`: the engine cannot fill an outline
  that crosses itself.

## Names of places

Santtu, 2027-01-01, on white signs on the houses and names in the paving: "more subtle,
more blended in, more like it looks in real life", "not the same in every area", and
"the HUD should do most of the work in terms of telling you where you are and where to
go". So the world has what the real town has, and the HUD says the rest
(`hud-wayfinding.md`).

- A street's and a square's name is on a small plaque (a capital is 10 cm) near the
  corner of the last house of each side, over the shops (`view/street_plaques.gd`).
- What it is made of is the barri's `plaque` (its style): `marble` in Barcelona, `carved`
  stone in the Gòtic and Tarragona, painted `tile` in Sitges, blue `enamel` in Badalona,
  Santa Coloma and Sant Adrià.
- It hangs on bare, flat wall: never over a window, a pipe or a balcony, and not at all
  where there is no such place. It is found on the finished house, and fades with it.
  `test_street_plaques.gd`.
- Nothing is written on the ground, and nothing floats in play. A sight has no sign.
- Zoomed out (V), plates like the barri's come up on poles over the roofs, one
  after another: red for squares, white for streets. The far ones are larger, so
  that all read the same from up there (floors in `docs/ART_DIRECTION.md`).
- Every barri has its names (anchors `plaza_*`, `street_*` and `place_*`). A sight
  ("La Boqueria") is named like a square, zoomed out only.
- No plate covers another (`view/pin_spots.gd`, a test): it goes up or down on its pole.
  The squares choose first, then the sights, then the streets, and one that finds no
  room stays down. A square's always comes up.
- What sort of place it is ("Carrer de") is half the size of what it is called.
  "L'" and "d'" stay with the name.

## Which way up

As Barcelona draws its maps: the sea at the bottom, Collserola at the top, the
Llobregat to the left and the Besòs to the right. The zoomed-out view always
looks that way, whichever way play was looking; where a level's own z does not
run so, `from` in `data/around.json` turns the view.

## Far sights

**In the city there are none.** They come back as the hero models of backlog 57
seen from afar, and only so:

1. at the sight's real bearing from that barri, and its real size for how far
   off it is;
2. only where one would really see it over the roofs from the street;
3. its foot behind the houses or in the haze from every camera the game has,
   the overview and the films included, never in the air;
4. never in a barri where it stands itself.

Beyond the city, what is next door and stands on ground of its own:

On a train ride out of town (`excursion`) there are 60 m of houses and low hills inland
(`docs/specs/sitges.md`, `docs/specs/tarragona.md`).

On a mountaintop (`hilltop` in the barri's style) `Hilltop` lays wooded slopes
and a city far below instead. The church, the needle and the wheel then stand
next door, without their ridges, and the other three are small in the city
(`docs/specs/tibidabo.md`).

From Collserola's valley the church stands on the ridge over the trees
(`docs/specs/collserola.md`).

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
- Tibidabo: the Sagrat Cor on the summit
  with Christ on its tower; the Torre de Collserola's needle; the
  amusement park's wheel.
- Montjuic: a long slope from the west, the castle's walls and keep on the
  summit, the cliff to the port, the Palau Nacional's dome on the slope,
  Calatrava's leaning telecommunications needle with its ring, the sea.
- Torre Glories: the bullet, louvred, a red band under blue-grey.

## Tests and proof

- `tests/unit/test_skyline_landmarks.gd`: no layout has a sight beyond it but
  the four that should, each outside the bounds and every silhouette whole (a
  part that does not triangulate is dropped, so it would otherwise vanish
  quietly). Every barri has its name, on the camera's side; no house of the
  plaster city stands in a barri, the river or the sea.
- Drive `tools/drives/tibidabo.json`: the church reads from the overview.
