# world/: building the scene from data

Turns `data/` (the registry and TownMapV2 layouts, `docs/specs/layout.md`)
into nodes: meshes and colliders today, merged chunks and streaming later.

- One record per kind in `data/registry.json` says what a thing does to the
  rope, bodies, threats and the camera. Never special-case a kind in code;
  add a field to the record.
- Every built node carries meta `solid_id`. `LayoutAudit` must stay clean:
  one mesh per solid, a collider exactly where the record blocks bodies, no
  geometry without a record.
- Loose props (`"loose": true` kinds, `Layout.loose`) are rigid bodies
  with meta `loose_id`: presentation only, never solids, never in the sim.
- May use `sim/` types; never `view/`, `ui/` or `app/`.
- The sim does its own collision (`sim/collide.gd`). Engine colliders here
  are for presentation physics and raycasts, never for gameplay.
