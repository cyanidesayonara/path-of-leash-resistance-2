# The leash: what it does, what it costs, how we measure it

Draft 1 (PR 15 playtest). The rope's mechanics are in `rope.md`, the tug's
in `tug.md`, the whirl's in `whirl.md`. This page is the leash as a player
and a level designer meet it: the promises it keeps, the moves it gives the
dog, what each costs her, and the numbers that hold it to that. Levels are
designed around the moves listed here; a move not listed is not promised.

## The promises

Each is a check in `tests/scenario/test_leash_matrix.gd`, over every
scripted scenario (Measuring it, below), with its limit in `LeashProbe`. A
playtest replay kept as a test (`tests/replays/`) can hold the same limits.

1. **The leash never ties up the human holding it.** The hand follows the
   leash round the body (`HumanSim.follow_leash`): held out 0.45 m from the
   body's axis (`HAND_OUT`) on the side the leash leaves, turning after it
   at up to 30 rad/s (`HAND_TURN`: a whirl's coil leaving the post swings
   the leash's side by half a turn at once), by however far the leash sweeps round
   the body before it has left it (past `LEAVE_REACH`, 0.6 m from the
   axis, or down under the shoes), so a leash wound round the waist
   unwinds instead of settling a turn short. Against a post or a fence the
   hand stops on the human's side of it (`HumanSim.fit_hand`).
   On the pavement the leash slides under the shoes (`rope.md`, Feet).
   Limit: 0.1 s a run with the leash a third of a turn round its own human.
2. **The leash pulls the dog back only in a yank.** Tension holds her back
   (a dog dragging her human along goes slower, as she should), but it never
   moves her backwards against where she is going, except in the human's
   yank, which is meant to. Only the backward movement the leash accounts
   for counts: a dog turning round carries on backwards a third of a meter
   on her own momentum. In the whirl and the fling she is the anchor
   and the human swings from her: the stretch cap moves the human, never
   her (`SimWorld._step_rope`). Limit: 0.15 m a run outside a yank.
3. **A leash never coils round anyone else.** Another pair's human or dog
   can catch it, but under a full turn, so it slides off as they move.
4. **The whirl is a move the dog makes, not one made to her.** It needs a
   wrap, a hard pull and her own straining (`whirl.md`); looping a post in
   passing does not whirl, and after the fling the human is clear of the
   leash, the coil and the post (1 m from its axis) within 0.5 s.

## The moves

What the dog can do with the leash, what it costs her, and the number that
shows it (the leash lab's column, below).

| Move | How | What it does | What it costs |
|---|---|---|---|
| Tug | Pull away, hold | Drags the human off their route at up to about 1.2 m/s | Patience: a long hard pull ends in a yank (`yanks`, `dog_yanked`) |
| Plant | Hold Plant | She holds; the human walks into the leash and waits | She goes nowhere |
| Snub | Wrap a post, Plant | The post takes the pull: the human stops without moving her (`snub_lamp`: 0.01 m) | A lap of leash: about 3.4 m of reach while it pulls (`reach_lost_max`) |
| Pulley | Wrap a post, pull | Each turn adds 40% to her pull on the human (`tug.md`) | Reach: two turns cost about 4 m of 5 (`lamp_pass`) |
| Weave | Run round several posts | Shortens her leash so the human follows close behind her path | Reach and patience (`bollard_weave`: one yank) |
| Whirl and fling | Wrap a post, strain away | Swings the human round the post and flings them up to 7 m/s, about two meters | A lap and a half, a second's hard pull; 0.9 s before the next |
| Drape and hook | Over or under a bar | A handrail lets the leash slide along it; a bar drapes it or hooks it from below (`rope.md`) | Not measured yet |
| Heave | Strain away while the leash is caught round a chair, table or bench | The leash rides over it and lets go (`rope.md`, Riding over a low snag box; `terrace_snag`) | 0.8 s of hard pull: the human stops to wait |

## The drawbacks, on purpose

- **Reach.** Every coil on a post is leash she cannot run with: the coil
  itself and the detour to it. The leash is 5 m; a lap or two leaves her on
  a short tether to the post (`reach_lost_max`, 3.4-4 m).
- **Patience.** Hard pulling empties the human's patience (`tug.md`); the
  yank that follows pulls her back about 1.6 m.
- **Slack catches.** A slack leash near a post wraps it as the pair walk
  past. Looping a post in passing costs reach and tension (`lamp_pass`:
  two turns, 4 m of reach) but never whirls.

## Compromises taken

- The leash hand is not tied to where the human faces. A person holding a
  leash turns it round themselves without thinking; ours does it by moving
  the hand round the body, which on a capsule reads as the leash being
  passed behind the back.
- People's bodies push the leash aside but never hold it: no knots round a
  passer-by. Objects hold it (posts, bars, boxes); people do not.
- In the whirl and the fling the human goes where the leash lets them, not
  where the orbit or the throw would. A fling straight away from the dog
  ends short.

## Not yet: hooking things that move

Every obstacle the leash wraps is a fixed solid. A quest like stopping a
runaway pram by hooking the leash round it needs a movable prop the rope
treats as a pole that the tug can move (IDEAS.md, Leash on moving things).
The snub above is its fixed-post form, and the numbers for it already exist.

## Measuring it

`tests/lib/leash_probe.gd` (`LeashProbe`) measures one pair after every
world step; `tests/lib/leash_scenario.gd` (`LeashScenario`) is the
scripted play it measures, on the test street. `bash tools/leash_lab.sh
[scenario]` runs them all and writes `out/leash/report.md` (one line per
pair), `summary.json` and a per-tick CSV per scenario (positions, input,
drag, tension, length, contacts, coil, wraps, whirl and tug states) to
read a run tick by tick.

| Column | Meaning |
|---|---|
| `dog_dragged` | m the leash moved the dog beyond her own legs |
| `dog_held` | m of that short of where she asked to go (the tug holding her) |
| `dog_pulled_back` | m she went backwards while asking forwards, outside a yank |
| `dog_yanked` | m a yank pulled her back |
| `human_dragged` | m the leash moved the human beyond their walk |
| `own_wrap_max`, `own_wrap_time` | turns of leash round its own human, and s at a third of a turn or more |
| `other_wrap_max` | turns round any other body |
| `reach_lost_max`, `reach_lost_time` | m of leash wound up while pulling: the reel less the straight line, less 0.25 m of sag |
| `tension_mean`, `hard_share` | m/s^2, and the share of time at `TugSim.PATIENCE_HARD` or over |
| `coil_max` | turns round touched obstacles |
| `whirls`, `fling_speed_max`, `untangle_worst` | count, m/s, and s from a fling's end until the human is clear |
| `yanks` | count |

Scenarios: `heel`, `circle_human` (and `_still`, the human standing),
`lamp_pass`, `whirl_ccw`, `whirl_cw`, `whirl_then_play`, `whirl_twice`,
`bollard_weave`, `snub_lamp`, `pair_cross` (two pairs, one dog circling the
other human), and on the plaza `terrace_snag` (the PR 24 trap: the leash
round a cafe chair from both ends, the dog straining away) and `pull_far`
(a dog dragging her human across open paving 55 m out). A new move or a playtest finding about the leash gets a
scenario here and, if it is a promise, a check in the matrix test.

### PR 15 before and after

PR 15's first commit (8968644) against the branch after review, measured
with the same probe and scenarios.

| Scenario | dog pulled back (m) | s round own human |
|---|---|---|
| heel | 0 -> 0 | 12.0 -> 0 |
| circle_human | 0 -> 0 | 7.9 -> 0 |
| circle_human_still | 0 -> 0 | 3.5 -> 0 |
| lamp_pass | 0 -> 0 | 8.1 -> 0 |
| whirl_ccw | 4.8 -> 0 | 0 -> 0 |
| whirl_cw | 3.4 -> 0.01 | 0 -> 0 |
| whirl_then_play | 4.8 -> 0 | 0 -> 0 |
| whirl_twice | 9.7 -> 0 | 0 -> 0 |
| bollard_weave | 0 -> 0 | 2.1 -> 0 |
| snub_lamp | 0 -> 0 | 7.8 -> 0 |
| pair_cross (each pair) | 0.7 and 0 -> 0.01 and 0 | 3.7 and 11.7 -> 0 and 0 |
