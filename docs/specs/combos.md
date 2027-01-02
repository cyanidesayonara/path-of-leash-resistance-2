# Combos: the leash's verbs scored as tricks

Backlog 53, decision 29. A barri is played like a skateboarding game of
old: the leash's verbs are the tricks, and tricks done close together
chain into a combo worth more than its parts. Prior art: IDEAS.md's chaos
combo (wrap, whirl, fling, banked with the phone intact) and PoLR 1's
combo (`systems/combo.gd`, a 4 s window; its trick review,
`../path-of-leash-resistance/docs/trick-review.md`).

## The tricks

Each is read from what the sim already does; the combo changes nothing it
watches. Per pair: a trick is the pair's own.

| Trick   | When it lands                                                     | Points |
|---------|-------------------------------------------------------------------|--------|
| WRAP    | the leash, its nearest contact a pole, coils to whirl-ready (WhirlSim.ARM_TURNS, the coil the whirl itself measures), and again at every further whole turn | 100 |
| WHIRL   | the human starts whirling round a pole                            | 250    |
| FLING   | a flung human comes to a stop without a hard fall                 | 400    |
| SCATTER | the pair's dog bursts a pigeon flock (a human bursting it scores nothing) | 150 |
| SNACK   | the pair's dog eats something off the street (`street-life.md`)   | 50     |
| TUMBLE  | the pair's leash, taut, sits a big-head down (`festa-de-gracia.md`) | 200    |
| DUNK    | the pair's human goes from dry to afloat in the sea (`swimming.md`) | 300 |
| MAYPOLE, SYNC WHIRL, TEAM SAVE | two pairs together, to both (`coop.md`) | 450, 550, 600 |
| BUSTED, PUPPY EYES | the same | 700, 350 |
| TREASURE | she digs up what is lost in the barri (`buried-find.md`) | 400 |
| SARDINE, SAND NAP, GUARD DOG, PHOTOBOMB | she wins a small scene (`street-scenes.md`) | 300 each |

A wrap is the coil the dog winds: while the human whirls, flies or
settles after a fling, the coil the whirl unwinds is the whirl's own and
counts no wraps; the count picks up from what the whirl leaves. The same
holds while the rope's nearest contact is not a pole (a bench, nothing):
a contact that flickers adds no wraps, only a coil wound further does.

A repeat of a trick already in the chain is worth half as much as the last
one of its kind (100, 50, 25, ...; never under 10): a chain is a mix, not
the same trick over and over.

## The chain

- A trick starts a chain or adds to it: the chain's **points** grow by the
  trick's worth and its **multiplier** by one.
- The chain stays open for a **window** of 4 s after its last trick
  (PoLR 1's). While the pair's human whirls or flies the window is held: a
  whirl is one move, however long.
- When the window runs out, the chain **banks**: points times multiplier
  go to the pair's score.
- A **crack** loses the chain: any knock to the pair's phone (a bump, a
  hard fall from a fling, a hazard hit, the Gegant's skirt) drops the
  chain's points unbanked. What is banked stays banked. A knock and a
  trick on the same tick: the knock goes first, and the trick starts the
  next chain.
- A mission that ends banks an open chain if it finished, loses it if the
  phone broke, and scores nothing more behind its results card.
- Each pair's tricks and knocks are its own: the flock and the Gegant
  record which pair startled or bumped them (the mission counts a Gegant
  bump against that pair's phone too).
- A repeat halves its points but still adds one to the multiplier, as the
  skateboarding games did. Whether repeats should add to the multiplier is
  a tuning call for play (the PR's feel card).

So the chaos combo is a wrap (100) that arms a whirl (250) that flings the
human clear (400): 750 times 3 is 2250, banked 4 s later unless the
fling's landing cracks the phone.

## Where it lives

- `sim/combo_sim.gd` (`ComboSim`), one per pair in `SimWorld.combos`,
  stepped after the mission. Its state is in the state hash. Free walks
  score too.
- The HUD shows the open chain (its tricks, points and multiplier, the
  window running out) and the banked score; a banked chain and a lost one
  each flash a line. A long chain names its two newest kinds of trick.
- The results card shows the walk's combo score. Stars stay what the goals
  give (decision 19): the score is a score.

## Next verbs (not in this item)

Each is a row in the table above when it lands, with its own test:
tetherball (the leash wound round a post with the human at the other
end), a near miss with traffic (PoLR 1's dodge), wrapping the Gegant,
booping a petanca boule, a leash-on-leash crossing.

## Tests

- `tests/unit/test_combo_sim.gd`: each trick's points, repeats halving,
  the window banking, a held window while whirling, a crack losing the
  chain, a mission's end banking or losing it and scoring nothing after,
  a flickering contact scoring one wrap, no wraps during a whirl, each
  pair's scatter and knocks its own, the state in the hash, the HUD line.
- `tests/scenario/test_combo_chain.gd` (full tier): the chaos combo played
  for real banks exactly 2250 with the phone whole.
- `tools/drives/combo_chain.json` (full tier): a real wrap round a
  lamppost that arms a whirl; its `expect` steps read the chain's
  multiplier at 2 or more, then a crack resets it to 0 with nothing banked.
