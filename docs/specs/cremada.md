# Spec: Night of the Burning Demon (Badalona's festival walk)

Status: draft 1, 2026-12-27 (backlog 84). On the night of 10 May, before Sant
Anastasi, Badalona burns a Dimoni on the beach at the end of the Rambla, to
music and under fireworks. The custom is from 1940, after a story of 1785 about
sailors who burned a figure there (ca.wikipedia.org, "Cremada del Dimoni").
Ours is made up in the same spirit: no real year's Dimoni, sponsor or colla.

## What it must do

1. **A walk of its own.** `data/missions/badalona_cremada.json` has
   `"festival": "cremada"` and night light: from the square down Carrer del
   Mar, under the railway, along the promenade and down to the sand. It is
   never the barri's first walk, and nothing below is there on another day.
2. **Devils with sparks (`sim/cremada_sim.gd`).** One dances round each
   `diable_N` anchor. When a human comes within `NOTICE`, or a dog within
   `ASKS`, the fork goes up: so a dog can have a shower to themselves with
   their human at the far end of the leash. `RAISE_TIME` of warning, with a pulsing disc on the ground as wide as the
   sparks will fall. Then `SHOWER_TIME` of sparks within `REACH`, and `REST`
   before the next.
3. **What the sparks do.** A human well under them (`EDGE` in from the rim) drops back and the phone takes
   one crack, at most once a shower. They do a dog no harm: `DANCED_TIME`
   under them counts as a dance (goal kind `sparks`, `count` of them).
4. **What the leash does.** A taut leash across a devil's shins sits them down
   for `SIT_TIME` and the fork goes out. It scores as a tumble does with the
   big-heads.
5. **The drones.** When a human comes within `NEAR` of the Dimoni, 500 drones
   go up off the beach and draw over the sea for `SHOW_TIME`: a human on a
   phone with a dog on a leash, a paw, a boat under sail, and the Dimoni's face,
   which rains sparks. The real night has had a drone show beside the fire and
   the fireworks since 2024 (naciodigital.cat, 10 May 2025). Ours draws its own
   figures (`view/drone_figures.gd`). The sea is behind the camera, so the look
   button turns to it (`look-at.md`).
6. **The Dimoni burns.** He is lit as the last figure rains, burns for
   `BURN_TIME` and falls in. A dog within `SEEN` as he does has watched it
   (goal kind `cremada`). The human stands on the sand till then (`waits`), so
   that nobody is home before the end of the show.
7. **Who has come to see it.** Anchors of kind `watch` are people who stand
   there only at a festival: two arcs round the fire, open where the walk
   comes in.
8. **How it looks.** Devils in red with horns, a tail and a fork with three
   crackers. The Dimoni's paint goes black from below, glows where the fire has
   got to and opens in holes; his light reaches the sand and the wall. Rockets
   open over the town as he is lit and as he falls in, and light the streets.

The view reads the sim and never writes it. The state is in the hash.

## How it is checked

`tests/unit/test_cremada.gd` for the rules above, the mission bot
(`tools/mission_bots.gd`) for the walk, `tools/drives/badalona_cremada.json`
for the look.
