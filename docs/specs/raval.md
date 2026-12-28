# Spec: El Raval

Status: built, 2026-12-25 (decision 50, backlog 78); the Rambla redrawn the
same day from the city's aerial photograph, awaiting his look. The
fifteenth barri. Santtu: "you can simultaneously start working on the next
level, Raval, I guess."

## What it is

The other half of the old city, across the Rambla from the Gòtic: tall narrow
streets with the washing out, half the shutters down and every one of them
tagged; a museum as white as a tooth over a square that belongs to skaters; a
Gothic hospital that is a library now, orange trees in its courtyard; a wide
new Rambla cut through the middle, palms and benches; a church a thousand
years old that was in the fields when they built it.

Real places keep their names. The museum is "the white museum": its own name
is a brand. Shops, stalls and whoever runs them are made up.

## The map

160 x 232 m, on the level, open to the south, north at the top.

- **Plaça dels Àngels** (north): dark granite under the white museum, waxed
  ledges, and the skater's line, dashed along the stone.
- **Carrer dels Àngels and Carrer del Carme**, down to the hospital.
- **The old hospital**: in by its north passage, the fountain and eight orange
  trees, out by the south.
- **Carrer de l'Hospital**, with the barber and the spice stall.
- **The Rambla del Raval**, as it is: a lane down either side under plane
  trees, a kerb and a strip of sand, and between them a walk of narrow
  pinkish stone with palms along both its edges, a grove of them at each end
  and the big bronze cat toward the south.
- **The round hotel** east of it: an oval tower in a skin of metal mesh, on
  its own square of concrete slabs with terraces under strings of bulbs. A
  business, so it has no name here. After dark its rooms light the mesh from
  behind and the colors drift (`world/round_hotel.gd`).
- **Carrer de Sant Pau** and the little church, south-west.
- **The long streets**, one down either side, for the third walk: Riereta and
  Robador. Each stretch of them bends its own way (`gotic.md`, Its lanes), and
  so do Carme and Hospital; the old hospital's walls bend with them.

## The cat

Fernando Botero's bronze stands at the bottom of the Rambla: as long as a van,
as round as a barrel, with a very small face that has seen everything. Ours is
sculpted by a script (`tools/sculpt/statues.py`), cartoon like the rest of the city, on
Santtu's word that his lawyer clears the statues (decision 53). A dog may
sniff it and mark it. It is also **El Gat**, the barri's boss (`bosses.md`):
once the Raval is stamped, one sniff too many and he gets up.

## After dark

The second walk, *Up through the Raval*, is a night walk (`"light": "night"`,
`look.md`): the cat lit from the ground, the hotel glowing, shops half shut
and the terraces full.

## The skater

`sim/skater_sim.gd`, after PoLR 1's. Up and down one line, whoever is on it.
They wait at an end, tap the tail for 1.1 s, and ride. **What a leash across
the line does depends on how high it hangs there:**

| Height at the line | What happens |
|---|---|
| under 0.13 m, on the ground | they roll over it |
| up to 0.66 m | they ollie it: the goal. Each third one is a kickflip, and they say so |
| higher | it takes them down, and the human with them (a crack where traffic breaks the phone) |

A leash is low at a dog's collar and high at a human's hand, so the dog sets
the bar by who stands nearer the line. A human on the line is knocked down,
leash or none. A dog on it is jumped.

The line is chalk while they wait and amber while they come, so its danger is
seen from across the square.

## Checks

A leash on the ground, a low one and a high one do what the table says; they
call before they ride; the map and its three walks audit clean; bots play the
walks and the Llista.
