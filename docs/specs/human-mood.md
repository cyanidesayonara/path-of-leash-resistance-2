# Spec: human look-up beats and campaign phone-away arc

Status: draft 1, 2026-12-30. Four physical look-up beats owned by
`HumanAutopilot` (`sim/human_mood_sim.gd`) and a campaign-long `bond`
progression (`0.0 -> 1.0`) that gradually lifts the human's eyes off the phone
as the player stamps more barris across Barcelona.

## Pillar

Pillar 3 (`docs/VISION.md`): **The human is a payload, not an AI.** Every
look-up beat is still predictable, telegraphed, and readable in silhouette and
leash feel — never a smart pathfinder, always a physical state the dog can play
around, break out of, or celebrate.

## The four beats

1. **Caught Red-Handed (`Beat.SCOLD_WARN` -> `Beat.SCOLD`).**
   - **Trigger:** When the dog performs an act (`DogBusiness` dig or mark,
     Perla's open-ground dig, or Pep's bark) within `SCOLD_SPOT_RADIUS` (2.6 m)
     of a cafe, stall, or flowerbed solid (`cafe_table`, `cafe_chair`,
     `menu_board`, `kiosk`, `spice_stall`, `fruit_stand`, `candy_cart`,
     `xiringuito`, `flower_bed`) while the human is within `SCOLD_HUMAN_RADIUS`
     (5.5 m) and off `scold_cd` (`SCOLD_COOLDOWN`, 10.0 s).
   - **Telegraph:** Enters `SCOLD_WARN` for `SCOLD_WARN_TIME` (0.4 s, `"Wait..."`),
     pausing the human and turning them toward the dog.
   - **Active (`SCOLD`):** Lasts `lerpf(2.2, 1.3, bond)` s (`"Hey! No!"`, softening
     to `"Hey, easy, buddy!"` at `bond >= 0.65`). Braces `TugSim` with
     `scold_mass = lerpf(10.0, 6.5, bond)` and reels `rope.rest` toward
     `maxf(1.8, base_rest * lerpf(0.72, 0.84, bond))`.
   - **Break free early:** Holding `PLANT` for `SCOLD_PLANT_BREAK` (0.45 s) — or
     instantly when `dog.immovable()` — or wrapping the leash around a pole
     (`rope.contacts > 0 and rope.nearest_pole >= 0`) breaks the scold
     immediately.
   - **Safety:** Never cracks the phone. Restores `rope.rest = tug.base_rest`
     cleanly on every exit path (timer expiry, break-free, fall, whirl,
     Heroic Save interrupt, or `SimWorld.reset_leash`).

2. **Good Dog Moment (`Beat.GOOD_DOG`).**
   - **Trigger (once per spot ID per walk):** When the human comes within
     `GOOD_SPOT_RADIUS` (4.5 m) of a musician anchor (`GoodKind.MUSICIAN`),
     a signature landmark solid (`fountain`, `rambla_fountain`, `clock_tower`,
     `dragon`, `big_cat`, `bronze_dog`, `admiral`, `lighthouse` ->
     `GoodKind.LANDMARK`), or a bakery/candy stall (`candy_cart` or bakery
     `spice_stall` -> `GoodKind.BAKERY`), or within `GOOD_DOG_RADIUS` (2.6 m)
     of a friendly NPC walker dog in `CrowdSim` (`GoodKind.FRIENDLY_DOG`).
   - **Effect:** Lasts `lerpf(4.2, 6.5, bond)` s (`"Oh! Good dog!"`). Pauses the
     human for `GOOD_PAUSE_TIME` (1.6 s) to snap a landmark photo or smile and
     pet, pockets the phone (suppressing random phone events), gives the dog a
     speed boost (`lerpf(1.20, 1.26, bond)`), sets a slack leash
     (`SLACK_MULT = 1.18` in `TugSim`, pausing patience drain), and increments
     `good_dogs` (awarding `ComboSim.Trick.GOOD_DOG`, 150 pts).

3. **Heroic Save (`Beat.HERO_SAVE`).**
   - **Trigger:** External hook `trigger_hero_save(from: Vector3)` on both
     `HumanMoodSim` and `HumanAutopilot`.
   - **Effect:** Lasts `lerpf(3.2, 4.8, bond)` s (`"You caught them! Good dog!"`).
     Pauses briefly (`HERO_PAUSE_TIME`, 1.2 s) for an excited stoop pat,
     pockets the phone, delays `HumanAutopilot.event_timer` by
     `HERO_EVENT_DELAY` (+6.0 s), gives the dog a speed boost
     (`lerpf(1.24, 1.30, bond)`) and slack leash (`SLACK_MULT = 1.18`), and
     increments `hero_saves` (awarding `ComboSim.Trick.HERO_SAVE`, 500 pts).

4. **Cartoon Phone-Juggle (`juggle_t > 0.0`, orthogonal to `Beat`).**
   - **Trigger:** On a hard yank (`tug.state == TugSim.Conv.YANK`), an active
     whirl (`whirl.is_active()`), or a galloping haul stumble
     (`ap.state == STUMBLE and ap.hauled`), when off `juggle_cd` and not
     fallen or phone-pocketed (`"Whoa, my phone!"`).
   - **Effect:** Lasts `JUGGLE_TIME` (0.95 s) followed by `JUGGLE_COOLDOWN`
     (1.6 s). Sets `HumanSim.juggle_up = JUGGLE_HAND_UP` (0.55 m), raising
     `HumanSim.hand()` from `0.90 m` to `1.45 m` so the leash natively clears
     low `0.90 m` bollards in `RopeSim` while the phone spins in a parabolic
     arc overhead in `LookUpPose`.

