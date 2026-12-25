# Spec: the first ten minutes

Status: built, awaiting its feel play, 2026-12-25. What a new player sees from
Play to the first results card, on this site or any other. Santtu, the same
day: "The tutorial could even give the player a little demonstration before
asking them to do the trick."

## What was wrong

A new player pressed Play and got a film, a map with one open station, a list
with one walk, a metro ride, a second film, a third, and then a list of seven
errands. The leash, which is the game, was errand six. The list was so tall
that it covered the dog.

## What it must do

1. **From the door to the street.** Play on a save with no progress plays the
   intro once and goes straight into the first walk. No map, ride or arrival:
   they live in Gràcia. Play again, with still nothing finished, goes straight
   to the walk. The map comes after the first results card.
2. **One lesson at a time.** A mission with `"lessons": true` is taught in
   order. The panel shows the lesson it is at, how it is done and nothing
   else; the usual list comes back when all are met. A lesson met early counts
   and is never asked for.
3. **The leash comes first.** Round the lamp, the whirl, then sniff and mark
   beside the same lamp, the walk to Plaça del Sol, pigeons and a tree to dig
   at. A newcomer has whirled their human in the first minute or two.
4. **Shown before it is asked for.** A goal's `shown` names the pole its trick
   is done at. When the dog is within 9 m of it, a ghost of her and her human
   runs once round the real lamp, pulls and sends the human flying, in about
   seven seconds. The panel says WATCH meanwhile. It is shown again after 22 s
   without the lesson met. Doing it yourself ends the showing.
5. **The human waits.** A goal's `waits` names the route point the human
   stands at until it is met, looking at the phone with none of the
   autopilot's events. They wait 150 s in all and then walk on, so nobody is
   ever stuck.
6. **No failing.** The phone cracks but never breaks on a walk of lessons.
7. **The walk starts beside the lamp**, at `lesson_human` and `lesson_dog`,
   with the lamp in the first frame.

## How it is made

- `sim/demo_trick.gd` is a small `SimWorld` of its own with the pole and what
  stands within 9 m of it, where a script runs the trick on the real rope. So
  the demonstration can never show something the game does not do.
- `view/demo_ghost.gd` draws that world with the walk's own bodies and leash
  in one glowing shader.
- `app/session_lessons.gd` decides when. It reads the walk and never writes
  it, so a replay is the same with or without it.
- Waiting is in the sim (`MissionSim`), and in the state hash of a walk of
  lessons only: other walks hash as before.

## Tests

- `tests/unit/test_lessons.gd`: the trick ends in a whirl at every pole a
  lesson is shown at and leaves the walk's own world alone; the human waits and
  then walks on; the phone does not break; the first unmet goal is the lesson.
- `tests/unit/test_first_walk.gd`: the seven lessons load and the route is
  walkable.
- `tools/loop_walk.gd`: Play on a new save goes film, walk, results, map.
- The mission bots play it to three stars.
- Drive `tools/drives/first_walk.json`.

## For the feel play

- Did you know what to do at every moment without being told outside the game?
- Did the ghosts make the whirl clear, or only strange?
- How long was it before you first laughed?
