# Spec: the bosses

Status: draft 2, 2026-12-22 (decision 40, backlog 66). La Gavina and El
Gegant are built in grey box, all three parts, and await a feel play
(decision 41: together, later). What they share is `sim/boss_sim.gd`; each
is a sim, a view and a mission in `data/bosses/`.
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
loses in about 40 s; a bout replays to the same hash. Not built yet: her
films, her sounds and her place on the map.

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
who does nothing loses in about 30 s; a bout replays to the same hash. Not
built yet: the same as for La Gavina.

## Order of work

1. The boss grammar in the sim (parts, telegraphs, wear, what the human
   does), and La Gavina in grey box on Barceloneta's sand, with a bot that
   wins and one that loses. Done.
2. Santtu plays the grey box. The lift is fun or it is cut.
3. Her body, her films, her sounds, her walk on the map.
4. El Gegant on the same grammar, in grey box. Done, ahead of the play
   (decision 41).
