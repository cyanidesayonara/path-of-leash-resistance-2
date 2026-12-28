# Spec: the pigeons (the first temptation)

Status: draft 1, 2026-12-12. The first temptation (VISION.md pillar 2,
temptation against duty) and the first sounds. Sources: PoLR 1's pigeon
game (`docs/research/2026-12-06-polr1-content-catalogue.md`: "creep and
bark to burst flocks", kept). Numbers are starting points to tune by
playing; lines marked [inference] are our own design reasoning.

## What it must do

1. **A flock pecks off the route.** A layout names the spots a flock may
   land on as anchors of kind `flock` (ids `pigeons_<letter>`, never
   `<prefix>_0`, which would read as a route). The flock starts on the
   first spot by id. Every spot is off the human's route, at least
   `ROUTE_CLEAR` (5 m) from it, so getting there means dragging your human
   off their way: that is the temptation [inference]. No two spots are more
   than 90 m apart: a goal can ask for the flock twice, and one that flew to
   the far end of a big barri could not be reached before the walk was over
   (`tests/unit/test_barri_size.gd`).
2. **It pecks.** `BIRDS` (7) birds stand within `SPREAD` (1.4 m) of the
   spot. Each takes a `HOP` (0.15 m) step every `HOP_MIN` to `HOP_MAX`
   (0.6 to 2.0 s), staying inside the spread, and faces the way it hopped.
3. **A charge bursts it.** The flock bursts when a dog comes within
   `STARTLE_RADIUS` (3 m) of any bird faster than `STARTLE_SPEED` (2 m/s,
   under half her trot), or within `PANIC_RADIUS` (1 m) at any speed, or
   a human comes within `HUMAN_PANIC_RADIUS` (1.2 m). A dog on a pad can
   creep up slowly; on keys she always trots, so she bursts it from 3 m.
4. **It flies to the farthest spot.** Of the other spots, the flock takes
   the one whose nearest dog or human is farthest away (ties by id). With
   one spot, it circles back to the same one. Each bird leaves within
   `LAUNCH_SPREAD` (0.25 s) of the burst and flies an arc to its own place
   in the new spread: `flight = max(FLY_MIN, distance / FLY_SPEED)`
   (1.2 s, 7 m/s), peaking `min(PEAK_MAX, PEAK_BASE + PEAK_PER_M *
   distance)` (5 m, 2 m + 0.12 per meter) above the straight line.
5. **It lands and pecks again.** When every bird is down, the flock pecks
   at the new spot. A dog still near it bursts it again.
6. **It counts.** `bursts` counts every burst, for goals that come later
   ("burst the pigeons three times").

The flock is sim state (ARCHITECTURE.md rule 2): its own random stream
(`pigeons`), stepped after the bodies move, written into the state hash.
Birds are not bodies: nothing collides with them and the leash passes
through them.

## The first sounds

Grey-box sounds, the way the plaza is grey-box geometry: made in code
(`view/sound/sound_synth.gd`) when the session starts, so no audio file is
in git and nothing is downloaded. Recorded CC0 effects with spatial sound
replace them in M3 (VISION.md, Audio; LESSONS.md). The view plays them and
never writes to the sim.

- **Flutter:** wing claps, a burst of noise pulses at about 18 a second
  that thins out over 0.9 s, played at the flock when it bursts.
- **Coo:** a low warble, 0.6 s, from the pecking flock every 3 to 8 s.
- **Taut:** a short dull thump when a leash that was slack for 0.4 s
  snaps taut (`stretch` from under 0.98 to over 1.02), quieter than the
  rest so it never nags [inference].

All three are `AudioStreamPlayer3D`s, so they come from where they happen.

## How it fails

- **Never seen.** A flock on a spot the camera never frames is no
  temptation. The spots are in open paving the follow camera passes.
- **Always bursting.** A spot near the route is burst by the human
  walking by, and the flock flies about with no dog doing anything. The
  layout test holds `ROUTE_CLEAR`.
- **Landing in a solid.** A spot's spread overlapping a solid puts birds
  inside a bench. The layout test holds every spot clear by `SPREAD`.
- **Nagging sounds.** The taut sound fires on every small tug. Its slack
  time and thresholds keep it to real snaps; the feel card asks.

## Tests

- `tests/unit/test_pigeon_sim.gd`: pecking stays inside the spread; a trot
  bursts from inside 3 m and not from outside it; a creep does not burst
  until 1 m; a human bursts it at 1.2 m; the farthest spot is chosen;
  every bird lands; two worlds from the same seed hash the same.
- `tests/unit/test_pigeon_layout.gd`: every flock spot in every layout is
  clear of solids by `SPREAD` and of each route by `ROUTE_CLEAR`.
- `tests/unit/test_sound_synth.gd`: each sound is mono 16-bit, the
  length it says, never silent and never clipped.
- `tools/drives/pigeons.json`: the flock pecking, the dog charging, the
  flock in the air and landed on the next spot.
