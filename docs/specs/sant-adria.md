# Spec: Sant Adrià, the Three Chimneys

Status: built, awaiting its feel play, 2026-12-25 (decisions 43 and 48). The
eleventh barri: a closed power station on the beach where the Besòs meets the
sea, and the muralist of PoLR 1's walk 25.

Two places are called the Three Chimneys. This is the big one, the thermal
station of Sant Adrià de Besòs, shut in 2011 and nearly 200 m tall. The brick
ones on the Paral·lel, where PoLR 1 had its muralist, are another place and
belong to the Poble-sec.

## What comes from PoLR 1

| PoLR 1 | Here |
|---|---|
| The muralist who shakes her can and sprays across the walk | `sim/spray_sim.gd`, the goal kind `spray` |
| Painted walls along the works | the kind `mural_wall` |
| A dog who comes out another color | `SpraySim.dyed`, drawn by `view/spray_view.gd` |

## The building

From photos and the plan, a little over half its real height so that the camera
can still find a dog beside it. `world/power_station.gd`:

- **Three silos** of board-poured concrete, round, 25 m across and 48 m high,
  each split from top to bottom on both sides so its rusted floors show. A
  solid ring closes the split at the foot, which is where the graffiti is.
- **Square heads** jut out of each silo near the top, left and right, with a
  drum inside. One footbridge joins the first silo to the second.
- **A flared chimney** on every silo with a ladder of slots up it, a collar and
  a steel tube with red and white checks.
- **The turbine hall** on the sea side, two long strips of windows, most of
  them broken, barred or bricked up.
- **Round about it**: two domed oil tanks, lattice masts, a brick gatehouse,
  a blue gate, sheds.

It is left as it is: rust washed down the concrete, graffiti as high as an arm
reaches (`world/shaders/graffiti.gdshaderinc`, made-up letters and nobody's
tag), a cracked yard (the paving `yard`), grass and rubble all over it and dune
grass along the beach (`world/wild_weeds.gd`).

## What it must do

1. **The muralist runs by the clock.** Anchors `spray_zone` and `spray_can`.
   She stands back and looks for 3.4 s, shakes the can for 1.8 s and sprays
   across the walk for 1.6 s, whoever comes. It depends on the tick alone.
2. **The warning is heard and seen**: the can rattles and the ground where the
   cloud will be is ringed before it is sprayed.
3. **A human in the cloud** (1.7 m) gets a faceful, reels 2.4 m back and the
   phone takes one crack. **A dog in it** comes out her color, and that is all.
4. **The goal `spray`**: `count` bursts (default 1) gone off with a human
   within 4.5 m and nobody human in them. Holding them back and hurrying them
   through both count.
5. **The silos are seen from anywhere** in the barri: no visibility range on
   anything over 30 m. One between the camera and the dog fades.
6. **The skyline** has no Three Chimneys here, since they stand here. From
   Badalona they are down the coast with the same outline
   (`docs/specs/skyline.md`).
7. **Three walks and a Llista**: Sota les Xemeneies, Del Mar a l'Avinguda and
   On Acaba el Besòs. The R1 opens it from Poblenou and goes on to Badalona.

## The map

260 x 185 m, open to the south, the river along its west side. From north to
south: the avenue with its flats, the fence and its two gates, the switchyard,
the three silos, an alley, the hall, the painted walls where the muralist
works, the ledges, the promenade, the beach.

Nothing stands where the walk's line meets the inside of a corner: the west
gate opens right up to the gatehouse, because a fence end beside it made a
pocket that a human pulled by a dog in a hurry could not get out of.

## Nobody to meet yet

All nine dogs have a barri (`docs/BACKLOG.md` item 75).

## Tests

- `tests/unit/test_sant_adria.gd`: the walks load, the map audits clean, the
  silos stand far over the flats with their heads out on both sides, nothing
  grows in a wall, the muralist's round and what a faceful does.
- `tests/unit/test_collider_audit.gd` builds every new kind in every style.
- The mission bots play the three walks and the Llista.
- Drive `tools/drives/sant_adria.json`.

## For the feel play

- Do you hear the can before you see the cloud?
- Is under the chimneys as big as it should be? Can you still see your dog?
- Is 3.4 s to get past her fair with a slow dog?
- Is it run down enough, or too much?
