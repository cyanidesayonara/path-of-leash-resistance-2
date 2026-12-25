# Spec: the bosses

Status: draft 4, 2026-12-22 (decision 40, backlog 66). La Gavina and El
Gegant are built, all three parts, with their bodies, films and sounds, and
await a feel play (decision 41: together, later). What they share is
`sim/boss_sim.gd`; each is a sim, a view and a mission in `data/bosses/`.
PoLR 1's fights are the base (its `docs/BOSSES.md`; ours in
`docs/research/2026-12-06-polr1-content-catalogue.md`, section 1).

## What a boss is

An animal much too big for the street, awake because a dog went past. Your
human has not noticed. The leash is the weapon.

1. **It wakes** in a short film, and your human stops short of it: "Not
   past that."
2. **Part one:** two attacks, each telegraphed 0.8 s ahead by a shape
   filling on the ground (`docs/specs/hazards.md`). A miss costs it.
3. **Part two:** the big move, its own and no other boss's.
4. **Part three:** the leash ties it up, then a nose on its nose settles it.
   Nobody is hurt.
5. **Every counter is something the leash already does:** taut across its
   path, wound round a post, a whirled human, a plant.
6. **The place matters.** Two or three things in the arena change the fight.
7. **Every dog can win,** and the bots prove it. A lost fight restarts at
   the part it was lost in: R, on a whole phone, and the card says so.
   `--part=2` starts there
   (`tests/scenario/test_boss_retry.gd`).
8. **At most one fight a barri,** on a walk of its own that opens once the
   barri is stamped. No boss stands in the way of the map.

## Who

| Boss | Where | The big move | Waits on |
|---|---|---|---|
| **La Gavina**, the gull (new) | Barceloneta | takes hold of your human and flies | nothing |
| **El Gegant**, the festival giant (new) | Gràcia, at the Festa | asks your human to dance | nothing |
| **El Drac** (PoLR 1) | Park Güell | the slither through the columns | the lawyer (decision 34) |
| **El Gat** (PoLR 1) | the Raval | the pounce, onto a taut leash | the lawyer, and the barri |
| **Els Lleons** (PoLR 1) | Port Vell | the double rush; one lion a player | the lawyer, and the barri |

La Neteja, the street sweeper, sits where a boss would on the map but is a
chase, not a fight (`docs/specs/chases.md`).

El Mamut and La Lleona come after these, if they do: the Ciutadella and
Girona are not on the map yet.

The statues are Barcelona's, so they fall under decision 34 until the
opinion says otherwise. El Gat is the hard one: the bronze cat's sculptor
died in 2023 and the work is in copyright. The question for the lawyer is
whether a fat cat of our own, under that name, in that street, is enough.

## La Gavina, first

Barceloneta has gulls that take sandwiches from people's hands. This one
takes the hand.

Why first: she is nobody's sculpture, her barri is built, and her big move
is the one thing a flat game could not do.

- **The dive** (part one). A ring fills on the sand where the dog stands,
  or where the human is about to be. Be elsewhere, and keep them elsewhere:
  a plant stops them short of it. If the leash is taut across the ring, she
  lands on it and trips.
- **The wing beat** (part one). She lands and beats her wings: a cone of
  wind and sand that pushes a dog and a human towards the sea. Plant. Then she is out
  of breath, and a boop counts.
- **The lift** (part two). She takes your human by the head and climbs. They
  go up on their toes, then off them, still scrolling. Whatever
  holds her back tires her: a plant, the net, and a turn round a post twice
  as fast. Two lifts won end the part. Lose one, and she drops them in the
  sea.
- **The end** (part three). Worn out, she stands on one leg on the sand,
  and your human finally looks up, to film her. Two turns of the leash
  round the leg, then a nose to the beak. She gives back a sandwich.
- **What it costs:** three cracks, as any walk: one when she lands on your
  human, one when they end up in the sea.
- **The arena:** the volleyball net and its posts. After the feel play,
  windbreaks to hide behind and wet sand where a plant slides.

Each dog fights her differently for free: Mochi is the anchor she cannot
lift (built: he gives up no ground at all), Tito will go up with the human.

Checks: `tests/scenario/test_la_gavina.gd`. A bot that reads her wins with
three stars as Millie, Mochi, Tito and Pipa, in about 45 s; a dog who does nothing
loses in about 40 s; a bout replays to the same hash. A boop, a
wind and a dive are where her body shows them.

## El Gegant, second

The Festa's giant is papier-mache on a frame. Tonight nobody is inside.

- **The charge** (part one). A lane fills on the ground through the dog, or
  through where the human is about to be, and he runs down it. A taut leash
  across the lane, one end on each side, takes his feet. So does a
  lamppost, a tree or the kiosk, if you stand so that it is on his way.
- **The twirl** (part one). A ring fills round him, then the robe flies
  out and anyone in it is bowled over. He comes after you as he spins. Then
  he is dizzy, and a boop counts.
