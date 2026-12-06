# Prior games: what to borrow (research, 2026-12-06)

Sales figures come from the sources linked. Lines marked [design read] are
analysis, not sourced. Talks were checked to exist; they were not watched.

## The closest competitor

**Ruffed Up** (Elusive Games, Steam, "coming soon",
store.steampowered.com/app/4551870): 2-4 player co-op physics game in which
dogs are tethered to an unconscious dog walker and drag them through a city
to a hospital. Local split-screen, demo on Steam. Its walker is limp
cargo. What sets PoLR 2 apart, and what marketing leads with:

1. the human walks on autopilot with their own predictable intent,
2. temptation versus duty,
3. a real, named city,
4. the rope as honest, windable physics (wraps, whirls, flings).

Also small dog-walking games (Dog World on Steam, the jam game "Going For A
Walk"). Keep an eye on Ruffed Up's reception.

## Borrow, game by game

- **Unravel:** limited yarn was the most criticised element, along with
  snagging on scenery. Leash length is a mode the player picks (leash
  types), never a hidden resource. Auto-unsnag on trivial geometry:
  "honest" is for poles, not kerb edges.
- **Chained Together** (peak ~94k concurrent; GameDiscoverCo's #4 new
  Steam seller of 2024): shared consequences and blame are the stream
  content. Our soft failure avoids its punishing setbacks.
- **Getting Over It**, Foddy GDC 2015 "Designing with Physics"
  (gdcvault.com/play/1021921), and "Rope Simulation in Uncharted 4"
  (gdcvault.com/play/1027351): fake the physics wherever honesty hurts;
  physics must feel solid, not floaty.
- **Human: Fall Flat** (55M+): wobbly bodies make failure funny. The human
  recovers in about a second, so it stays funny and never a chore.
- **Totally Reliable Delivery Service:** a fragile package plus a
  destination is a whole mission template. The phone is our package.
- **Untitled Goose Game** (1M in ~3 months): a to-do list per area as the
  structure, slapstick from silent film and clowning. Ours: a "Llista" per
  barri, plus a hidden list for completionists.
- **Little Kitty, Big City** (100k in 48 h, ~500k est., plus Game Pass): a
  small, dense city, hats as the main collectible, a short main goal.
- **A Short Hike** (GDC "Crafting a Tiny Open World",
  gdcvault.com/play/1026613): a small map that feels free, rewards
  everywhere, landmarks visible from anywhere (the Sagrada Família, Montjuïc,
  Torre Glòries), "Where's Waldo" secrets.
- **Lil Gator Game:** exaggerated proportions so small motions read; the
  human's telegraphs must read at a distance.
- **Ico, Pikmin, Death Stranding** [design read]: escort works when the
  partner is legible. The human shows an intent line, their phone's
  route drawn on the ground.
- **It Takes Two** [design read]: a new verb each chapter. Ours: a new leash
  type or traversal mode per barri.
- **Tony Hawk** [design read]: combos with a bail. Chain a wrap, a whirl and
  a fling, and bank it by arriving with the phone intact.
- **Katamari Damacy** [design read]: escalating chaos, from bins to
  cyclists to a human tower.
- **Snakebird** [design read]: optional knot puzzles round street furniture.
- **Goat Simulator, Fall Guys** [design read]: clips and absurdity as
  marketing. A clip button and a slow-motion instant replay.
- **Crash Bandicoot:** the run toward the camera, which fits the correfoc.

## Structure for compact barris

- A barri: 1-3 minutes end to end, 1-3 missions, a free walk, a Llista of
  10-15 to-dos rewarding a hat. Finishing a barri's core opens its transit.
- Density: something to do every 3-5 seconds of walking (a heuristic, not a
  sourced rule). The human's route is the spine and temptations sit just off
  it, so duty versus temptation is built into the layout.
- Mission givers: the human's phone pings an errand ("collect the paella,
  12 min"). Regulars (the grandmother on her balcony, the kiosk owner, a
  delivery rider) give dog-side jobs.
- Collectibles that are choices: smells found by sniffing cost time, so
  each one is a choice. Marking claims the barri map. Hats and photos.
- Progression: breeds as play styles (dachshund trips people, greyhound is
  fast, mastiff tetherballs harder); leash types (retractable, bungee,
  double for two dogs on one human, chain, glow at night); cosmetics.
- Replay: medals per mission (time, phone health, chaos score); daily
  seeded walks with modifiers and leaderboards; photo mode; yesterday's
  ghost.

## Comedy

- The telegraph: the human's intent beat (phone tilt, wind-up, "!") about a
  second before acting. The comedy lives in the anticipation.
- Bystanders react (annoyed, filming, joining in); people filming you raise
  the chaos score.
- The beat: a few frames of slow motion at the top of a fling, a beat of
  silence, the human lands, checks the phone and walks on. The deadpan human
  is the straight man.
- Exaggeration dials: wraps lock fast, flings are spectacular but always
  survivable and readable.

## Commercial notes

- Outliers: Human: Fall Flat 55M, PEAK 10M+ in about two months, Goat
  Simulator 2.5M+, Untitled Goose Game 1M in three months. The median
  physics-comedy indie sells far less: this is survivorship.
- GameDiscoverCo: co-op ("co-optional") games were the common thread among
  Next Fest winners in October 2025 and February 2026. Enter Next Fest with
  wishlists and a demo out beforehand.
- Couch co-op alone is weak on Steam. Remote Play Together
  (DECISIONS.md 8) matters for streamers. Revisit real online play after
  the slice.
- Demo shape: one barri, a free walk, one wild set piece (the shark canal),
  co-op, a clip and replay share button.
- Streamer hooks: shared blame, flings for thumbnails, the human talking to
  their phone out loud.

The 30 level ideas from this research are in `docs/IDEAS.md`.
