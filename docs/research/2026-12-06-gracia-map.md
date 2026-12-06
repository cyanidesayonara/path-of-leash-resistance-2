# Gràcia and the map pipeline (research, 2026-12-06)

Coordinates come from live OSM via Overpass (data of 2026-12-06). The query
is `tools/map/gracia.overpassql`. [verify] marks what was not confirmed.

## Prior art: the walk's TownMapV2

Recovered into `docs/reference/townmap-v2/`. There was never an OSM script:
positions were read off OSM by hand into spec tables, and the JSON was
hand-authored.

- Frame: metres, +Y up, a local tangent frame with its origin at a landmark.
- Distances were squeezed (v1 piecewise, 1/3 to 1/8) but **street widths
  stayed real** (6.5 m carriageway plus 2.5-3 m sidewalks, pedestrian
  streets 8-10 m, parcels at least 1.5 m apart). Uniform squeezing makes
  streets unplayably narrow.
- District JSON: `surfaces`, `roads` (polylines with widths, curb height,
  crosswalks), `parcels` (axis-aligned boxes with floors, facade style,
  shopfront slots with parody names, `walkAround`), `barriers`, `crossings`
  (with routing waypoints), `anchors`, plus a validator.
- Limit for Gràcia: parcels are axis-aligned and Gràcia's grid is skewed.
  Rotate the frame to the grid's median bearing, and add a `polygon`
  footprint for the odd blocks.

## The real place

| Place | Lat, lon |
|---|---|
| Pl. de la Vila de Gràcia (clock tower, ~33.5 m, 1862-64) | 41.40020, 2.15761 |
| Pl. del Sol | 41.40177, 2.15692 |
| Pl. de la Revolució de Setembre de 1868 | 41.40266, 2.15815 |
| Pl. del Diamant | 41.40407, 2.15585 |
| Pl. de la Virreina (church) | 41.40494, 2.15723 |
| Pl. del Raspall | 41.40123, 2.16081 |
| Mercat de l'Abaceria Central | 41.40207, 2.15953 |
| Mercat de la Llibertat (1888-93, iron and brick) | ~41.3999, 2.1535 |
| Pl. de Rovira i Trias | 41.40760, 2.15844 |

- Walking distances: Vila to Sol ~180 m, Sol to Revolució ~145 m, Sol to
  Diamant ~270 m, Diamant to Virreina ~150 m.
- Streets: Gran de Gràcia is the only through road (the west edge). About 45
  streets in the box are `living_street` or `pedestrian` (Verdi, Astúries,
  Progrés, Fraternitat, Sol, Mozart, Perla, Planeta...): pedestrian-priority
  play with occasional cars, scooters and delivery vans. Facade to facade is
  roughly 6-10 m [verify by measuring building gaps].
- Buildings: 80% carry `building:levels`, median 4, mostly 3-6. Catalan
  facades, wrought-iron balconies, shutters, flat roof terraces, plaza café
  terraces.
- Gentle slope rising north [verify gradient from ICGC elevation].
- **Festa Major** around 15 August for about a week: 21-23 streets compete in
  the decorated-streets contest (Verdi, Progrés, Fraternitat, Mozart are
  frequent winners), castells in Pl. de la Vila, a correfoc on the last night
  ending there. Our decorations are invented themes: each real street's
  design is its residents' work.

## Candidate slice bounds

- **Core** (lat 41.3995-41.4030, lon 2.1555-2.1600, ~390 x 375 m): Vila, Sol,
  Revolució and Abaceria market with Verdi, Astúries and Planeta between.
  About a 0.65 squeeze of block interiors to reach ~250 m.
- **Five-plaza loop** (extend north to 41.4055, ~665 x 415 m): adds Diamant
  and Virreina, giving a loop Vila, Sol, Diamant, Virreina, Revolució.
  Needs ~0.4 N-S and ~0.6 E-W, or a ~250 x 400 m barri.
- Edge landmarks can be pulled in closer than reality: Mercat de la Llibertat
  (~340 m west of Vila) and Pl. del Raspall (~270 m east).

## Data sources and licences

- **OSM (ODbL):** attribution "© OpenStreetMap contributors" with a link to
  openstreetmap.org/copyright, legible, on a credits page or menu. A rendered
  game is a Produced Work. If we ship the extracted layout data in readable
  form it may count as a Derivative Database owed under ODbL [verify]. Heavy
  hand-authoring and a compiled, generated layout lower the risk.
- **Open Data BCN (CC BY 4.0, credit "Ajuntament de Barcelona"; check each
  dataset, some are CC BY-ND):** street trees with species (*Arbrat viari*),
  benches, bollards, current terrace permits, the 1:1000 topographic base.
  These are far better than OSM for furniture: OSM has 43 trees, 30 benches
  and only 5 street lamps in the box.
- **ICGC (CC BY 4.0 with exceptions):** elevation for the slope. Check the
  1:1000 product's licence before use.

## Pipeline (to build in M3, sketched now so M1's schema fits)

1. Fetch OSM (Overpass file) and the Open Data BCN CSVs into a cache
   folder (never committed raw).
2. Project to EPSG:25831 (UTM 31N), with the origin at Pl. de la Vila,
   rotated to the grid's median street bearing.
3. Squeeze block interiors only, piecewise between street centrelines;
   keep street and plaza widths at real scale or slightly less.
4. Simplify with shapely: union per block, `simplify(0.5)`, minimum rotated
   rectangles per parcel, `building:levels` gives floors.
5. Write generated layout JSON; hand-authored overlay JSON on top
   (landmarks, plaza props, anchors, festa decorations, parody shopfronts).
   The generator is rerunnable and never overwrites the overlay.
6. The Godot loader reads both. No Godot OSM importer is maintained;
   Blosm (GPL) only for a quick reference blockout.

Tools: Python with osmnx, shapely, pyproj, pinned in `tools/map/`.

## Rules carried

Real public names (plazas, streets, markets, the tower); parody names for
every shop and bar; no real logos (transit, bike share, city branding,
football clubs); façades, door numbers and colours randomised so no real
home is reproduced; nothing identifies Santtu's home.