## Campaign bond progression (`0.0 -> 1.0`)

Computed in `SessionHumans.bond_of(progress, net)` as the fraction of barris
with core walks that are stamped (`0.0` before the first stamp, `1.0` when
every barri is stamped). Can be overridden for playtesting with `--bond=<0..1>`.

| Effect | `bond = 0.0` | `bond = 1.0` |
|---|---|---|
| Scold duration | 2.2 s | 1.3 s |
| Scold braced mass | 10.0 | 6.5 |
| Scold reel share | 0.72x (min 1.8 m) | 0.84x (min 1.8 m) |
| Good Dog duration | 4.2 s | 6.5 s |
| Good Dog speed boost | 1.20x | 1.26x |
| Heroic Save duration | 3.2 s | 4.8 s |
| Heroic Save speed boost | 1.24x | 1.30x |
| Idle posture (`LookUpPose`) | Hunched over phone | Upright, phone lowered |

## Constants (`sim/human_mood_sim.gd`)

| Constant | Value | Purpose |
|---|---|---|
| `SCOLD_WARN_TIME` | 0.4 s | Scold telegraph before bracing |
| `SCOLD_TIME_LO` / `SCOLD_TIME_HI` | 2.2 / 1.3 s | Scold duration across bond |
| `SCOLD_SPOT_RADIUS` | 2.6 m | Dog act proximity to cafe/stall/flowerbed |
| `SCOLD_HUMAN_RADIUS` | 5.5 m | Human proximity to catch dog red-handed |
| `SCOLD_COOLDOWN` | 10.0 s | Cooldown between scolds |
| `SCOLD_MASS_LO` / `SCOLD_MASS_HI` | 10.0 / 6.5 | Braced human mass during scold |
| `SCOLD_REEL_LO` / `SCOLD_REEL_HI` | 0.72 / 0.84 | Shortened leash multiplier during scold |
| `SCOLD_MIN_REST` | 1.8 m | Floor on shortened scold leash length |
| `SCOLD_PLANT_BREAK` | 0.45 s | Hold PLANT to break scold early |
| `GOOD_TIME_LO` / `GOOD_TIME_HI` | 4.2 / 6.5 s | Good Dog beat duration across bond |
| `GOOD_PAUSE_TIME` | 1.6 s | Human pause to snap photo / pet |
| `GOOD_SPOT_RADIUS` | 4.5 m | Human proximity to musician/landmark/bakery |
| `GOOD_DOG_RADIUS` | 2.6 m | Human proximity to friendly NPC dog |
| `GOOD_BOOST_LO` / `GOOD_BOOST_HI` | 1.20 / 1.26 | Dog speed multiplier during Good Dog |
| `SLACK_MULT` | 1.18 | Slack leash rest multiplier in `TugSim` |
| `HERO_TIME_LO` / `HERO_TIME_HI` | 3.2 / 4.8 s | Heroic Save duration across bond |
| `HERO_PAUSE_TIME` | 1.2 s | Brief pat pause on Heroic Save |
| `HERO_EVENT_DELAY` | 6.0 s | Added to `HumanAutopilot.event_timer` |
| `HERO_BOOST_LO` / `HERO_BOOST_HI` | 1.24 / 1.30 | Dog speed multiplier during Heroic Save |
| `JUGGLE_TIME` | 0.95 s | Cartoon phone juggle duration |
| `JUGGLE_COOLDOWN` | 1.6 s | Cooldown after juggle finishes |
| `JUGGLE_HAND_UP` | 0.55 m | Extra `HumanSim.juggle_up` hand height |

## State hashing & determinism

`HumanMoodSim.write_state(out)` is called by `HumanAutopilot.write_state(out)`.
When the mood sim is completely pristine (`beat == NONE`, `juggle_t == 0.0`,
`bond == 0.0`, all timers/counters zero, `_visited.is_empty()`), it skips
writing any bytes so pristine worlds hash bit-identically. All math uses pure
deterministic arithmetic (`lerpf`, `maxf`, `clampf`, `move_toward`).

## Tests

- `tests/unit/test_human_mood.gd`: covers all 4 beats, `SCOLD_WARN -> SCOLD`
  bracing and clean `rope.rest` restoration, PLANT (0.45 s and immovable
  instant) and pole-wrap scold breaks, Good Dog trigger once-per-spot, speed
  boost, slack leash, combo points, Heroic Save forwarding and `event_timer`
  delay, phone-juggle hand height and bollard clearance in `RopeSim`, bond
  scaling and `SessionHumans.bond_of`, determinism, and conditional
  `write_state`.
- `tests/unit/test_combo_sim.gd` and `tests/unit/test_character_animation.gd`:
  verify combo scoring and all `HumanBody.Mood` poses.
- `tests/tools/test_words.py`: verifies EN/CA/ES translations for every callout
  and combo trick name.
