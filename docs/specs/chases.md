# Spec: the chases

Status: draft 1, 2026-12-25 (decision 51, backlog 77). La Neteja is built
in the Gòtic and awaits Santtu's play: is it fun, is it hard enough, does it
look right. The others wait for that. PoLR 1's ten chases are in
`docs/research/2026-12-06-polr1-content-catalogue.md`, section 2.

## What is new in it

PoLR 1's chases were a run: a dog pulls, a machine follows. Santtu asked for
a fresh mechanic, so here **your human slides**.

The street sweeper wets the paving ahead of itself. Your human, eyes on the
phone, slides on wet soles, and the leash tows them behind the dog like a
skier. They keep their speed, swing wide on the corners and go where they were
going until something stops them.

- **The water is the only speed there is.** Dry, a human is towed at about
  half a meter a second; wet, at 14 km/h behind a running dog and 23 behind
  one who sprints. The water reaches 14 m ahead of the brushes. So you outrun
  the machine by staying just in front of it, and a pair that gets too far
  ahead stands on dry stone until it comes.
- **They are a pendulum.** She picks the side of the street; they arrive there
  a second later. Reading the bins ahead is the game.

It carries over: mud for the boars, scree for the mad goats, a runaway cart
for the Dimoni's float.

## Rules

1. **Narrow streets, never a square.** Santtu, 2026-12-25: "It looks good on
   a narrow street, but why is it chasing them on a plaza also?" In the open
   there is nothing to squeeze past. Each chase has a way of its own: anchors
   `chase_*` in the layout, a house within 7 m on either side but for a
   crossing (a check). In the Gòtic: up Carrer de Colom, along Ferran, down
   Escudellers. Any barri with such streets can have it, "early in the
   morning": a record in `data/chases/` and those anchors.
2. **Dawn, and nobody up.** `"light": "dawn"` and `"quiet": true` in the
   record: no walkers and no traffic, but the bins are out.
3. **It starts 14 m behind** and revs for 2.2 s. It runs at 4.0, 4.6 and
   5.1 m/s, by part, half as fast again when it is left behind.
4. **Two hired scooters lie in the street,** 36 % and 64 % of the way along.
   Each jams it for 5 s: a rest, and the place a lost chase goes on from (R).
5. **Bins and sacks** stand in rows every 9 m. A human who hits a bin loses
   two thirds of their speed; a sack bursts and costs next to nothing.
6. **A bin the leash pulls over goes under the brushes and chokes them** for
   1.7 s. She on one side, them on the other: that is the counter.
7. **The brushes** scrub whoever they reach, crack the phone and throw them on
   ahead. Someone stuck in a corner out of their reach is hosed out of it. It
   never leaves anyone behind. A wall hit at over 16 km/h costs a crack too.
   Three cracks end it, as on any walk.
8. **Goals:** three bins fed to it, 8 seconds in the spray by the brushes,
   20 km/h. All three ask for the risk; getting home is one star.
9. **It is on the map** where a boss would be, once its barri is stamped.

## The camera

`view/camera/chase_rig.gd` backs away up the street 11 m in front of the
pair and looks back past them at the machine. It keeps to the middle of the
way, so no house comes between. Toward the camera is always onward, round
corners too: the held control frame (`camera.md`) is let go here.

## How it looks and sounds

`world/sweeper.gd` and `view/sweeper_view.gd`: a machine twice a human's height, in cream
and teal, "NET I POLIT" (neat and tidy) on its sides and no city's badge. Its
headlamps are eyes that follow whoever is last, under a scowl; the brush below
them is a moustache. The street shines where it is wet, with suds near the
brushes (`view/shaders/wet_street.gdshader`). A small diesel with bristles on
stone, a grind when it sticks (`view/sound/sweeper_synth.gd`).

## Not yet

- A film as it wakes. The other barris: the bot gets the machine home on
  eleven barris' ordinary walks, so what each needs is a way through its own
  narrow streets.
- The brushes winding in a leash that touches them.

## Checks

`tests/unit/test_chase.gd` and `tests/scenario/test_la_neteja.gd`: five kinds
of dog get home in under 100 s and a bold one wins three stars; one who does
nothing is swept three times; a lost chase goes on from each jam; the camera
sees both of them at five places. Shots in `tools/drives/la_neteja.json`.
