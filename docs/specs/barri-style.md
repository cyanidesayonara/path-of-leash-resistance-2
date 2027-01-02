# Spec: barri styles

Status: built (look-first pass, decision 27). The art direction is
`docs/ART_DIRECTION.md`; this is how one barri's look is told apart from
another's without code per barri.

## What it is

A style is a JSON file in `data/styles/<id>.json`, read by `BarriStyle`
(`world/barri_style.gd`). A layout names its style in its manifest
(`"style": "gotic"`); a layout without one is drawn as Gracia. The sim never
reads it. Every number below is a style field; `test_barri_style.gd` reads
every style file and reports every mistake in one.

| Field | What it sets |
|---|---|
| `walls`, `shutters`, `plinth` | facade colours; a building's id picks its wall and shutter colours |
| `bay_width` | the facade rhythm in metres (Gracia 3.2, the Gotic 2.4: narrower, taller-looking) |
| `ground_floor` | `shopfront` (glass, frame, painted sign band) or `arcade` (round arches) |
| `roll_shutters` | the share of street-level bays behind a metal roll shutter, most of them tagged |
| `grime` | wear, 0 to 1: splash dirt at the foot of walls, rain streaks, soot under slabs, sun-faded roofs; on the ground stains, gum, cracked and swapped tiles, grit in the seams |
| `flaking` | how much render has fallen off to the brick |
| `ground`, `ground_color`, `sidewalk_color` | the barri's own paving and its two shades; any kind under Ground below |
| `places` | what single streets and squares are paved with, by their id in the layout (Ground, below) |
| `balconies`, `balcony_depth` | the share of upper-floor bays with a real balcony, and how far it sticks out |
| `plants`, `laundry`, `ac_units` | the share of bays with pot plants, washing on the railing, an air-conditioning unit |
| `houses` | how the barri builds (Houses, below); without it a building is drawn as its one box |
| `coast` | optional: the land ends at a beach and a sea lower than the streets (`docs/specs/badalona.md`) |
| `hilltop` | optional: on a mountaintop, slopes and the city below in place of the tabletop (`docs/specs/tibidabo.md`) |
| `woods` | optional: in a forest, wooded slopes behind in place of the tabletop, paths where the walks go and ferns between them (`docs/specs/collserola.md`) |
| `leaf_color` | the plane trees' leaves (Gracia a fresh green, the Gotic dustier) |
| `tree` | the street tree: `plane`, `palm`, `oak` (a holm oak: a round dark crown) or `pine` (an umbrella pine: bare trunk, two limbs, a flat dark crown; `world/barri_trees.gd`). A tree whose id starts with `palm_`, or whose variant names a tree, keeps its own |
| `tree_pit` | `grate` (a square iron grate) or `curb` (a stone curb round bare soil) or `none` |
| `lamp` | `column` (a slim steel column with an arm and a flat head) `lantern` (a black cast-iron post with a glass lantern) or `mast` (a seafront's bare pole with four floodlights). A lamppost whose variant names one keeps its own |
| `bench` | `romantic` (wooden slats on cast-iron sides) `stone` (a worn sandstone slab on two blocks) or `block` (a concrete block with a timber seat let into it) |
| `bikes` | whose stand in the docks (`world/bike_docks.gd`): `city` (Barcelona's shared red ones on a rail), `metro` (the towns round it: red with a blue basket and a blue shell over the back wheel, on round posts with blue caps, the terminal lettered AmbiGos) or `rack` (the neighbors' own on hoops, where nobody runs a share) |
| `wall_lanterns` | the share of street-level bays with an iron lantern on a bracket over the arcade |

### Shop windows

A bay whose roll shutter is up has a shop behind it (`shop_window` in
`catalan_facade.gdshader`): one of six, by the bay's number, with a glass door
on the right. All of it is painted by the shader, so it costs no geometry and
no download; past about 25 m the goods fade to their mean color.

## Ground

`Paving` (`world/paving.gd`) is what a piece of ground is paved with, and
`GroundMesh` (`world/ground_mesh.gd`) lays it. What the real places have is
in `docs/research/2026-12-23-paving.md`. A place is a `ground`, a `color`, for
some an `other` color, and `strips` from the outside in, each with a `width`
in metres, a ground of its own and an `at`: `sides` (both long sides),
`ends`, `round`, `low` or `high` (one long side, by its coordinate) or
`middle`. A place not named has the barri's `ground`.

| Ground | What it is |
|---|---|
| `panot`, `panot_rings`, `panot_small_rings`, `panot_squares` | the sidewalk tiles, `panot_paving.gdshader` |
| `stone`, `granite`, `square`, `setts`, `concrete`, `kerb`, `timber` | pieces in courses, `cut_stone.gdshader`: long mixed slabs, a shared street's granite, a grid, small blocks, big poured slabs, an edge or gutter, boards. `piece` and `piece_deep` (m) give a place its own size of slab |
| `litter` | a forest floor, `forest_floor.gdshader`: fallen leaves in `color`, moss in `other` |
| `slabs` | the Gotic's worn sandstone, `stone_slabs.gdshader` |
| `waves` | the Rambla's, `wave_paving.gdshader` |
| `saulo` | packed granite sand, `saulo_ground.gdshader` |
| `lattice` | small red blocks with lines of cream ones crossing on the slant, the garden at Pep Ventura, `lattice_paving.gdshader` |
| `yard` | cracked concrete with moss in it, `cracked_yard.gdshader`; `WildWeeds` grows grass and rubble on it |
| `hex` | Gaudi's hexagon, `hex_paving.gdshader`; for the Passeig de Gracia only, which no layout has yet |

Nothing is drawn or laid in a pattern that the real place does not have (Santtu,
2027-01-01: the patterns in Gràcia's squares "wouldn't be there in real life"). A square
is told by its paving, its street art and what stands on it.

**Wear.** Every paving and the asphalt go through one function
(`world/shaders/worn.gdshaderinc`): cleaner and dirtier stretches, dark patches, spills
and specks, over joints and edges, as strong as the barri's `grime`. It costs no
draw calls. What lies on top of it, and the dirt along the foot of every wall, is
`world/ground_bits.gd` (`street-life.md`, Underfoot). On an upright edge the paving runs
on down the face (`unfolded.gdshaderinc`).

Rules, each checked by `test_paving.gd`:

- A square is not paved in panot; a sidewalk round it may be.
- A barri has one panot, so no two designs meet.
- Where two pieces of ground overlap, the one the layout names first is drawn
  and the other is cut away: every spot is drawn once.

## Houses

**Corners.** No street corner is a knife edge (Santtu, 2026-12-27: "drawn with
a razor"): it is rounded by 0.6 m, wall, stone courses and parapet with it
(`HouseCorner`). The cornice turns with it too (`FacadeDetails`,
`test_mouldings.gd`). The collider keeps its square corner, so a leash round it is
drawn 0.25 m off the wall. `towers` is the chance that a corner carries a round
tower under a glazed dome, over everybody's head.

**Street art.** `street_art`, 0 to 1, is how much of a barri somebody has
painted: roll shutters, small tags and stickers on the stone between shops
(both in the facade shader), and end walls with a mural and a piece at its foot
(`world/wall_art.gd`), which have no windows then. Ten murals and 36 small
pictures, all Santtu's own from his portfolio walk (`docs/ASSETS.md`), about
this game's own world: no real artist, crew or brand. The two that say BDN
stayed behind.

**Roll shutters.** One in three is painted, in the barri's shutter color, brown or cream;
the rest are bare metal. Each has an age of its own that grows with the barri's `grime`: it
rusts at the foot and under the box, and is streaked and scuffed (`catalan_facade.gdshader`).

**Bills.** Beside the piece at the foot of a painted end wall hang rows of two bills, torn
here and there, and up to six lampposts in ten have one to three at nose to eye height, the
more the more `street_art` a barri has (`StreetBills`). Lost dogs, rooms to let with strips to
tear off, a concert, neighbors who want to sleep: twelve of them, printed by `tools/bills.py`.
All are made up, with no name, number or date, and say what they say in Catalan or Spanish
whatever the game's language, as the shops' signs do. Those on walls cost no draw call; those
on a post are drawn from 32 m.

**Shop names.** The sign over a shop names what is in its window. The names are
ours, all made up (`data/shop_names.json`); `python tools/shop_signs.py` letters
them into one sheet the facade shader reads, so they cost no draw call.

**At the end of a front** a bay is cut short, mostly by a round corner. The wall
there says how much of it is lost (`HouseMesh.LOST`), and the shader makes the
shop narrower, or leaves plain wall where under 0.45 of a bay is left.

**Trade signs.** About one shop in three hangs a sign from an arm under the
course, with its trade painted on both faces by the facade shader
(`trade_mark`): the same trade as its window and its name.

A building in a layout is one box, 30 to 80 m long. `Houses`
(`world/houses.gd`) says which houses stand there and `HouseMesh`
(`world/house_mesh.gd`) draws them as one mesh in one material, so it costs no
draw call more than the box did. The box stays the collider, the rope's
obstacle and what the camera fades: the sim never knows (decision 46).

A slim building is a row. One 26 m or more across both ways is a ring of four
rows, 10 m deep, round a courtyard, as the city's blocks are. A house's number
in its building decides its width, height, colour and roof, so they are the
same every time.

| Field of `houses` | What it sets |
|---|---|
| `narrowest`, `widest` | a house's width, m, rounded to whole bays |
| `under`, `over` | storeys a house may stand below and above its box |
| `storey` | m |
| `pattern` | the facade: `balconies`, `flats` (brick, wide windows, roller blinds), `quarts` (one tall window a bay, folded shutters), `stone` (ashlar, small deep windows), `eixample` (sgraffito, carved heads, pilasters), `palace` (a round arch a bay) |
| `balcony` | `iron` railings, or `solid`: walled in below the rail |
| `tiled`, `attic` | the share of houses with a pitched roof, and with a top storey set back; the rest have a flat roof with a parapet |
| `awnings`, `awning_colors` | the share of balconies with one pulled out |
| `clutter` | how much stands on the flat roofs: stairheads, tanks, aerials |
| `cornice` | a stone cornice and a string course |
| `landmarks` | buildings that are one thing, by id: `church`, `fort`, `works` or `palace`. No balconies, nothing hung out |

**Kinds.** A real street is a mix. `kinds` names some (`world/house_kind.gd`), each
of the fields above it wants different, and more: how many floors it has
(`floors`), how wide its plot is, its balconies' reach, glazed bay windows, a ceramic
frieze and which `crowns` its front may end in (a gable, an arch, a bell, a wave,
steps). `streets` says how often each kind stands in a row, by the row
(`bad_w1 south`), by the building or for the rest (`""`), and `one_off` puts one
house where only one stands. Without them a barri builds one way.
`test_house_kinds.gd` checks that every name is a real street and every kind stands
somewhere. Only Badalona has them so far.

| Barri | Told by |
|---|---|
| Santa Coloma | brick flats up a hill, walled balconies, green awnings, aerials |
| Barceloneta | the narrowest houses, low storeys, blue shutters, washing |
| Eixample | wide, tall, one height, sgraffito, attics |
| Gòtic | dark ashlar, blind bays, half the roofs tiled |
| Gràcia | mixed low pastel houses with green blinds |
| Badalona | a mix: low painted houses with shaped crowns, modernista fronts with tiles and glazed bays, brick and pale flats between them |
| Sant Adrià | three giant concrete silos with chimneys, a hall of broken windows, graffiti |
| Sagrada Família | cream flats with awnings round the church |
| Montjuïc | the fort: blocks, slits, battlements |
| Park Güell | rubble lodges under tiled roofs |
| Tibidabo | painted funfair halls with great arched windows |

Checked by `test_houses.gd`: no two barris build alike; rows fill their
building with whole bays and no two neighbours in one colour; houses keep to
their ground plan; and what a building hides (its occluder) is no higher than
its lowest roof. Nothing hangs lower than 2.6 m over a hill's streets.

**Windows and doors.** A `church` or a `works` has whole rows of windows that fit
under its eaves: the mesh tells the shader how high each wall is (`HouseMesh._row`).
A sculpted building (`port_town.gd`, `raval_town.gd`, `seafront_town.gd`,
`sitges_town.gd`, `guell_lodges.gd`, `basilica.gd`) takes its windows and doors from
`world/openings.gd`: glass behind bars, and doors with two leaves, never a dark hole.
Old stone is `ToyMesh.stone`, cut in courses. Checked by `test_openings.gd`.

### Inside the blocks

A block wide enough to be a ring of houses has a yard inside, a storey up over the
shops (`world/yards.gd`): plots of about 6.4 by 9 m behind low walls, half of them
gardens with trees, the rest workshops under tiled roofs, terraces with skylights
and washing lines. It is for the picture from above (V, the films, the
postcards). `test_yards.gd` keeps it inside its houses and under their roofs.

## Facade details

`FacadeDetails` (`world/facade_details.gd`) lays the balconies, plants,
laundry and AC units on the facade shader's bays, which are anchored to the
world grid, so a balcony stands in front of a balcony door. Rules:

- One MultiMesh per kind per building, under the building's node: the
  camera fade (`OcclusionFader`) fades everything under a faded solid, so
  nothing is left floating when a building is cut away.
- Nothing below the first storey and nothing on a party wall (another
  building within 0.6 m of the wall). None of it is a solid: all of it is
  out of reach of bodies and the rope.
- Pots, plants and laundry cast no shadows; every detail culls at 160 m.
- Laundry sways (`world/shaders/laundry_sway.gdshader`), each piece out of
  step with the next (ART_DIRECTION.md, Everything subtly alive).

## Street furniture

`StreetFurniture` (`world/street_furniture.gd`) draws the furniture in the
barri's style. Rules:

- A bench, bin, recycling container or bike dock is drawn as its solid's
  one mesh, built from parts inside the solid's box (one surface per
  material), so `LayoutAudit` still finds one mesh per solid and nothing
  overhangs the collider; `test_street_furniture.gd` checks the box.
- A tree or lamppost keeps its pole as the trunk or post. Its dressing at
  body height stays within the pole's slack (`LayoutAudit`, dressing);
  the crown, limbs and lamp heads are above a standing human. A plane
  tree's crown and limbs are one mesh each.
- A prop's `variant` picks a drawing within its kind: `gaudi` gives Placa
  Reial's lampposts their six lanterns and helmet in any style; a
  container's variant is its stream (`resta`, `envasos`, `paper`, `vidre`,
  `organica`) and paints its lid. A palm is a tree whose id starts with
  `palm_` or whose variant is `palm`.
- Lamp glass is a `material_override` with emission, so
  `BarcelonaDressing.set_evening` lights it at dusk, wall lanterns
  included.

Shared on purpose: the litter bin is the city's, the same in every barri;
both barris have plane trees, as the real streets do, told apart by their
leaves and pits. The containers and the bike dock are kinds of their own
(`data/registry.json`), placed only where a layout places them: Gracia's
promenade has one row and one dock, the Gotic's alleys have neither.

Plaza furniture is `PlazaFurniture` and `Kiosks`
(`world/plaza_furniture.gd`, `world/kiosks.gd`), modelled with `ToyMesh`
(`world/toy_mesh.gd`: beveled boxes, turned profiles and tubes, one bevel
scale). The same rules hold: the solid's one mesh inside its box, awnings,
roofs and parasols as dressing over a standing human.

- A kiosk is panelled in the barri's first shutter colour, with covers on
  its racks, papers on the counter, posters on its ends and a sign
  (PREMSA, GELATS or QUIOSC by its id). `xiringuito*` is a plank hut under
  straw; `vila_clock*` is the clock tower's stone foot.
- Cafe chairs carry the shutter colour too, and turn to the nearest table
  (`PlazaFurniture.facing`), whatever their yaw. Half the tables have a
  parasol, straw on the beach.
- A `guardrail` under half a metre high is a stone coping (ponds); a taller
  one an iron railing; `sea_edge*` a swim line of floats.
- A palm (`BarriTrees.palm`) is a ringed trunk and thirty arching fronds,
  the old ones drooping and dry, swaying in `palm_frond.gdshader`.
- Placa Reial's fountain is a turned stone basin, the solid's own cylinder,
  and an iron column of two bowls with water coming off each.
- Loose props (bottles, cups, pots, cones, boxes) are drawn within their
  colliders by `PlazaFurniture.loose_mesh`.

`test_plaza_furniture.gd` checks every piece in six barris against its box.

## The beach

`BeachDressing` (`world/beach_dressing.gd`) finds where a `beach_sand*`
slab meets a `sea_water*` one and hands both shaders that waterline:

- `beach_sand.gdshader`: rake lines, footprints, a damp band, a line of
  weed, and surf that runs up the sand and slides back. Sand with no sea
  beside it (Park Guell's square) keeps to the first two.
- `med_sea.gdshader`: pale over the sand, deeper outward, foam rolling in;
  a pond or a fountain, with no waterline, is still water with a net of
  light on its floor.
- Towels lie on the dry sand clear of props, routes and the surf (flat
  ground cover, no solids); boats and buoys ride past the swim line; and a
  backdrop sea runs from the tabletop's edge out to the haze.

Where a beach ends beside a harbor's cove (`sea_water_cove`), its sand goes
round the corner and up to the wall, sloping under the water as the beach does,
and the water is pale over it (`world/cove_shore.gd`, `shore_round` in
`shoreline.gdshaderinc`). Nothing a street gathers (leaves, papers, drains) lies
on the sand or on the sea.

## The eight barris

Backlog 50 gave every barri its own style; no two are drawn alike
(`test_barri_style.gd`):

| Barri | Facades | Underfoot | Trees | Light |
|---|---|---|---|---|
| Gracia | faded pastel plaster, green persianes, plants | stone squares, granite streets, flower panot | plane | bright, open |
| Gotic | soot-grey stone, narrow bays, arcades, wall lanterns | sandstone lanes, the waves | plane, dusty | dim, cool, hazy |
| Barceloneta | salt-faded pastels, blue shutters, tiny bays, laundry everywhere | granite, boards, square panot | palm | bright sea light, blue-white haze |
| Eixample | stone-coloured modernista, wide bays, deep iron balconies | granite between flower panot | plane | crisp, clear |
| Montjuic | a stone castle, two warm palaces with arcades | sauló, slabs round the fountain, lawns | umbrella pine | airy, green fill |
| Park Guell | rubble stone, white and broken-tile roofs | sauló, pale slabs in the hall, lawns | umbrella pine | warm, rich colour |
| Tibidabo | painted funfair halls, arcades, iron window rails | stone, setts, granite, sauló under the pines | umbrella pine | thin and clear, blue fill |
| El Raval | tall narrow plaster, ochre, rose and washed-out green, washing out, shutters down and tagged; a white museum, a stone hospital | dark granite, setts, sand in the courtyard, square slabs under the palms | orange trees, plane, palm | a deep street's warm light, violet in the shade |
| Poblenou | flats in ochre, brick and gray-green, mills in red brick with arched windows and saw-toothed roofs; a gold and mirror roof on poles, a round tower in red and blue | concrete under the market, setts in the yard, granite down the Rambla, yellow paint on a street with no cars, sand | plane, palm | clear sea light, blue in the shade |
| Collserola | none: a stone farmhouse and a halt | fallen leaves, moss, sand paths, log steps | holm oak, umbrella pine | warm sun, green fill, a little mist |
| Santa Coloma | brick and render flats up a hill, washing on every balcony, roll-down shops | granite stairs, slabs, sauló and grass by the river | plane | clear hillside sun |
| Badalona | low cream, ochre and pink houses, shopfronts, a brick chimney | slabs, granite, sauló, timber on the pier | palm | bright sea sun, thin haze |
| Sant Adrià | a closed power station in rust-washed concrete, brick sheds, flats along the avenue | cracked yard, boards by the sea | palm | bright sea sun, dry haze |
| Sagrada Familia | the church in carved stone and glass, warm busy Eixample blocks | asphalt-grey streets with panot, sauló parks | plane | dusty warm haze |

## Light

A style's optional `light` block bends the light preset (`LightPreset`,
day or golden; K cycles them) for its barri; it never replaces it. Every
field is optional and neutral by default, and bounded so a style cannot
wash the preset out:

- `sun_energy` (0.5-1.5) and `sun_tint` scale and tint the sun.
- `ambient`, `ambient_share` (0-1) and `ambient_energy` (0.5-1.5): the
  shadow fill. `ambient_share` of it is the `ambient` colour, the rest is
  the sky's.
- `haze` and `haze_density` (0-0.02): street haze in any light, on top of
  the golden preset's own, which warms it as it rises.
- `exposure`, `saturation` and `contrast` (0.7-1.3) multiply the
  preset's grade. `golden_exposure` is the exposure at golden hour, where
  a barri of pale sand needs less light at noon than at dusk; without it
  `exposure` holds all day.
- `golden_sun_yaw` and `golden_sun_pitch` (degrees, pitch -35 to -6):
  where the golden-hour sun stands. The preset's sun is low from the
  west-northwest and lights only the tops of the walls in narrow streets;
  turned to run down a street's axis, it reaches the floor.

Gracia is a bright, open noon: a full sun, a sky-blue fill, a faint warm
haze, colours lifted a little. The Gotic is dimmer and greyer: a near
neutral sun, a cool blue fill, grey haze in the alleys, colours drained,
contrast up. At golden hour its sun stands 4 degrees off Carrer de
Ferran's axis, so a warm sliver runs down the alley's stones with a band
of shade along its north wall, and the cross streets stay dark. In the same preset the pair reads as two places (drives
`gotic` and `street_furniture`, test `test_light_preset.gd`).

Measured 2026-12-14 at 1600x900, GPU mean / p95, against main: Placa
Reial 4.88 / 6.48 ms (main 4.55 / 6.05 ms), Gracia's furniture corner
7.35 / 9.75 ms (main 7.58 / 10.21 ms). Fog was already on in golden
hour; at noon it costs the Gotic about 0.5 ms on the integrated GPU
(low target, 1280x800, GPU mean 17.9 ms against main 17.3 ms, measured twice
each).

## Budget

Measured 2026-12-14 on the RTX 3500 at 1600x900, GPU mean / p95, before and
after this pass:

| Drive, spot | Before | After | Primitives before / after |
|---|---|---|---|
| gotic, Placa Reial | 0.67 / 0.70 ms | 1.71 / 2.69 ms | 8.9k / 433k |
| golden_corner, golden | 1.93 / 3.79 ms | 1.81 / 2.76 ms | 605k / 705k |

On the integrated GPU (decision 14, 1280x800, target 33.3 ms) the Gotic's
Placa Reial went from 10.0-10.5 to 16.3-16.6 ms and Gracia's golden corner
from 14.9-15.4 to 16.2-16.5 ms, each measured twice on a warm machine.

Street furniture (backlog 46), integrated GPU, GPU mean / p95, main and
this change on the same warm machine:

| Drive, spot | Main | Street furniture |
|---|---|---|
| gotic, Placa Reial | 12.90 / 15.57 ms | 11.78 / 14.05 ms |
| golden_corner, golden | 13.25 / 15.10 ms | 13.14 / 16.02 ms |
| gracia_budgets, worst spot (revolucio) | - | 15.39 / 17.37 ms |

A plane tree's crown and limbs are one mesh each, so the trees cost fewer
draw calls than the old three loose spheres.

## Not done yet

- Bollards and tables have one shape in every style, told apart only by the
  colour round them.
- The Sagrada Familia barri's basilica on the playfield is still a plain
  building with cones (decision 27); it is told apart by its warmer, dusty
  blocks and sandy parks, not yet by the temple itself.
- Park Guell has no trencadis beyond its benches; the mosaics would sell it.

## House relief

A front is not a flat picture. `catalan_facade.gdshader` sinks each window,
door and shop into the wall by parallax, with shaded cheeks and heads
(0.2 m, shops 0.38 m). `world/house_relief.gd` adds what sticks out: hoods over
windows, a course over the shops, drainpipes, shop awnings, hanging signs,
and a crown: plain, eaves, a gable or posts. Neighbors stand a hand's breadth
behind or before each other (`Houses.BACKS`). Nothing reaches over the
pavement under 2 m, and above it nothing past 1.15 m (`test_houses.gd`).
A building hides what is behind it by a box 0.6 m inside its walls, so its
own balconies are never drawn without it.
