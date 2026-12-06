# Layouts and the world registry

How a playable area is described. Code: `sim/layout/`, `world/`. Data:
`data/registry.json`, `data/layouts/*.json`.

## The registry

`data/registry.json` lists every kind of placed thing. Each record says:

| Field | Values | Meaning |
|---|---|---|
| `shape` | `pole`, `bar`, `box`, `ground` | geometry shared by rope, bodies, builder |
| `rope` | `wrap`, `snag`, `slip`, `none` | what the leash does on contact |
| `body` | `solid`, `low`, `walk_through` | `low` blocks walking but can be flung over |
| `threat` | `stops`, `plowable`, `breakable` | what a charging threat does |
| `camera_fade` | true / false | dithered out instead of moving the camera |
| `radius`, `height`, `size` | meters | prop defaults (pole, bar, box) |
| `thickness` | meters | wall thickness for barrier kinds |

`ground`, `road`, `sidewalk` and `building` must exist. A collider is built
exactly when `body` is not `walk_through` (ground always has one), and the
audit (`LayoutAudit`) fails any build where that does not hold.

## Layout files

A layout is a TownMapV2 document (`docs/reference/townmap-v2/schema.ts`),
so maps authored for the portfolio walk load here unchanged. Districts may
be inline or in separate files listed in `manifest.districtRefs`.

How each part is built:

- **surfaces**: a ground slab with its top at `elevation` (default
  `groundY`). A `grade` is drawn flat at its mean height for now.
- **roads**: per segment, a carriageway slab with its top at `groundY` and
  sidewalk slabs raised by `curbHeight`. Left is the walker's left facing
  from one point to the next (up cross forward: a road running +x has its
  left sidewalk at -z).
- **parcels**: a `building` box, `floors` x 3.2 m tall.
- **barriers**: one box per segment, of the kind named by `kind`, which
  must be in the registry.
- **anchors**: named points gameplay binds to (spawns, routes, quests).
- **crossings**: read, reported in `Layout.notes`, not built yet.

## The `props` extension

PoLR 2 adds one list per district: `props`, the street furniture.

```json
{"id": "lamp_n1", "kind": "lamppost", "x": 10, "z": -3.6, "y": 0.15}
{"id": "rail_1", "kind": "handrail", "x": 33, "z": 8, "to": [37, 8], "y": 0.15}
{"id": "bench_1", "kind": "bench", "x": 26, "z": 12, "yaw": 90}
```

`y` is the base height (default `groundY`), `yaw` is in degrees, `height`
overrides a pole's height or a bar's top. A bar needs `to`. Other TownMapV2
readers ignore `props`.

## Validation

Everything `validateTownMapV2` checks, plus: kinds exist, ids are unique
across all solids, props lie inside their district. Every error is
collected with its context, so one load reports all of them.
