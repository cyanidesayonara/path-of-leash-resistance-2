# Spec: El Barri (petanca in a plaza)

Status: draft 1, 2026-12-13 (backlog 33). PoLR 1's walk 1 rebuilt in 3D on
`gracia_loop.json`: a petanca court in Plaça de la Virreina where a metal
boule rolls toward the jack (bolig) and the dog can boop it off course, plus
the El Barri mission built on the Gràcia loop.

## What it must do

1. **Petanca court from layout anchors (`sim/petanca_sim.gd`).** A layout
   with anchors `petanca_0` (throw end) and `petanca_1` (jack end) of kind
   `petanca` spawns a `PetancaSim` court. Layouts without them (`test_street`,
   `placa_del_sol`) keep `world.petanca == null` and hash unchanged.
2. **Rolling boule.** Every `THROW_PAUSE` (2.2 s) the boule launches from
   `petanca_0` toward the jack at `petanca_1` (`THROW_SPEED := 5.2 m/s`,
   damped smoothly by `ROLL_DAMP := 0.85 / s`), stopping when its speed
   falls below `STOP_SPEED` (0.25 m/s) or it leaves the court.
3. **Booping the boule.** When any dog comes within `BOOP_DIST` (`DogSim.RADIUS
   + BOULE_RADIUS + 0.25 m`) of the boule (moving or resting) while not
   recently booped (`BOOP_COOLDOWN := 1.0 s`), she boops it:
   - The boule is kicked away from the dog at `BOOP_SPEED` (6.5 m/s) along
     the dog's facing (or away from dog center if standing still).
   - `boops` increments by 1.
4. **Mission goal kind `boop`.** `MissionGoal` gains kind `boop` (`count`,
   default 1), satisfied when `world.petanca.boops - _boops_at_start >= count`.
5. **The mission (`data/missions/el_barri.json`).** Starts in Plaça de la
   Revolució, walks up Carrer de l'Or into Plaça de la Virreina (past the
   petanca court), and loops down Carrer de Torrijos into Plaça del Diamant,
   with six goals: boop the petanca boule, sniff the Revolució kiosk, mark a
   lamppost in Virreina, dig at a tree pit, scatter pigeons, and wrap a
   lamppost.
6. **In the sim, in the hash.** `PetancaSim` steps in `SimWorld.step` and
   writes boule position, velocity, timers, and `boops` into `write_state`.
7. **Grey-box view (`view/petanca_view.gd`).** Draws the gravel court strip,
   the little wooden jack (bolig), and the shiny steel boule (interpolated
   between ticks, flashing saffron briefly after a boop).

## Tests

- `tests/unit/test_petanca.gd`: court loads from `gracia_loop.json`, boule
  launches and rolls toward the jack, dog boop kicks it away and counts
  `boops` with cooldown, `boop` mission goal works, `el_barri.json` loads
  and passes `LayoutAudit.routes`, and `state_hash` includes petanca.
- Drive `tools/drives/el_barri.json`: the petanca court in Plaça de la
  Virreina, the boule rolling, and the dog booping it off course with the
  goal checked off in the HUD.
