# Spec: the Barceloneta

Status: grown, 2026-12-26 (decision 55), awaiting his look and a feel play.

## What it is

A fishermen's quarter drawn with a ruler: thin blocks, thin streets, the sea at
the end of every one of them. The dog smells the harbor, the market and the
fryers at once and wants all three.

Real places keep their names. The cubes and the fish on the beach are after the
real sculptures, simplified; the stalls and the bars are made up.

## The map

242 x 285 m, level but for the beach. The sea at the bottom, the harbor on the
left, as Barcelona draws it.

The beach, the promenade, the square, the church and the first market are where
they were, so the first two walks, the kite, La Gavina's bout and the Llista are
the same. New round them:

| Where | What |
|---|---|
| The harbor side | Passeig de Joan de Borbó with its palms and terraces, sailing boats at their berths, the Palau de Mar in brick |
| Out in the harbor | the fishermen's dock: two boats, crates, the clock tower |
| Where the beach begins | the cable car's tower, 40 m of lattice, and a breakwater |
| North of the square | the grid: eight thin blocks between thin streets |
| East of it | the market under its bent roof, on a square of its own |
| On the sand | the leaning cubes at one end, the golden fish at the other |

Over the harbor the pale city goes on (`docs/specs/skyline.md`).

## The third walk

*From End to End* used to follow the beach. It now goes up the harbor side to
the mouth of the dock, through the grid to the market and home down Carrer de
Sant Carles: 494 m. It turns at the mouth and not out on the dock, because the
human heads straight for the next corner: pulled past the mouth, they pushed at
the quay's rail to get there and never came loose.

## Small scenes

Four, one or two to a walk, in place of plain sniffs and digs
(`docs/specs/street-scenes.md`): the cook and his sardines by the beach bar and
the father asleep on the sand (*A Day at the Beach*), the fisherman's sandwich
at the dock's mouth (*From End to End*), and the couple taking their picture
(*The Beach at Sunset*).

## How it is made

- `tools/gen_barceloneta.py` writes the layout; never edit the JSON by hand.
- `world/port_town.gd`: the warehouse, the clock tower, the cable car's tower,
  the market and its stalls, the boats, the cubes and the fish. Windows and
  doors are `world/openings.gd`.
- The palms on the quay stand 4 m from the walk. At 7 m, wrapping one dragged
  the human into it.

## Checks

`tests/unit/test_barceloneta.gd`: the layout and route audits.
`tests/unit/test_barri_size.gd`: the size, and what the third walk passes.
`tools/mission_bots.sh` plays all three walks.
