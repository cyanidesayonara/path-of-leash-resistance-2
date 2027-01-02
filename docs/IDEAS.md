# Ideas

Unscheduled ideas for missions, set pieces, mechanics and modes. Anyone may
add one, one line each, grouped loosely. An idea moves to the backlog when a
barri or milestone claims it. Nothing here is a commitment.

## Set pieces and missions

- **Jumping the shark** (Santtu, 2026-12-06, half a joke): pull your human
  up a little ramp so they launch over a tank of sharks. A gag to use
  somewhere it makes sense, perhaps an aquarium visit (the port has a big
  one). Not a priority.

From the prior-games research (2026-12-06). Business names are parodies
when built; no real brands, clubs or transit logos.

- **Rambla rush:** steer through living statues and pickpockets; wrap a
  statue and it "comes alive".
- **Correfoc:** whirl your human under the shower of sparks while keeping the
  phone dry under a stolen umbrella.
- **Castells:** the leash as a winch to steady a human tower. The boss
  version: the tower walks.
- **Delivery rush (Eixample):** chamfered corners full of delivery riders;
  trip riders to collect dropped food.
- **Superilla slalom:** a superblock with chess tables, kids, scooters; every
  pole a tetherball.
- **Bike lane derby (Diagonal):** gentle clotheslining earns cartoon stars.
- **Montjuïc cable car:** the leash snags a gondola, your human dangles;
  swing them like a pendulum to grab the dropped phone.
- **Santa Coloma:** the clock tower chimes when a dog barks at it; an empanada
  to steal from the bakery stall; the barber's dare; a street escalator that
  carries a human who stands still, dog or no dog.
- **Badalona:** the Dimoni loose at night with his fork; a kite flyer whose
  string is one more leash; two people playing on the volleyball court; the
  wave that comes over the promenade.
- **Tibidabo:** your human freewheels downhill on a dropped pram; a pin that
  slips from the juggler can be snatched; a bark spins him round (all PoLR 1).
- **Metro doors:** get both in before the doors close, or the train leaves
  with you on opposite sides. A soft fail: you meet at the next station.
