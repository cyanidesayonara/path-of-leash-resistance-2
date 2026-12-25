# Spec: L'Eixample, the superilla and the Passeig de Gràcia

Status: built, the Passeig awaiting its feel play, 2026-12-25 (decisions 43 and
46). The barri had wide streets and nothing to look at. The superilla is
greener now and the street everyone comes to see runs along its east side.

## The Passeig de Gràcia

Made by `tools/gen_eixample.py`, east of the superilla at the end of Consell de
Cent: a 16 m carriageway between two wide pavements of the hexagon tile
(`hex`, `docs/specs/barri-style.md`, Ground) under plane trees.

| Building | Where | Drawn by |
|---|---|---|
| Casa Batlló, the house of bones | west side, looks east | `world/passeig_houses.gd` |
| Casa Amatller, the stepped gable | against it, on the corner of Consell de Cent | `world/passeig_houses.gd` |
| La Pedrera, the stone quarry | over the way, seen from the superilla at the end of the street | `world/pedrera.gd` |

They follow photos and the real order along the street, at about three quarters
of their real height. The quarry really stands five blocks up; here it closes
the view down Consell de Cent.

- **Casa Batlló:** five arches on thick legs, a row of yawning windows with
  bones for columns and leaded roundels, an oriel at each end, a swelling wall
  of broken tiles, balconies like masks, a roof of scales from rose to sea blue
  with a spine of glazed balls, the round tower and its fat cross.
- **Casa Amatller:** pointed doors, a gallery of six arches, the long iron
  balcony, pale scratched plaster, and a gable of blue and cream tiles going up
  in steps with a red edge.
- **La Pedrera:** one smooth skin over a grid. Each floor's brow dips and lifts
  on a wave of its own, the windows are worn into it, the balconies are tangled
  black iron, the attic is paler and set back with arrow slits, and the twisted
  stair heads and helmeted chimneys stand on the roof.

The benches of broken white tiles with an iron lamppost growing out of them are
the variant `passeig` of a bench and of a lamppost
(`world/passeig_furniture.gd`).

A landmark's walls keep to its parcel's collider at body height, which
`LayoutAudit` checks both ways.

## The superilla

Two sand gardens either side of the lamp, flower beds and young trees where the
cars were, more and bigger planes, terraces on Enric Granados and at the
corners, and a table for the chess players the Llista sends you to find.

## Walks

The third walk is now "El Passeig de Gràcia": along Aragó, up the Passeig past
the houses, back by Consell de Cent and up Enric Granados. The other two are as
they were.