- **The dance** (part two). He bows to your human, takes their hand and
  waltzes them round. They go on scrolling. Arrows on the ground show which
  way. Run round the same way, faster: six tenths of a turn ahead and he
  trips over his own hem. Two won end the part. Nine tenths behind and the
  leash has wound you in, at the price of a crack. The gull wants you to
  hold still; he wants you never to.
- **The end** (part three). He sways, and your human looks up to film. Wind
  the leash round him, he bows, and his nose comes down to dog height.
- **The arena:** the south half of Placa de la Vila, its lampposts, trees
  and kiosk, and the Festa's crowd walking through. He is the parade's
  giant, so the parade is one short while he is out.

Checks: `tests/scenario/test_el_gegant.gd`. A bot that reads him wins with
three stars as Millie, Mochi, Tito and Pipa, in about 45 s and the walk home; a dog
who does nothing loses in about 30 s; a bout replays to the same hash. His
bow is where the sim has his nose.

## Films

Two a boss, about ten seconds each, on the ground the fight is fought on and
with the dog who is on the leash (`docs/specs/cutscenes.md`, On location):
`data/cutscenes/<boss>_wakes.json` and `<boss>_settled.json`, started by
`app/session_films.gd`.

- **La Gavina wakes.** Your human walks up the beach with a phone in one hand
  and a sandwich in the other. Then without a sandwich. They walk on.
- **La Gavina, settled.** She bends down and puts the sandwich in front of
  the dog, who takes it. Your human is filming.
- **El Gegant wakes.** He stands in the plaza. The dog noses his hem: "Nobody
  in there." He leans down to see whose nose it is.
- **El Gegant, settled.** Nose to nose; then he straightens up, has a turn by
  himself, since nobody else will, and is papier-mache again.

The first plays before a fight from the beginning, once: not at R, not at
`--part=2`. The second plays 0.9 s after the last boop, and then you walk home.
A drive, a replay and a shot have neither. In co-op they show one pair.

His bow, in the film and in the fight, sinks him into his robe and bends him
at the belt, with his head up, so his nose is where the sim has it (it was
1.5 m up and 3 m ahead).

## What it sounds like

`view/sound/boss_synth.gd` makes the sounds, `view/sound/boss_audio.gd` plays
one as each state of the sim begins. **Every attack has a warning of its own,
as long as the warning is,** so the fight can be read by ear:

| Attack | Heard first |
|---|---|
| the dive | a whistle that falls onto the ring |
| the wing beat | a breath drawn in |
| the lift | her cry |
| the charge | a blast on the gralla |
| the twirl | a ratchet, winding up |
| the dance | three polite notes |

The dance is a waltz of two turns of his, and goes up to a third faster as the
dog gets ahead. The music is at two thirds in a fight and full in a warning.

Checks: `tests/scenario/test_boss_sounds.gd` (both fights won by the bots,
every sound heard, none alike), `tests/unit/test_boss_films.gd` (the films
read, nobody and no camera inside anything), and the `la_gavina` and
`el_gegant` drives.

## How they look

- **La Gavina** (`view/gull_body.gd`, `view/gull_plumage.gd`): a
  yellow-legged gull, about the height of your human, with down on her and
  every feather of her wings its own. The wings have an arm, a forearm and a
  hand, so they fan as they open and stack along her flank as they fold. A
  bill that opens, a red ring round a pale eye and a lid that will not be
  argued with. Knocked down, she sits, feet out.
- **El Gegant** (`view/gegant_figure.gd`): varnished papier-mache, the paper
  strips showing close up; a carved face, hair and beard; a brocade robe with
  the mesh window a carrier looks out of, ermine, a sceptre, and a paw print
  on his chain. The Festa's giant is the same figure, with a pair of
  espadrilles under the hem. The boss has none: nobody is in there.
- One figure each, in the fight, the films and the Festa. Neither is a
  portrait of a real giant or anybody's statue (decision 34).
- Their small parts are welded by finish (`Carved.weld`): about 40 draws for
  the giant, shadows included, where there were 380.

## On the map

A barri's boss is `"boss"` in `data/network.json`. It wakes when the barri is
stamped: the results card says something is awake there, its badge appears by
the station (a red ring that will not keep still), and it is the last of the
barri's walks, on the map and in the walks menu. Settled, the badge has a
star. Its stars count toward the total; it stamps and opens nothing, and is
not one of the barri's walks in "2 of 4 walks". `--unlock=1` wakes both. The
metro brings the dog to it without the barri's arrival film: it has its own.

Checks: `test_progression.gd` (every boss has a barri and holds up no stamp),
`test_transit_map.gd` (asleep, awake, picked, settled), and the `menus` drive,
which also expects every open menu to fit the screen.

## Order of work

1. The boss grammar in the sim (parts, telegraphs, wear, what the human
   does), and La Gavina in grey box on Barceloneta's sand, with a bot that
   wins and one that loses. Done.
2. Santtu plays the grey box. The lift is fun or it is cut.
3. Their films and sounds, their final bodies and their places on the map.
   Done, ahead of the play (decision 42).
4. El Gegant on the same grammar, in grey box. Done, ahead of the play
   (decision 41).
