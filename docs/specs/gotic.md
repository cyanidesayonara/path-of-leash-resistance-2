# Spec: the Barri Gòtic

Status: grown, 2026-12-26 (decision 55), its lanes bent the day after; awaiting his
look and a feel play.
The first barri to be made the size of the others.

## What it is

Two thousand years on top of each other in streets a scooter barely fits.
Everybody in it is looking for the cathedral and has walked past it twice.

Real places keep their names. The shops, the bars and the stalls are made up,
and the round mosaic in La Rambla is our own drawing.

## The map

242 x 260 m, level. The map lies as the city's does: the sea at the bottom,
La Rambla down the left side.

What was there from the start is where it was: Plaça Reial, Carrer de Ferran
and the alleys between them, so its first two walks are the same walks. New
round it:

| Where | What |
|---|---|
| La Rambla, nearly twice as long | the Boqueria's gate with its fan of colored glass and a lit hall behind it, the Liceu, a round mosaic in the pavement, the Canaletes fountain, and houses down the Raval's side |
| Pla de la Seu, at the top | the cathedral, its cloister with the pond, and two towers of the Roman gate |
| Carrer del Bisbe | the bridge over it; one door on, a courtyard with four columns of the Roman temple |
| Plaça Sant Jaume, in the middle | two palaces that have disagreed across it for centuries |
| Tucked away | Sant Felip Neri, El Call, Plaça del Rei |
| Between those and La Rambla | Plaça del Pi with its church and its pine |
| Toward the sea | two small squares with terraces |

Not in it: Plaça Catalunya, the Columbus column, La Mercè and what is across
Via Laietana (Santa Maria del Mar, the Palau de la Música, Santa Caterina).
The first few belong to Port Vell and the last to the Born, barris of their
own (`docs/WORLD_MAP.md`).

## The third walk

*Hidden Alleys* used to go round Plaça Reial again. It now goes up
to Plaça Sant Jaume, under the bridge, past the temple and the cathedral, and
home by Sant Felip Neri: 387 m, nearly all of it ground the others never see.

## Its lanes

Laid by the Romans, then by nobody. Each lane has a line of its own, so you turn a
corner and cannot see where it goes: Colom swings out and back, the Bisbe curves away
under its bridge, El Call twists all the way along, and Palla and Pietat are one slow
bow each. Carrer de Ferran was cut straight in the 1820s and is nearly that. The
landmarks and Plaça Reial stand square, so a lane widens past a church and closes in
again after it. How: `docs/specs/layout.md`, Bends.

A house in the camera's way turns see-through, which in lanes like these is often. It
has a floor of red tiles then (`world/house_floors.gd`), in every barri.

## How it is made

- `tools/gen_gotic.py` writes the layout; never edit the JSON by hand.
- `world/gotic_town.gd`: the cathedral, the cloister, the Roman towers, the
  bridge and the temple's columns. `world/rambla_town.gd`: the market, the
  opera house, the mosaic and the fountain.
- The cathedral is finished on every side a walk passes: leaded windows, a round
  end with buttresses on Plaça del Rei and dogs for gargoyles. What is behind the
  front stops short of it (`SKIN`), or two walls on one plane flicker.
- The bridge (`stone_bridge`) hangs over the street: nothing below touches it,
  and it fades when it is between the camera and the dog.
- No street here is a dead end, so a chase always has two ways out.

## Checks

`tests/unit/test_gotic.gd`: the layout and route audits.
`tests/unit/test_landmarks_dressing.gd`: windows on all four sides of the cathedral.
`tests/unit/test_barri_size.gd`: the size, and that the third walk passes the
bridge, the temple and the cathedral.
`tools/mission_bots.sh` plays all three walks.
