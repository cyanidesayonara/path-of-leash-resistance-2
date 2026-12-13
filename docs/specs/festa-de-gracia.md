# Spec: Festa de Gràcia (El Gegant and decorated streets)

Status: draft 1, 2026-12-13 (backlog 35). The Gràcia set piece: El Gegant
patrolling and twirling in the plaza (dodge it, snatch a rosette, wrap its
legs), plus overhead decorated-street garlands as horizontal bars the 3D
leash can snag.

## What it must do

1. **El Gegant from layout anchors (`sim/gegant_sim.gd`).** A layout with
   `gegant_0`, `gegant_1` anchors of kind `gegant` spawns `GegantSim`
   (`gracia_loop.json` places El Gegant in Plaça de la Vila; `test_street`
   and `placa_del_sol` keep `world.gegant == null` and hash unchanged).
2. **Patrol and telegraphed twirl.** El Gegant patrols between its anchors
   at `WALK_SPEED` (1.4 m/s). Every `TWIRL_EVERY` (5.0 s) it telegraphs for
   `TWIRL_WARN` (0.8 s), then twirls in place for `TWIRL_TIME` (2.4 s) at
   `TWIRL_OMEGA` (5.0 rad/s).
3. **Wrap its legs.** `GegantSim.append_bodies(out)` adds a tall body
   cylinder (`RADIUS := 0.65 m`, `HEIGHT := 3.8 m`) to `SimWorld._bodies`.
   When any player's leash winds >= `WRAP_TURNS` (0.75) around `gegant.pos`,
   `wraps` increments once (with `WRAP_CD := 3.0 s`) and a rosette drops.
4. **Snatch a rosette.** When El Gegant begins a twirl or gets wrapped, a
   rosette drops `ROSETTE_DROP_DIST` (2.2 m) away on the paving. Any dog
   running within `SNATCH_RADIUS` (1.1 m) snatches it (`rosettes += 1`).
5. **Dodge the twirl.** Overlapping `SKIRT_RADIUS` (1.15 m) during `TWIRL`
   increments `bumps` (with `BUMP_CD := 2.0 s`); in a mission, each bump
   cracks the phone once.
6. **Overhead street garlands.** `data/registry.json` adds kind `garland`
   (`shape: "bar"`, `rope: "snag"`, `body: "walk_through"`, `radius: 0.14`).
   Three garlands hang across Carrer de la Virtut at `y = 2.6 m` in
   `gracia_loop.json` — high above walking heads, snaggable by a high 3D leash.
7. **Mission goals & `data/missions/festa_de_gracia.json`.** `MissionGoal`
   gains `rosette` and `wrap_gegant` kinds. The Festa de Gràcia mission
   walks from Plaça de la Vila past El Gegant, under the Carrer de la Virtut
   garlands, and into Plaça del Sol.

## Tests

- `tests/unit/test_gegant.gd`: El Gegant patrols, telegraphs 0.8 s before
  twirling, drops a rosette on twirl, dog snatches rosette, twirl bump
  counts with cooldown, leg wrap counts, `festa_de_gracia.json` loads and
  passes `LayoutAudit.routes`, and `state_hash` includes `GegantSim`.
- Drive `tools/drives/festa_de_gracia.json`: El Gegant twirling in Vila,
  dropped rosette snatched, and overhead garlands spanning Carrer de la Virtut.
