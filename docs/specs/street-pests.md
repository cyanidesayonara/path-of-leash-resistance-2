# Spec: Street Pests (Pickpockets & Unfriendly Dogs)

Status: draft 1, 2026-12-30. Active street encounters in Barcelona's plazas,
terraces, alleys, and promenades, integrated with Aimed Super Whirl
(`docs/specs/whirl.md`), Heroic Save feedback, and combo scoring.

## Overview

Two street pest archetypes live in `PestSim` (`sim/pest_sim.gd`), spawned from
layout anchors (`kind: "pickpocket"` and `kind: "pest_dog"`):

- **Pickpockets** lurk beside busy terraces and promenades, waiting for a
  distracted human (`not ap.is_looking()`).
- **Unfriendly Dogs** guard tight alleys and shortcuts within `DOG_TETHER`
  (`6.0 m`) of their corner.

Both are suppressed (`world.pests == null`) on layouts without pest anchors,
during tutorial walks (`m.lessons == true`, e.g., `first_walk.json`), and
during quiet dawn chases (`m.quiet == true`).

## Pickpockets (`kind: "pickpocket"`)

1. **Detection & Stalk (`STALK`).** When a distracted human
   (`not ap.is_looking()`, not fallen, not whirling) enters `PICK_NOTICE`
   (`6.5 m`) and stays within `PICK_TETHER` (`11.5 m`) of the pickpocket's
   home, the pickpocket creeps behind them at `PICK_STALK_SPEED` (`2.05 m/s`).
2. **Telegraph (`WARN`).** Within `PICK_WARN_DIST` (`1.35 m`), the pickpocket
   crouches and flashes a bright `!` warning marker for `PICK_WARN_TIME`
   (`0.85 s`).
3. **Swipe (`ACT` -> `FLEE`).** If uncountered and the human is still within
   `PICK_SWIPE_REACH` (`2.0 m`) when `WARN` ends, the pickpocket swipes the
   phone (`hits[pair] += 1`, cracking the phone and dropping an open combo),
   stumbles the human, and flees (`PICK_FLEE_SPEED = 3.8 m/s`).
4. **Counters:**
   - **Bark:** Any dog pressing Mark with nothing to mark when a live pest is
     within `5.5 m` barks (`sim/barking.gd`); Pep keeps anytime bark and an
     `8.0 m` pest reach. A pest hears it a step later, `0.1 m` further off, so
     a bark that sounds always works. Scares the pickpocket into `FLEE` (`scares[pair] += 1`).
   - **Taut Leash Trip:** A taut leash (`rope.stretch >= 0.92`, height
     `< 0.80 m`) across the pickpocket trips them into `TRIPPED` (`3.0 s`,
     `trips[pair] += 1`, `TUMBLE` trick).
   - **Two leashes:** in couch co-op the other pair's taut leash across a
     pickpocket who is down ties them up (`coop.md`, caught).
   - **Sprint Shove:** Sprinting into a warning pickpocket (`speed >= 3.5 m/s`,
     reach `0.90 m`) knocks them into `TRIPPED` (`3.0 s`).
   - **Aimed Super Whirl KO:** Launching a charged Super Whirl into a live
     pickpocket (`WhirlSim` magnetism `18 deg`, `7.5 m`) KOs them (`KO`
     `5.0 s`, `kos[pair] += 1`, `KNOCKOUT` `500` pts) and bounces the human
     cleanly without `hard_hit`.
5. **Heroic Save.** Any counter against a pickpocket during `STALK` or `WARN`
   awards a **Heroic Save**: `saves[pair] += 1`, `ComboSim.Trick.HEROIC_SAVE`
   (`450` pts), and `autopilots[target_pair].trigger_hero_save()`.

## Heroic Save Feedback

- `HumanAutopilot.trigger_hero_save()` sets `look_t = 3.2 s`, increments
  `heroic_saves`, cancels any pending autopilot telegraph, and keeps
  `is_looking()` true for the duration (so the human watches where they walk
  and other pickpockets back off).
- `CapsuleView` sets `body.expression = "grin"` and shows the turquoise
  `"My phone! Good dog!"` callout while `look_t > 0.0`.

## Unfriendly Dogs (`kind: "pest_dog"`)

1. **Guard & Growl (`WARN`).** Guards within `DOG_TETHER` (`6.0 m`) of `home`.
   When a player dog enters `DOG_NOTICE` (`4.8 m`), the unfriendly dog enters
   `WARN` (`0.90 s`), tracking the player dog until the final `DOG_LOCK_TIME`
   (`0.25 s`), when the red ground lunge line locks in place.
2. **Lunge (`ACT`).** Lunges straight along the locked line at
   `DOG_LUNGE_SPEED` (`6.4 m/s`) for up to `DOG_LUNGE_DIST` (`4.8 m`). Hitting
   a player dog knocks them back (`DOG_KNOCK = 1.6 m`) without cracking the
   phone (`dog_hits[pair] += 1`).
3. **Counters:**
   - **Pole Dodge:** Stepping behind a pole or solid so the locked lunge slams
     into it dazes the dog into `TRIPPED` (`3.0 s`, `dodges[pair] += 1`,
     `TUMBLE` trick).
   - **Leash Wrap / Tie:** Winding `>= 0.75` turns around the dog
     (`RopeWrap.about`) or catching them with a taut leash ties them up
     (`TIED` `4.0 s`, `trips[pair] += 1`, `TUMBLE` trick).
   - **Bark Back:** Scares the dog into `FLEE` (`2.2 s`, `scares[pair] += 1`).
   - **Aimed Super Whirl KO:** Soft magnetism (`18 deg`, `7.5 m`) locks
     turquoise onto live dogs; Super Whirl impact KOs them (`KO` `5.0 s`,
     `kos[pair] += 1`, `KNOCKOUT` `500` pts) with a safe bounce.

## Mission Goals & Demo Barri Placements

`MissionGoal.Kind.PEST` (`"kind": "pest"`, optional `"what"`: `""` /
`"pickpocket"` / `"dog"` / `"ko"`, `"count"`) tracks thwarted pests.

Every demo barri placement sits off main walk lines and within `7.5 m` of a
wrappable pole for Aimed Super Whirl chains:

- **Gràcia (`data/layouts/gracia_loop.json`, `volta_de_gracia.json`):**
  Vila terrace pickpocket, Sol terrace pickpocket, Virreina corner dog,
  Diamant shortcut dog.
- **El Gòtic (`data/layouts/gotic.json`, `gotic_back.json`):**
  La Rambla pickpocket, Plaça Reial terrace pickpocket, Carrer del Vidre dog,
  Sant Felip Neri dog.
- **Barceloneta (`data/layouts/barceloneta.json`, `barceloneta_back.json`):**
  Xiringuito pickpocket, Passeig Marítim pickpocket, Plaça de la Barceloneta
  dog, Borbó dog.
