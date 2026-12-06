# The 3D rope and the characters (research, 2026-12-06)

Checked against the local Godot 4.7-stable binary (`--doctool` class list)
and the 4.7 online docs. The benchmark is `tools/bench/rope_step_bench.gd`.
Items marked [verify] were not confirmed.

## Starting point

- PoLR 1 `entities/leash.gd` (879 lines): 24 points, 11 iterations,
  stick-slip slip floors per contact kind (pole 0.15, furniture 0.35,
  dynamic 0.40), a 1.15 stretch cap, bend constraints off near obstacles,
  asymmetric distance stiffness (0.9 stretched, 0.05 compressed).
- The walk's `leash.ts` keeps that model on XZ in metres and adds per-segment
  side memory, off during a whirl, in free slip or above 1.35x stretch.
  `ropeTube.ts`: a Catmull-Rom resample, a 6-sided tube, parallel-transport
  frames, a static index buffer.

## Rope with height: the plan

1. **Integrator.** Keep Jakobsen-style verlet with projection, and add gravity
   on Y at a fixed 120 Hz. XPBD (compliance per constraint) only if stiffness
   that does not depend on iteration count is needed. Müller's "small
   steps" (many substeps of one iteration) is the cheap route to a stiff
   leash [verify the exact claim].
2. **Resting.** Project contacts against the ground height (a kerb and slope
   lookup from the layout) and the tops of boxes. Friction while in contact
   uses the same stick-slip as the wraps, so a slack rope lies on the pavement.
3. **Vertical poles stay 2D.** The existing circle wrap, side memory and
   winding run on XZ inside the pole's height span. This is most wraps.
4. **Horizontal bars** (bench backs, railings) are capsules lying down. The wrap
   happens in the plane perpendicular to the bar's axis, and side memory
   generalises to the sign of the offset in that plane.
   `Geometry3D.get_closest_points_between_segments` exists in 4.7.
5. **Against tunnelling:** test segments, not points; compare with last
   step's side and push back on a crossing; cap each point's displacement per
   step to about the bar radius.
6. **Our own shape registry, not engine queries.** Vertical capsules,
   horizontal capsules, boxes and ground, in a uniform grid hash, built from
   the world registry. That gives determinism, headless golden tests and exact
   contact kinds. The same data is mirrored into StaticBody3D nodes only for
   the camera and cosmetic props.

## Cost (measured, Godot 4.7 GDScript, one machine)

50 points, 12 iterations, `PackedVector3Array`, typed locals:

| Shapes tested per step | Time per step | Share of a core at 120 Hz |
|---|---|---|
| ~3 (after a broadphase) | 0.25 ms | ~3% |
| 24 (brute force) | 1.24 ms | ~15% |

So GDScript is fine for one to four ropes (two-pair co-op) with a broadphase.
The solver is self-contained, so a C++ GDExtension port is cheap if more
ropes or a tighter budget need it. No Dictionaries, Strings or untyped
Arrays in the inner loop.

Addons such as Verlet Rope 4 (MIT, .NET) and RopeGenMesh3D are cosmetic,
without wrap or friction semantics: reference only. A rope of jointed rigid
bodies is unstable under a 4:1 human-to-dog mass ratio: avoid it.

## Drawing the rope

- **Default:** one ArrayMesh surface with a static index buffer, rebuilt each
  frame (`clear_surfaces` and `add_surface_from_arrays`, well under 0.1 ms for
  ~600 vertices), with a custom AABB. Port `ropeTube.ts` as it is.
  `surface_update_vertex_region` exists, but normals are packed in the
  vertex stream [verify the layout before using it].
- ImmediateMesh: the docs call it inefficient. Fine for debug drawing.
- A shader-driven tube (centreline in a small float texture) only if there are
  many ropes.
- The outline: 4.5+ materials have `stencil_mode = OUTLINE` (see the
  rendering note).

## Characters

Godot 4.6 brought IK back. Present in 4.7: `TwoBoneIK3D`, `CCDIK3D`,
`FABRIK3D`, `ChainIK3D`, `SplineIK3D`, `JacobianIK3D`, `LookAtModifier3D`,
`AimModifier3D`, `SpringBoneSimulator3D` (with colliders),
`PhysicalBoneSimulator3D`, `RetargetModifier3D`, and others.

- **The sim owns positions; there is no root motion.** The sim's velocity,
  turn rate and leash tension drive AnimationTree blend spaces (speed, lean)
  and one-shots (stumble). IK fixes foot sliding.
- **The dog:** procedural quadruped legs (`TwoBoneIK3D` per leg, or
  `CCDIK3D` for the hind legs), foot targets from a gait phase driven by
  velocity, `LookAtModifier3D` for the head (sniffing!), and
  `SpringBoneSimulator3D` for the tail, ears and collar. Base mesh from the
  Quaternius CC0 animals (FBX/Blend, converted to glTF) [verify the rig quality].
- **The human:** Mixamo is royalty-free in a game, but its raw files must not
  be redistributed. The repo is private today; keep them out of any public
  source. Quaternius and Kenney CC0 humanoids avoid the question.
- **Being yanked:** `PhysicalBoneSimulator3D` with partial influence on chosen
  bones (arms only for windmilling) over a running AnimationTree. True active
  ragdoll is not built in and is risky. Staggering and sitting down hard work
  better as canned clips plus a lean and an IK offset.

## Blender pipeline

- `blender -b -P build.py -- args`; export with
  `bpy.ops.export_scene.gltf(export_format='GLB', export_apply=True)`. EEVEE
  preview renders for contact sheets. The engine identifier changed between
  4.2 and 5.x, so check it against the installed version.
- Godot's import suffixes (`-col`, `-convcol`, `-colonly`, `-occ`,
  `-navmesh`, `-rigid`, `-noimp`) have no capsule variant. Better: name
  simple proxy meshes by kind (`bench_back-bar`, `lamp-pole`), and have an
  `EditorScenePostImport` script turn them into registry shapes. The rope and
  the renderer then share one source.

## Consequences for the plan

- M2's rope port order: poles on XZ first (the walk's code), then
  gravity, ground and kerbs, then horizontal bars.
- The world registry's shape vocabulary: `pole` (vertical capsule), `bar`
  (horizontal capsule), `box`, `ground`. Every asset declares its shapes by
  proxy-mesh naming.
- Budget: rope sim at most 0.5 ms per step for two ropes on the reference PC,
  checked by a benchmark test.