- **Tram sync (Diagonal Mar):** time crossings to the tram's pulse.
- **Park Güell boss:** the mosaic salamander wakes; wrap its legs.
- **Sagrada scaffolding:** your human climbs a crane on autopilot ("the map
  says this way"). Belay them. A side-on, sidescroller camera for the
  climb (camera spec, Modes by situation).
- **La Boqueria:** each stall a temptation; a ham leg is the jackpot.
- **Barceloneta beach:** sand drag, seagulls stealing the phone, a beach-bar
  boss.
- **Pigeon swarm (Pl. Catalunya):** chasing pigeons makes the human float on
  the leash like a balloon.
- **Match day:** crowd-surf your human through supporters; an inflatable
  mascot boss.
- **Sant Joan night:** dodge fireworks; the leash catches a rocket for a
  boost.
- **Tió de Nadal:** beat the log with a whirled human to drop treats.
- **Gegants:** wrap a giant's legs and the parade topples like dominoes.
- **Raval rooftops:** cross between terrats while laundry lines tangle you.
- **Port cranes:** your human is lifted in a container; you are the
  counterweight.
- **Sardana circle:** dancers holding hands become a living rope you tug.
- **Vermut hour:** your human sits at a terrace and you must not drag the
  table. A self-control mini-game.
- **Sant Pau quiet zone:** a stealth walk, no barking.
- **Bunkers del Carmel sunset:** a photo free walk, and a scenic fling off
  the hill onto a mattress truck.
- **Rival dog walker boss:** a professional with eight dogs, eight leashes,
  one knot.
- **Scooter gang:** the leash as a tripwire across the street.
- **Blackout night walk:** the phone's flashlight is the only light; keep it
  pointed forward.
- **Drone heist:** a delivery drone grabs the phone and you hang from the
  leash like a kite tail.

## Mechanics and modes

- **Leash on moving things** (Santtu, 2026-12-08): hook the leash round
  something that rolls, a runaway pram or a market trolley heading for the
  road, and stop it with a snub (docs/specs/leash.md). Needs a movable prop
  the rope wraps as a pole and the tug can move.
- Leash types as play styles: retractable, bungee (fling multiplier), double
  (two dogs, one human: a co-op mode), chain (no stretch), glow-in-the-dark.
  Santtu, 2026-12-20, wants them beyond PoLR 1's single leash. How each
  sits in the rope sim (`docs/specs/rope.md`): a chain is heavy, clanks,
  never stretches and its wraps bite hard (more pole shield, less slip); a
  bungee stores stretch and lets go as a slingshot (the fling's launch speed
  from stored stretch); a retractable one changes its rest length and you
  lock it (a held button). Unlocked as Llista rewards or found in barris;
  each its own sound and look on the tube. Chain and bungee are built
  behind `--leash=` (backlog 62, `docs/specs/leash-types.md`).

## Minigames with their own camera and rules (Santtu, 2026-12-20)

Short pieces inside a barri, each with a camera and a rule or two of its
own, the leash still the verb. Decision 18's chases and bosses per barri
are where they live.

- **Side-scroller:** a 2.5D stretch played from the side camera mode
  (`docs/specs/camera.md`), in the spirit of a cinematic platformer: the
  dog leads the human over ledges, under scaffolding and past steam vents,
  the leash as the rope that hauls them up or lowers them down. The
  Sagrada scaffolding climb above is a first candidate.
- **Stealth:** sneak past something that must not notice you: a guard dog
  at a gate, a sleeping human on a bench, the butcher at La Boqueria. Sight
  cones on the ground, a noise meter for the leash (a taut leash creaks, a
  chain clanks), hiding behind your own human.
- **Top-down chase:** the overview camera, a stolen phone and a pickpocket
  through the Gotic's alleys.
- **Rhythm:** the Festa's band sets a beat; wraps on the beat score double.
- Breeds as play styles: dachshund, greyhound, mastiff.
- The human's intent line: their phone's route drawn on the ground.
- Chaos combo: wrap, whirl, fling, banked on arrival with the phone intact.
- A Llista of 10-15 to-dos per barri, plus a hidden list.
- Smells as collectibles found by sniffing.
- Daily seeded walks with modifiers ("low battery: your human looks up more
  often") and leaderboards.
- Bystanders who film your chaos raise the score.
- A clip button and slow-motion instant replay.
- Photo mode with stickers.

## Only in 3D (from the PoLR 1 catalogue, 2026-12-06; Santtu wants all four groups)

- **Pulley over a railing:** loop the leash over a balcony or footbridge
  railing and hoist your human.
- **Footbridge yo-yo:** you above, your human on the road below, traffic
  under the rope.
- **Escalators going opposite ways** (Vallcarca, Carmel street escalators).
- **Banister slides:** a taut leash over a stair rail.
- **Wrap height matters:** ankles topple, waist spins; clothesline high,
  trip low.
- **Hop onto low things:** the dog above the human changes the rope angles.
- **Terrace dominoes:** one snag clears a café terrace.
- **Rolling downhill:** oranges, a skateboard, a wheelie bin, sometimes with
  your human aboard.
- **Laundry lines and awnings** that catch, tear and bounce.
- **The human walks into lampposts** unless you steer them.
- **Selfie photobombs** and an end-of-walk photo gallery.
- **CCTV cutaways** when you do something outrageous.
- **Tilt-shift reveal** pan as each barri opens.
- **Barris as dioramas floating in a void** (Santtu, 2026-12-10): each
  level a model on its own plinth in the dark, joined to the next for a
  real display-case look. Only the one you are in, and the one you travel
  to, are lit; the others have their lights off or stand as shadowy grey
  boxes. The overview (DECISIONS.md 23) zooms out to it. Santtu's level
  shape for it (2026-12-11), proposed in `docs/WORLD_MAP.md`: a square
  about 2-3 blocks across, its front open onto a busy street or plaza with
  nice buildings or attractions behind, and side and back streets free to
  hide.
- **Surveillance cameras** (Santtu, 2026-12-11): play seen from cameras
  placed round the level that swivel and zoom to show everything you need
  to see. Option A of VISION.md question 8, weighed there against the
  camera spec. See also CCTV cutaways.
- **The maypole:** two pairs' leashes tangled round a lamppost.
- **Texting humans** walking toward each other without looking up.
- **Distract and wrap:** one dog holds a threat, the other wraps it.
- **One lion each:** Els Lleons as the co-op boss template.
- **Festa Major de Gràcia decorations** as an overhead layer to snag.
- **Shade on a hot day** your human drifts toward.
- **Night light:** a dark stretch lit by the phone screen.
- Boss and chase candidates: the **Park Güell salamander**, the **Sagrada
  scaffolding** boss, a **runaway tram** chase; an idea: a **rooftop terrats
  chase**.

## Bring Tofu home (2026-12-22)

- PoLR 1's runaway cat sits on a bench in every barri now, and only
  watches. PoLR 1 had you herd her home. Here: she hops from bench to wall
  to awning, never quite where you can reach, and the leash is how you close
  off a corner. One a barri, as a Llista find or a walk of its own.

## Reach and money (2026-12-06)

- **A Roblox spin-off.** Decided (DECISIONS.md 24): a separate project,
  not part of PoLR 2, built only after the M2 check passes. Roblox's
  audience likes pets and playing together, so a leash co-op toy fits; its
  built-in rope constraint only limits distance, so the leash would be a
  custom Luau rope. Only the design and the specs carry over.
- **PoLR 1 as the funnel.** The CrazyGames and itch versions of PoLR 1 end
  with a pointer to PoLR 2.

## More 2.5D Dollhouse interiors & landmarks (Santtu, 2026-12-31)

- **Casa Batlló interior cut-away:** Gaudí's blue-tiled patio of lights, curving
  stairwells, mezzanine gallery, and dragon-back roof terrace.
- **Train station (Estació de França / Sants):** vaulted concourse, footbridges,
  escalators, luggage clutter, and departing trains below.
- **El Prat Airport terminal:** multi-level check-in, security queue mazes,
  moving walkways/escalators, and boarding-gate lounges.

## More dogs, and one that is not (Santtu, 2027-01-01, not urgent)

- **A robot dog** of the four-legged industrial kind, of our own design and name, as a
  reward or in a mini game. Ideas: the last dog to unlock, for finishing the Llista; it
  never tires and never pants, it sniffs by scanning, its bark is a beep and its battery
  is its weakness; or a rival in a park who has to be tangled up.
- **More real dogs**, a larger and stronger one first: a mastiff or a Pyrenean mountain
  dog who pulls her human along, turns slowly and does not fit under a bench. How much
  harder she pulls changes the feel of the leash, so that number is his.
