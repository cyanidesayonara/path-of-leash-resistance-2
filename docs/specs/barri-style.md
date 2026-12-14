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
| `ground`, `ground_color`, `sidewalk_color` | `panot` (Gracia's flower tile) or `slabs` (big worn sandstone, `world/shaders/stone_slabs.gdshader`) |
| `balconies`, `balcony_depth` | the share of upper-floor bays with a real balcony, and how far it sticks out |
| `plants`, `laundry`, `ac_units` | the share of bays with pot plants, washing on the railing, an air-conditioning unit |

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

## Budget

Measured 2026-12-14 on the RTX 3500 at 1600x900, GPU mean / p95, before and
after this pass:

| Drive, spot | Before | After | Primitives before / after |
|---|---|---|---|
| gotic, Placa Reial | 0.67 / 0.70 ms | 1.71 / 2.69 ms | 8.9k / 433k |
| golden_corner, golden | 1.93 / 3.79 ms | 1.81 / 2.76 ms | 605k / 705k |

The integrated GPU (decision 14) is not measured yet: run
`bash tools/capture.sh gotic` with `--gpu-index` on the low device before
the pair is called done.

## Not done yet

- The crowd is still pastel capsules, the most toy-like thing on screen.
- Trees, lampposts, benches and kiosks are the same in every style.
- Light and haze per barri (a darker, cooler Gotic alley with a warm
  sliver of sun) are not style fields yet.
- Landmarks become painted or modelled backdrops (decision 27).
