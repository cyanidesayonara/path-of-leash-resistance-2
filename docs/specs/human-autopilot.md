# Spec: the human, telegraphed

Status: draft 1, 2026-12-13 (backlog 26). PoLR 1's autopilot events, each
telegraphed 0.8 s ahead, walking into a lamppost unless steered, and the
phone that breaks in a hard fall. Sources: PoLR 1's `entities/human.gd`
(`_events`, `HState`, `STUMBLE`, `FALLEN`), `docs/research/2026-12-06-port-audit.md`,
`docs/IDEAS.md` ("The human walks into lampposts unless you steer them"),
and `docs/specs/missions.md` (phone cracks and soft failure). Numbers are
PoLR 1's at 68 px = 1 m where it had them; lines marked [inference] are our
own design reasoning.

## Pillar

Pillar 3 (VISION.md): **The human is a payload, not an AI.** Dumb, heavy,
predictable, telegraphed. Every quirk announces itself 0.8 s before it
lands so the dog can brace, steer around it, or exploit it.

## What it must do

1. **Autopilot events, telegraphed 0.8 s ahead.** While walking (`WALK`)
   with a route and not arrived, paused by a yank/whirl, or already
   telegraphing, a per-human timer counts down (`EVENT_FIRST := 4.0` s,
   then `EVENT_MIN := 3.5` s to `EVENT_MAX := 6.5` s, PoLR 1). When it
   reaches zero, `HumanAutopilot` rolls the next event from its own seeded
   `SimRng` (`"human_<pair>"`), sets `pending` and `telegraph_t = 0.8` s
   (`TELEGRAPH_TIME`), and waits. When `telegraph_t` reaches zero, the
   event fires.
   - If a yank (`TugSim.Conv.WARN` or `YANK`), a whirl (`WhirlSim.is_active()`),
     a bump, or a fall interrupts during the telegraph, the pending event
     cancels cleanly (`pending = NONE`, `telegraph_t = 0.0`).
   - Events (PoLR 1 `entities/human.gd` weights and durations):
     - **STOP** ("Ring-ring!" / texting stop): stands still for 1.5-2.8 s.
     - **TURN** (PoLR 1 `DRIFT`, "Typing..."): turns off the route by
       `TURN_ANGLE` (35 degrees left or right) and walks at `TURN_SPEED`
       (1.06 m/s, PoLR 1's 72 px/s) for 1.8 s. If a pole stands within
       `POLE_LURE_RANGE` (5.0 m) ahead on one side, picks that side so the
       human drifts toward it unless steered [inference].
     - **SELFIE** ("Selfie time!"): shuffles backward at `SELFIE_SPEED`
       (0.32 m/s, PoLR 1's 22 px/s) for 2.2 s while still facing forward.
     - **DASH** ("Ooh!"): dashes off-route toward a point 1.9-3.1 m
       (130-210 px) ahead and sideways at `DASH_SPEED` (2.0 m/s) for 1.2 s.
     - **SIGNAL** ("No signal..."): stops and shifts side to side
       (0.15 m/s sine weave) holding the phone up for 2.6-4.2 s.
     - **CALL** ("Hello? Oh hi!"): once per walk (`call_used`), stops for
       16.0-21.0 s — a long window for the dog to explore or sniff.

   - **Round a wall** (`sim/way_round.gd`, 2026-12-24): humans walk to exact
     points. One pulled round a building used to walk into its wall for good,
     back to a corner behind it. Twice a second they look; once a wall (3 m
     half length, 0.6 m high: a parapet counts, and
     so does a 1.2 m piece of a wall over their head) has hidden their next point for 4 s while they
     got no more than 1.5 m anywhere, they take the first of the six after
     it that they can see, with a meter to spare past every post on the way
     (after 12 s any they can see will do, after 20 s any on the whole route,
     and failing that back to the last one they can see:
     one led off before their first point can be nine short of the next in sight). With every goal
     met, twenty seconds out of its sight does the same, wherever the leash
     has had them: one led 130 m off by the dog turned back for the first
     corner when all was done. One merely tugged behind a corner keeps to the
     route: skipping at once cut the Volta de Gràcia's loop in half.

2. **Walking into a lamppost unless steered.** Eyes on the phone, the human
   does not dodge poles (lampposts, trees, bollards: any solid in
   `RopeObstacles` with `is_pole` and `top >= BUMP_MIN_TOP`, 0.9 m).
   - **Telegraph:** While walking forward (`WALK`, `TURN`, `DASH`), if a
     pole lies directly ahead within `BUMP_WARN_DIST` (1.35 m, about 1.0 s
     at walk speed) and within `pole_r + HumanSim.RADIUS + BUMP_PAD`
     (0.08 m) of the human's forward line, `bump_warn` is set so the player
     sees the warning ("Watch out!") and has ~0.8 s to tug the human clear.
   - **Bonk:** If the human's walk step actually presses into that pole
     head-on (facing dot toward pole >= `BUMP_DOT`, 0.5, and push back from
     the pole >= `BUMP_MIN_PUSH`, 0.002 m, not in `bump_cooldown`), they
     bonk into it:
     - Enter `STUMBLE` for `STUMBLE_TIME` (0.8 s), knocked back at
       `BUMP_KNOCK` (1.2 m/s) away from the pole.
     - `bumps` increments by 1; `bump_cooldown` is set to `BUMP_COOLDOWN`
       (2.5 s) so one pole never double-bonks.
     - In a mission, each bump cracks the phone by 1 (same 3-crack limit as
       yanks).

3. **Hard fall breaks the phone.** When the human is flung by a whirl
   (`WhirlSim.State.FLUNG`) and slams into a solid at high speed (impact
   speed into the solid's normal >= `HARD_FALL_SPEED`, 1.2 m/s) [inference:
   normal flings into open paving slide to a stop without falling; hazards
   in backlog 27 will also call `trigger_fall()`]:
   - `WhirlSim` ends the fling into `COOLDOWN`, and `HumanAutopilot` enters
     `FALLEN` for `FALL_TIME` (2.0 s).
   - While `FALLEN`, the human cannot walk (`paused = true`), sits on
     the ground in `CapsuleView`, clear of walls, poles and benches
     (`FallenSeat`: the seat is moved clear and the legs go the way they face
     if there is room, else the nearest way that has it, chosen again if the
     leash drags them; Santtu's PR 115 playtest found one half inside a wall;
     `tests/unit/test_fallen_seat.gd`), and has double mass in `TugSim`
     (`FALLEN_MASS_MULT := 2.0`, PoLR 1 `port-audit.md`: `HUMAN_MASS 4 (x2 fallen)`).
   - `falls` increments by 1 and `phone_broken = true`.
   - In a mission, a hard fall breaks the phone immediately (`cracks[i] =
     mission.cracks` -> `MissionSim.State.FAILED`), and R restarts at once.

4. **In the sim, in the hash.** One `HumanAutopilot` per pair in
   `SimWorld.autopilots`, stepped before `HumanSim.step` (which reads
   whether autopilot overrides movement or pauses the human). Every field
   (state, timers, pending event, drift/dash vectors, bump warning, bump
   and fall counters, phone_broken, and the per-human RNG state) is written
   to `write_state` and included in `SimWorld.state_hash()`.
   - When `HumanSim.route` is empty (a drive teleport with `human_stop: true`),
     autopilot does not start random events.

5. **Presentation (`CapsuleView`).** Reads `HumanAutopilot`, never writes it:
   - A bubble (`docs/specs/speech.md`) above the human's head shows the 0.8 s
     telegraph and active event callout ("Ring-ring...", "Typing...",
     "Selfie!", "Ooh!", "No signal...", "On a call...", "Watch out!",
     "Bonk!", "Phone broken!").
   - Body and phone poses on the capsule human:
     - Telegraphing: amber-gold phone glow / lifted phone.
     - `STOP` / `CALL`: hunched slightly forward over the phone.
     - `SELFIE` / `SIGNAL`: phone held high above the head.
     - `STUMBLE`: tilted backward.
     - `FALLEN`: sitting on the ground, tinted red.

**Two floors.** A deck between the human and where they are going hides it
(`WayRound.decks`): they go round by the stairs, not at the wall under it.

**Nothing in sight.** In a barri with side streets a human can be hauled to
where no corner of their walk can be seen. Once every goal is done they also
look back along the route for one (`WayRound`), and with none in sight at all,
after `LOST` looks stuck, they go back the way they came until they see one
(`HumanSim.detour`). Without it they stood at a house wall for good, and the
walk could not be finished.

## Constants

| Constant | Value | Origin |
|---|---|---|
| `TELEGRAPH_TIME` | 0.8 s | PoLR 1 `human.gd` |
| `EVENT_FIRST` | 4.0 s | PoLR 1 `event_timer := 4.0` |
| `EVENT_MIN` / `EVENT_MAX` | 3.5 / 6.5 s | PoLR 1 `_events` |
| `STOP_MIN` / `STOP_MAX` | 1.5 / 2.8 s | PoLR 1 `HState.STOPPED` |
| `TURN_TIME` / `TURN_SPEED` | 1.8 s / 1.06 m/s | PoLR 1 `DRIFT` (72 px/s) |
| `TURN_ANGLE` | 35 deg | [inference] 3D off-route drift |
| `SELFIE_TIME` / `SELFIE_SPEED` | 2.2 s / 0.32 m/s | PoLR 1 `SELFIE` (22 px/s) |
| `DASH_TIME` / `DASH_SPEED` | 1.2 s / 2.0 m/s | PoLR 1 `DASH` |
| `SIGNAL_TIME` | 2.6-4.2 s | PoLR 1 `SIGNAL` |
| `CALL_TIME` | 16.0-21.0 s | PoLR 1 `CALL` (once per walk) |
| `BUMP_WARN_DIST` | 1.35 m | ~1.0 s ahead at 1.35 m/s |
| `STUMBLE_TIME` | 0.8 s | PoLR 1 `STUMBLE` |
| `FALL_TIME` | 2.0 s | PoLR 1 `FALLEN` |
| `HARD_FALL_SPEED` | 1.2 m/s | PR 44 playtest: reachable from plaza poles |
| `FALLEN_MASS_MULT` | 2.0 | PoLR 1 `port-audit.md` |

## Tests

- `tests/unit/test_human_autopilot.gd`:
  - 0.8 s telegraph precedes every event; nothing fires early.
  - Each event (STOP, TURN, SELFIE, DASH, SIGNAL, CALL) changes human
    motion as specified and returns to WALK when its timer ends; CALL fires
    at most once.
  - A yank or whirl during telegraph cancels the pending event.
  - Walking toward a pole sets `bump_warn` ~0.8 s before contact; walking
    into it triggers `STUMBLE` and increments `bumps`; steering clear
    avoids the bonk.
  - `trigger_fall()` enters `FALLEN` for 2.0 s, sets `phone_broken`, and
    doubles mass in `TugSim`.
  - Determinism: same seed produces identical event stream and state hash.
- `tests/scenario/test_human_autopilot.gd`:
  - On the plaza, a human walking toward a lamppost bonks into it when the
    dog does nothing (cracking the phone in a mission), and misses it when
    the dog tugs them sideways during the telegraph.
  - Flinging the human hard into a wall triggers `FALLEN` and breaks the
    phone, failing the mission; a fling into open paving does not.
- Drive `tools/drives/human_autopilot.json`:
  - Telegraph callout, selfie pose, lamppost bonk stumble, and hard fall
    with broken phone on the plaza.

## Out of scope here

Hazards (scooters, bikes, vans — backlog 27), filming (`FILM`), bench
sitting, poop-bagging chores, and recorded voice/phone sound effects
(backlog 39).
