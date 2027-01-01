# Spec: Festa de Gràcia (El Gegant and decorated streets)

Status: draft 2, 2026-12-27 (backlog 35, 83 and 84). The Gràcia set piece: El Gegant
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
   running within `SNATCH_RADIUS` (1.1 m) snatches it (`rosettes += 1`). With
   La Geganta at his side it drops ahead of them, clear of both skirts.
5. **Dodge the twirl.** Overlapping `SKIRT_RADIUS` (1.15 m) during `TWIRL`
   increments `bumps` (`BUMP_CD` is as long as a twirl: once each); in a mission, each bump
   cracks the phone once.
6. **Overhead street garlands.** `data/registry.json` adds kind `garland`
   (`shape: "bar"`, `rope: "snag"`, `body: "walk_through"`, `radius: 0.14`).
   Three garlands hang across Carrer de la Virtut at `y = 2.6 m` in
   `gracia_loop.json` — high above walking heads, snaggable by a high 3D leash.
7. **The streets.** The real Festa Major is the week from 15 August, when the
   neighbors hang whole streets with a theme each, made at home, and compete
   (ca.wikipedia.org, "Festa Major de Gràcia"). `view/festa_streets.gd` finds
   every street between two rows of houses 6 to 12 m apart, runs a cord across
   every 1.9 m and hangs its theme from them (`view/festa_shapes.gd`): under
   the sea, a garden, the night sky, a kitchen, umbrellas, paper lanterns, with
   three large ones over each end. The lowest hangs 3.3 m up; the sim and the
   leash know nothing of it. `hung.gdshader` opens the canopy between the
   camera and every dog and human (`view/festa_view.gd`), and nothing is drawn
   within about 5 m of the camera.
   Only a mission with `"festival": "festa_major"` has them. The walk is a loop
   under four of the six, in the golden light, back to El Gegant.
8. **Mission goals & `data/missions/festa_de_gracia.json`.** `MissionGoal`
   gains `rosette` and `wrap_gegant` kinds. The Festa de Gràcia mission
   walks from Plaça de la Vila past El Gegant and under the Carrer de la Virtut
   garlands to Plaça del Sol, up to Plaça del Diamant and back.
9. **La Geganta.** At the Festa Major he has a partner: Gràcia's real giants
   have danced the Ball del Festeig, a courting dance, since 2007
   (ca.wikipedia.org, Festa Major de Gràcia). A walk with
   `"festival": "festa_major"` gives him `GegantSim.partner`, `COURT` (2.9 m)
   to one side, always the same side of the square. They twirl opposite ways.
   Her skirt bumps and her legs wrap as his do. Plum and green, with plaits, a
   bouquet and no beard (`GegantFigure.new(true)`).
10. **The music (`view/sound/festa_synth.gd`).** Two gralles, the reed pipes of
    every Catalan festival, a third apart over a drum, in a tune of our own. It
    comes from where the giants are and carries 46 m, runs a little quicker
    while they spin, and the game's own music gives way to it.
11. **The band (`view/festa_band.gd`).** Two pipers and a drummer in white, with
    plum sashes and red kerchiefs, walk on El Gegant's free side and turn to watch
    when the giants spin. `GegantSim.band` places them, so a leash catches on them
    as on the giants.
12. **The capgrossos (`sim/capgros_sim.gd`, `view/capgros_view.gd`).** The
    big-heads who go with giants everywhere in Catalonia, and chase children with
    brooms. Three skip round the giants and the band on a ring of `RING` (4.7 m):
    an old man in a barretina, a lady with a bun and glasses, and a jester. A dog
    within `SEES` (4 m) has one after her for `CHASE_TIME` (4 s) at `CHASE_SPEED`
    (3.7 m/s), and she runs faster. Caught, she gets the broom, which costs
    nothing, and that one leaves everybody alone for `REST` (6 s). A taut leash
    across the shins sits one down for `SIT_TIME` (3 s) with the head back to
    front, which is a TUMBLE in the combo (`combos.md`). Only on the festival's walk.

## Tests

- `tests/unit/test_gegant.gd`: El Gegant patrols, telegraphs 0.8 s before
  twirling, drops a rosette on twirl, dog snatches rosette, twirl bump
  counts with cooldown, leg wrap counts, `festa_de_gracia.json` loads and
  passes `LayoutAudit.routes`, and `state_hash` includes `GegantSim`.
- `tests/unit/test_capgrossos.gd`: a minute of skipping through nobody and no wall,
  one broom to a dog, a taut leash and only a taut one trips, once, and the head
  goes round and comes back.
- `tests/unit/test_festa_streets.gd`: a theme to a street, everything between the
  walls and over the heads, and only on the festival's walk.
- Drive `tools/drives/festa_de_gracia.json`: El Gegant twirling in Vila,
  dropped rosette snatched, and overhead garlands spanning Carrer de la Virtut.
