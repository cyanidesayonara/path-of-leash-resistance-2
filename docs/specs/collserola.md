# Spec: Collserola

Status: built, 2026-12-25 (decision 50, backlog 78), awaiting his look; the
boars' chase is not. The fourteenth barri and
the first with no street in it: the forest behind Tibidabo, one FGC stop
further on. Santtu: "We could also have the wild boars chase you in
Collserola."

## What it is

The valley of the Pantà de Vallvidrera, an hour's walk from the Rambla and
another world: holm oaks and pines, dirt paths with log steps, a reservoir
from 1864 behind a little dam, a spring people fill bottles at, an old
masia, and wild boars who have learned what a picnic is. The place names are
the real public ones; whoever sells or drinks anything is made up.

It must not look like any barri before it: no facades, no paving, the
light green and broken by leaves, and trees close enough to wind a leash
round at every step. A forest is what the rope is for.

## The map

170 x 150 m, open to the south, two levels, the reservoir's 2.2 m over the woods.

- **The station** (south): the FGC halt, its shelter and the foot of the path.
- **The clearing**: picnic tables, a spring, bins the boars know about.
- **The masia**: a stone farmhouse and its yard, west.
- **The reservoir** (north): still water, a dam one can walk along, reeds,
  the forest all round it.

## What it must do

1. **A forest, not a tabletop.** A style with `"woods": true` has no plinth:
   wooded slopes rise behind it on the west, north and east, with the church
   and the tower on the ridge above, and fall away to the south.
2. **The boars** (`sim/boar_sim.gd`): a sow and four young, nose to tail
   behind her, on a round between the bins and the oaks. Alone they root
   about. Within 5 m of a dog or a human she stops, faces them and snorts
   for 1.4 s: the warning. Then she charges in a straight line, once, and
   goes back to her young. A human she reaches is bowled over (a crack where
   traffic breaks it).
   - **A bark** in the warning calls it off, and they trot away: Pep's trait
     (`dog-traits.md`), and beside a tree she still barks rather than mark.
   - **A taut leash** across her line trips her: she sits down and thinks.
   - Getting out of her line is enough. She does not turn.
3. **The forager**: a man bent double with a basket, who has noticed neither
   the boars nor you. He is a post to the leash, and he lifts his basket.
4. **Rovellons**: mushrooms under the pines; a dog digs one up. Three to a
   walk.
5. **Squirrels** go up the nearest trunk as she comes, and swear at her from
   there. Drawing only.
6. **Three walks and a Llista**, as every barri has. The FGC line opens it
   with Tibidabo's stamp.
7. **Later: the boars' chase** (backlog 77), down a narrow path between banks,
   in the mud of a morning after rain, on the slide of `chases.md`.

## Checks

The layout and its routes audit clean; the boars warn before they charge, are
barked off, are tripped, hit once and go back; the bots play the walks and the
Llista to the end; the woods rise behind and never stand before the view.
