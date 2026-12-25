# Spec: the look test

Status: built (backlog 20, m2/look-test). The lens is picked for zoomed-out
views only (DECISIONS.md 23); the light, the outline and the renderer wait
on play. The art direction is `docs/ART_DIRECTION.md`; the lens
is `tilt-shift.md`.

## What it is

The grey-box plaza with every look option the M2 roadmap asks about, each
switchable in play, so Santtu picks by playing and the budget report prices
each pick on both of the laptop's GPUs (DECISIONS.md 14).

| Switch | Key | Option | Settings |
|---|---|---|---|
| The overview (`camera.md`, Overview) | V | `--view=overview` | play, zoomed out |
| The light (`LightPreset`, below) | K | `--light=` | day (default), golden, night; dawn (`--light=dawn`, and a walk that asks for it) |
| The tilt-shift lens (`tilt-shift.md`), zoomed out only | L | `--lens=` | full (default), off, subtle |
| Global illumination | G | `--gi=` | ssao (as before), ssil, sdfgi, none |
| The leash's outline | O | `--outline=1` | off, on |
| The renderer | (restart) | Godot's `--rendering-method mobile`, before `--` | Forward+, Mobile |

A line in the bottom-left corner names the look for four seconds after
each switch (`LookLine`; never in a drive's shots). Play looks as it did
before backlog 20 unless switched: the lens draws only zoomed out.

- **The lens** is `TiltShiftLens` (the numbers, pure and tested) drawn by
  `TiltShiftEffect`, a compositor effect: the picture halved, blurred
  across and down by each pixel's weight, and laid back where the weight is
  above 0. The band is framed round each dog, each human and every leash
  point, so those are never blurred, from any camera, even zoomed out
  (`tests/unit/test_tilt_shift.gd`). Saturation and contrast lift with its
  strength through the environment's adjustments.
- **SSIL** is screen-space indirect light on top of SSAO; **SDFGI** is
  Godot's signed-distance-field global illumination, Forward+ only.
- **The outline** is the leash material's stencil outline, 8 mm round the
  tube (36 mm across), drawn where nothing nearer covers the leash.

## The light

Backlog 22, the golden-scene preview: the art direction's golden hour on
the grey box, beside the look test's plain day light, switchable with K so
Santtu picks by playing. `tools/drives/golden_corner.json` shows the
terrace corner from three fixed bookmarks and from play in each light.

- **Day** is the look test's noon: a white sun at 55 degrees, the sky as
  ambient, the filmic tone mapper.
- **Golden** (`LightPreset.GOLDEN_*`): a warm sun (`#ffc27e`) 16 degrees
  up from the west-northwest, so the trees, lamps and tables throw long
  shadows across the terrace; ambient light mostly a lifted navy
  (`#3d5aa8`, the palette's shadow tint) so shade reads blue, never grey;
  a warm haze, a soft glow, the AgX tone mapper, and saturation and
  contrast lifted a little under whatever the overview lens adds.

- **Dawn** (`LightPreset.DAWN_*`, decision 52): the sun 11 degrees up in the
  east, rose on the top floors, blue in the street, a thin mist, and the
  lamps still lit. A mission asks for it with `"light": "dawn"`; K goes back
  to day.
- **Night** (`NightLight`, `NightGlow`, decision 52): a cool moon at 38
  degrees that throws shadows, a deep blue ambient that is never black, the
  city's glow along the horizon, stars. Every lamp of the barri has a painted
  pool, a halo and the haze in its cone; the five nearest the player are real
  lights as well (the web renderer lights a mesh by eight at most), fading as
  they hand over. A phone lights the face over it. Windows, shop signs,
  awnings, bulbs and the skyline's flats follow the evening share they
  already had. A mission asks for it with `"light": "night"`; K comes to it
  after golden hour.

Measured 2026-12-12 at the terrace bookmark, GPU mean / 95th percentile:

| Light | High (RTX 3500, 1600x900) | Low (integrated, 1280x800) |
|---|---|---|
| day | 0.41 / 0.42 ms | 7.53 / 8.94 ms |
| golden | 0.55 / 0.56 ms | 9.80 / 11.88 ms |

Known: in golden shade the saffron leash darkens with everything else; the
art direction wants it the most saturated thing on screen, which is the
leash's own material (or the outline, O), not the light's job.

## Lightmaps are not in it

Godot 4.7 bakes a `LightmapGI` only from the editor: there is no bake call
a script or a drive can make, and the grey box is built at run time, with
no second UV set to bake into. A lightmap needs the plaza saved as a scene
with unwrapped meshes and a bake clicked in the editor. That belongs with
the golden-scene preview (backlog 22), which builds one lit corner by hand
anyway; measuring it there costs one capture. Backlog 22 built the light
without it; the bake is 22b, which needs Santtu's hands in the editor.

## What each option costs

`tools/drives/look_test.json`: the pair by the terrace in play from the
street camera (the first row), then the plaza zoomed out to the overview
for every other row, a budget sample (120 frames) for each look. GPU time
is the whole frame's, mean / 95th percentile; the lens column is the
lens's own passes, from GPU timestamps. Measured 2026-12-10 on the laptop;
the integrated GPU's numbers move by a millisecond or two between runs.

| Look | Integrated, 1280x800 | Integrated, 1920x1080 | Discrete, 2560x1440 |
|---|---|---|---|
| Play, SSAO (as before) | 7.4 / 8.9 | 17.0 / 22.7 | 1.9 / 3.2 |
| Overview, SSAO, lens full | 6.4 / 7.9 (lens 0.55 / 1.24) | 13.0 / 16.9 (lens 1.34 / 3.13) | 1.8 / 2.9 (lens 0.26 / 0.27) |
| Overview, SSAO, lens, outline | 7.8 / 11.8 (lens 0.60 / 1.16) | 11.8 / 14.4 (lens 1.01 / 1.44) | 1.9 / 3.9 (lens 0.26 / 0.26) |
| Overview, no AO, lens, outline | 4.8 / 6.7 (lens 0.50 / 0.99) | 9.4 / 16.0 (lens 1.35 / 2.75) | 1.3 / 1.3 (lens 0.28 / 0.27) |
| Overview, SSIL, lens, outline | 9.6 / 11.5 (lens 0.47 / 0.52) | 20.7 / 31.1 (lens 1.31 / 2.25) | 3.0 / 5.8 (lens 0.25 / 0.26) |
| Overview, SDFGI, lens, outline | 15.5 / 20.6 (lens 0.54 / 1.39) | 27.0 / 47.2 (lens 1.18 / 2.24) | 2.9 / 5.0 (lens 0.25 / 0.27) |

On the Mobile renderer the integrated GPU draws it in 2.3 to 3.0 ms at
800p whatever is switched: Mobile has no SSAO, SSIL or SDFGI, and the
lens cannot draw there (below).

The first run of this drive, before DECISIONS.md 23, had the lens on in
play from the street camera: on the integrated GPU at 800p it took 0.5 to
0.8 ms on average, with a 95th percentile up to 2.7 ms, and SDFGI took
26 ms (p95 48 ms) there, against 15.5 ms zoomed out.

What the table says:

- **The lens fits on average, not in every frame.** On the integrated GPU
  at 800p, the low-end target (DECISIONS.md 14), it takes 0.5 to 0.6 ms
  on average against the 1.0 ms budget, and its 95th percentile ran 0.5
  to 1.4 ms (2.7 ms in the first run): over budget in some frames. On the
  discrete GPU at 1440p it is 0.26 ms. At 1080p on the integrated GPU it
  is 1.0 to 1.35 ms on average; the low-end target never runs there.
  It draws only zoomed out, which is not yet a place the player reacts
  from. The next step, when the
  overview is dressed: a cheaper lens (a narrower widest blur, or the
  weight worked out once at half size) and a lens verdict in the budget
  report.
- **The outline costs next to nothing**: one more draw call; its rows
  differ from the rows without it by less than the runs differ.
- **SDFGI does not fit the low end in play**: 26 ms at 800p from the
  street camera, p95 48 ms, against 33 ms; zoomed out 15.5 ms. On the
  discrete GPU it costs about 1 to 3.5 ms; it can only be a High setting,
  as the rendering research expected.
- **SSIL costs about 2 ms at 800p on the integrated GPU** zoomed out, set
  against the same view with SSAO alone (5 ms from the street camera in
  the first run), inside 30 fps with room for the slice's art; on the
  discrete GPU about 1 ms. The discrete GPU's lens times sit so tight that
  a 95th percentile can read under the mean.
- **Mobile halves the integrated GPU's frame or better** but drops SSAO,
  SSIL and SDFGI, and the lens as built.

## The lens on Mobile

Mobile's color buffer takes no storage writes, so the compute passes cannot
lay the blur back onto it; the lens stands down there and the look line
says so, and the grade stays off with it. Mobile has no SSAO, SSIL or
SDFGI either, which the line says too. Drawing the lens on Mobile would
take a raster pass (a full-screen triangle into the color attachment).
Worth doing only if Mobile is picked. A feel card cannot pick the
renderer: Mobile is tried from the command line.

## Feel card

The look test's card is on its pull request; its questions come from
`tilt-shift.md` (Feel card).
