# Rendering the diorama in Godot 4.7 (research, 2026-12-06)

The API was checked against the local binary (`--doctool`, 4.7.stable,
1,076 classes); details come from the 4.7 docs and release notes. [verify]
marks estimates or unconfirmed claims, and there are no published Steam Deck
numbers for most of this. The Deck has to be measured by us.

Update, same day: there is no Deck. The low-end proxy is the laptop's
integrated Intel GPU at 800p, which is weaker (DECISIONS.md 14). Read "Deck"
below as "the low-end proxy", with budgets loosened to 30 fps there.

## Global illumination

4.7 brings no new GI technique. It adds AreaLight3D, a real-time rectangular
light that suits shop windows and signs at night. Large area lights only
partly receive VoxelGI, which is a known 4.7 issue. Earlier releases added: in
4.6 an SSR overhaul and AgX tonemapping controls, in 4.5 specular occlusion,
bent normals and the stencil buffer, and in 4.4 LightmapGI shadowmask and
supersampling.

| Option | Runtime cost | Notes |
|---|---|---|
| LightmapGI | low, all renderers | dynamic objects lit by probes; needs baking |
| VoxelGI | moderate | bounded volume, fully dynamic |
| SDFGI | highest | dynamic objects receive GI but do not give it; Forward+ only; roughly 3-6 ms on a Deck [verify] |

**Plan:** one indirect-only lightmap bake per time of day (PoLR 1 has six),
swapping `LightmapGIData` at a transition, with a real-time sun and animated
sky and ambient. Probes light the dog, the people and the cars. SSAO plus SSIL
on PC, SSAO alone on the Deck. SDFGI as an optional High setting. Bake time
per time of day for a 250 m barri is minutes to tens of minutes [measure].

## Physics

Since 4.6, Jolt is the default for new projects and no longer experimental.
Set `physics/3d/physics_engine` to "Jolt Physics" explicitly anyway.
Jolt is deterministic only on the same build, platform and order of
operations, never across machines. So:

- Our sim (rope, the pair, movement) runs on its own fixed-step accumulator
  over our own shapes, with no `move_and_slide`.
- Cosmetic rigid props sit on their own layers and receive one-way impulses
  from sim events; their state is never read back into the sim.
- The view interpolates sim state for smooth frames.

## Tilt-shift

- `CameraAttributesPractical` depth of field (near and far, verified)
  approximates the lens from a high camera. It is built in and cheap.
- **The real lens:** a `CompositorEffect` compute pass at
  `POST_TRANSPARENT` with access to resolved depth: a half-resolution
  separable blur, blended by the distance from the focus line times a depth
  term. About 0.3-0.8 ms on a Deck [estimate]. This replaces the band-shader
  option in `docs/specs/tilt-shift.md`.
- Existing shaders are small, and only one is clearly CC0 (ChaffDev's
  tilt-shift on godotshaders.com). Write our own.

## City-scale performance

- Repeated props (chairs, tables, lamps, trees, cars) as MultiMesh.
- Automatic mesh LOD on import, plus visibility ranges for hand-made HLOD (a
  merged block far away, details near).
- Occlusion culling (`OccluderInstance3D`, off by default) pays off in
  narrow streets: turn it on.
- Merge static facades per block and material, and use trim sheets and
  atlases to cut the material count.
- Draw-call target: 1,000-2,000 including shadow passes at 800p on a Deck
  [verify]. The Mobile renderer may be faster there but loses SDFGI, VoxelGI
  and SSIL; benchmark both on the device early (M2).

### The automated budget test (windowed, never headless)

```gdscript
RenderingServer.viewport_set_measure_render_time(vp_rid, true)
# per frame on a fixed camera path:
RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
RenderingServer.viewport_get_render_info(vp_rid,
    RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE,
    RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)  # and TYPE_SHADOW
```

Run with V-Sync off, assert against the budget, and exit non-zero. The
headless dummy renderer reports zeros.

## Look: stylized PBR

- The world stays PBR so lightmaps, AO and bloom stay consistent. The toy
  look comes from saturated albedo, gentle roughness, AgX and a warm ambient.
- Outlines only on the rope and the characters: `stencil_mode = OUTLINE`
  with thickness and colour on their materials (4.5+, verified). An
  inverted hull is the fallback.
- If the characters want a softer cartoon terminator, give them a custom
  `light()` ramp. A full toon ramp over baked GI looks inconsistent.

## Crowds

- About 30-60 fully animated skinned people on a Deck at 60 fps, and 100-200
  on a mid PC [community estimate].
- **Hybrid:** about 20 skinned people near the pair, ticking their animation
  at a low rate when far away; café sitters and distant walkers as vertex
  animation textures on MultiMesh (hundreds for a few draw calls). The VAT
  technique is in the Godot docs ("animating thousands of fish").

## Consequences for the plan

- M1: the windowed budget harness and the fixed camera spots, before content.
- M2: the look test covers lightmaps versus SDFGI, Forward+ versus Mobile, the
  stencil outline on the rope, and the tilt-shift compositor effect, measured
  on a Steam Deck class device. Getting access to one is a to-do for Santtu.
