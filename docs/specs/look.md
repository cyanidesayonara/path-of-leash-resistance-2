# Spec: the look test

Status: built (backlog 20, m2/look-test); waiting on Santtu's pick, which
becomes a decision. The art direction is `docs/ART_DIRECTION.md`; the lens
is `tilt-shift.md`.

## What it is

The grey-box plaza with every look option the M2 roadmap asks about, each
switchable in play, so Santtu picks by playing and the budget report prices
each pick on both of the laptop's GPUs (DECISIONS.md 14).

| Switch | Key | Option | Settings |
|---|---|---|---|
| The tilt-shift lens (`tilt-shift.md`) | L | `--lens=` | off, subtle, full |
| Global illumination | G | `--gi=` | ssao (as before), ssil, sdfgi, none |
| The leash's outline | O | `--outline=1` | off, on |
| The renderer | (restart) | Godot's `--rendering-method mobile`, before `--` | Forward+, Mobile |

A line in the bottom-left corner names the look for four seconds after
each switch (`LookLine`; never in a drive's shots). Nothing changes unless
switched: the defaults are the look before backlog 20.

- **The lens** is `TiltShiftLens` (the numbers, pure and tested) drawn by
  `TiltShiftEffect`, a compositor effect: the picture halved, blurred
  across and down by each pixel's weight, and laid back where the weight is
  above 0. The band is framed round each dog, each human and every leash
  point, so those are never blurred, from any camera
  (`tests/unit/test_tilt_shift.gd`). Saturation and contrast lift with its
  strength through the environment's adjustments.
- **SSIL** is screen-space indirect light on top of SSAO; **SDFGI** is
  Godot's signed-distance-field global illumination, Forward+ only.
- **The outline** is the leash material's stencil outline, 8 mm round the
  tube (36 mm across), drawn where nothing nearer covers the leash.

## Lightmaps are not in it

Godot 4.7 bakes a `LightmapGI` only from the editor: there is no bake call
a script or a drive can make, and the grey box is built at run time, with
no second UV set to bake into. A lightmap needs the plaza saved as a scene
with unwrapped meshes and a bake clicked in the editor. That belongs with
the golden-scene preview (backlog 22), which builds one lit corner by hand
anyway; measuring it there costs one capture.

## What each option costs

`tools/drives/look_test.json`: the pair by the terrace from the street
camera, a budget sample (120 frames) for each look. GPU time is the whole
frame's; the lens column is the lens's own passes, from GPU timestamps.
Measured 2026-12-10 on the laptop; the integrated GPU's numbers move by a
millisecond or two between runs. The lens is given as mean / 95th
percentile, at 800p from two runs (this one and the reviewer's).

| Look | Integrated, 1280x800 | Integrated, 1920x1080 | Discrete, 2560x1440 |
|---|---|---|---|
| SSAO (as before) | 7.4 ms | 17.6 ms | 1.9 ms |
| SSAO, lens full | 9.4 (lens 0.76 / 2.69; 0.70 / 1.98) | 18.4 (lens 1.20 / 1.37) | 2.3 (lens 0.30 / 0.30) |
| SSAO, lens, outline | 8.0 (lens 0.47 / 0.61; 0.66 / 2.05) | 20.1 (lens 1.30 / 2.26) | 2.3 (lens 0.28 / 0.29) |
| No AO, lens, outline | 7.2 (lens 0.60 / 0.64; 0.59 / 1.73) | 13.3 (lens 1.30 / 2.16) | 1.8 (lens 0.27 / 0.29) |
| SSIL, lens, outline | 12.2 (lens 0.53 / 0.64; 0.60 / 1.52) | 29.6 (lens 1.48 / 2.66) | 3.7 (lens 0.30 / 0.91) |
| SDFGI, lens, outline | 25.7, p95 48 | 47.7, p95 56 | 5.5 |

On the Mobile renderer the integrated GPU draws the plaza in 3.4 to 3.5 ms
at 800p whatever is switched: Mobile has no SSAO, SSIL or SDFGI, and the
lens cannot draw there (below).

What the table says:

- **The lens fits on average, not in every frame.** On the integrated GPU
  at 800p, the low-end target (DECISIONS.md 14), it takes 0.5 to 0.8 ms
  on average against the 1.0 ms budget, but its 95th percentile ran 0.6
  to 2.7 ms: over budget in one frame in twenty on a noisy run. On the
  discrete GPU at 1440p it is 0.3 ms. At 1080p on the integrated GPU it is
  1.2 to 1.5 ms on average; the low-end target never runs there. If the
  lens is picked, the next step is a cheaper one (a narrower widest blur,
  or the weight worked out once at half size) and a lens verdict in the
  budget report.
- **The outline costs next to nothing**: one more draw call; its rows
  differ from the rows without it by less than the runs differ.
- **SDFGI does not fit the low end**: 26 ms at 800p, p95 48 ms, against
  33 ms. On the discrete GPU it costs 3.5 ms; it can only be a High
  setting, as the rendering research expected.
- **SSIL costs about 5 ms at 800p on the integrated GPU**, still inside
  30 fps with room for the slice's art; on the discrete GPU 2 ms.
- **Mobile halves the integrated GPU's frame** but drops SSAO, SSIL and
  SDFGI, and the lens as built.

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
