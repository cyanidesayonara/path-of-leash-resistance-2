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
| `draw_radius` | meters | a bar's mesh radius when it is drawn thinner than the rope meets it (the garland's cord); presentation only |
| `under` | meters | room beneath it: a dog that ducks and her leash go under (`docs/specs/dog-traits.md`); 0 when absent |
| `thickness` | meters | wall thickness for barrier kinds |
| `business` | list of `sniff`, `mark`, `dig` | what a dog can do at one (docs/specs/dog-business.md) |

`ground`, `road`, `sidewalk` and `building` must exist. A collider is built
exactly when `body` is not `walk_through` (ground always has one), and the
audit (`LayoutAudit`) fails any build where that does not hold.

What is drawn matches what blocks, both ways, at body height (from just
above ground cover to a standing human's head; all of a bar):
`LayoutAudit.dressing_inside` fails a drawn part, the solid's own mesh
included, that reaches more than 0.2 m past its collider, and
`LayoutAudit.collider_drawn` fails a collider that reaches more than
0.2 m past what is drawn. `tests/unit/test_collider_audit.gd` runs both
on every layout and on a test row of every blocking prop kind, each
variant and each specially dressed prop id, in every barri style
(buildings through the real layouts; backlog T15). "Collider" is the
solid's footprint, what the sim blocks; `collider_drawn` also checks the
built collider spans it.

## Layout files

A layout is a TownMapV2 document (`docs/reference/townmap-v2/schema.ts`),
so maps authored for the portfolio walk load here unchanged. Districts may
be inline or in separate files listed in `manifest.districtRefs`.

How each part is built:

- **surfaces**: a ground slab with its top at `elevation` (default
  `groundY`). A `grade` is drawn flat at its mean height for now. With
  `stairs` (`steps`, `rise`, `tread`) it is a flight up from `elevation` at
  its z1 toward its z0, a slab a step named `<id>_1` on; the last is the
  landing. A style paves the whole flight by `<id>`.
- **roads**: per segment, a carriageway slab with its top at `groundY` and
  sidewalk slabs raised by `curbHeight`. Left is the walker's left facing
  from one point to the next (up cross forward: a road running +x has its
  left sidewalk at -z).
- **parcels**: a `building` box, `floors` x 3.2 m tall.
- **barriers**: one box per segment, of the kind named by `kind`, which
  must be in the registry.
- **bends** (of a district, ours): `{"z", "by"}` from north to south, first and
  last by 0: how far the parcels there, and the surfaces that say `"bends"`,
  stand off to the side, in a straight line from point to point. One district a
  layout. `docs/specs/gracia.md`, Bends.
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
overrides a pole's height or a bar's top. A bar needs `to`. `variant` is
how this one is drawn within its kind (`"gaudi"` for a Placa Reial
lamppost, a stream such as `"vidre"` for a recycling container); the sim
never reads it (`docs/specs/barri-style.md`, Street furniture). Other
TownMapV2 readers ignore `props`.

## Loose props

A kind with `"loose": true` and a `mass` (kg) is a loose thing: a cup, a
bottle, a flower pot, a box, a cone. It is placed in `props` like any other
(`y` puts a cup on a table's top), but it is never a sim solid: `Layout`
keeps it in `loose`, not `solids`, and the registry refuses a loose kind
that is not `walk_through` with rope `none`, so nothing loose can reach the
sim, its hash, a replay or a golden. `GreyboxBuilder` makes each one an
engine rigid body (ARCHITECTURE.md rule 2: presentation), on its own
physics layer, asleep until touched; `PropPushers` (view/) moves
kinematic stand-ins for every dog, human and leash point to where the sim
has them each frame, and those knock the props about. A prop never pushes
back: the dog walks through a fallen pot.

A layout with no loose props gets no stand-ins. A teleport (a drive's)
and the start snap the stand-ins: they touch nothing for the step that
carries them, or a jump of metres would fire a prop off the map.

Engine physics steps by the frame's time, so a drive runs Godot with
`--fixed-fps N` and the session option `--fps=N` (Godot keeps its own
options from scripts; `tools/capture.sh` and `tools/proof.sh` pass both).
`Drive.pace_physics` then runs each frame's sim time as physics steps of
1/60 s: one a frame in a play-speed drive, twelve in proof. The same drive
puts the props in the same spots at any frame rate, which a drive's
`state` records and `tests/tools/test_drive_repeat.py` checks. In proof
the stand-ins still jump a frame's ticks at once, so props there are
pushed more coarsely than in play. In play, and in a replay, the props are
not reproduced exactly; nothing depends on them.

## Floors over floors

A surface with `"deck": true` is a floor one can also walk under: the kind
`deck`, the square over Park Güell's hall. What asks for the floor at a point
asks with a height, and a deck whose underside is above that height is not it
(`RopeObstacles.floor_at`, `Collide.floor_near`). A deck between two points
hides one from the other (`WayRound`). No pole stands on a deck.

Raised ground has edges. `world/ledge_audit.gd` walks every one and reports
where a body could step off it or walk in under it: a wall, a rail, stairs or a
building has to stand there. Water is left out. `world/layout_audit.gd` calls it for
every layout.

## Validation

Everything `validateTownMapV2` checks, plus: kinds exist, ids are unique
across all solids and loose props, props lie inside their district. Every error is
collected with its context, so one load reports all of them.
