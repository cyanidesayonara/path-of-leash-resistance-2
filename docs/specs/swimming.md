# Spec: swimming

Status: built for Badalona, awaiting its feel play, 2026-12-27. Santtu: "shouldn't we be able
to swim in the sea? At least a little bit. Maybe up to the pontoons that are there. Both the
dog and the human should be able to swim."

## What it must do

1. **The sand goes on.** Where a layout says so, nothing stops a body at the water's edge. The
   seabed shelves down as it is drawn: `SwimSea.bed` and `Coast.slope` are one curve, bay by
   bay.
2. **Both float.** A dog stands until the water is 0.36 m deep over her feet and a human until
   1.2 m, their chest. Past that they swim, at the water's height, however deep it is.
3. **A swimmer is slower.** A dog keeps 0.55 of her pace and a human 0.6. Wading comes in
   between. A dog afloat cannot plant her feet, dig or do her business.
4. **The phone.** A swimming human holds it up out of the water and does not text, so nothing
   breaks it there. Water never takes a crack: the sea is a rest from the street.
5. **The leash floats.** It lies on the sand under shallow water no more than on the bottom of
   the sea: its floor is the surface. The human's hand is held over it.
6. **As far as the floats.** A line of red and white floats runs from the sand out and along,
   with yellow buoys on it (`world/swim_line.gd`). It holds a body as a wall does, without
   being one: it is a limit, not a solid, so a leash cannot catch on it. Nobody swims under the
   pier or in the port.
7. **It scores.** The trick DUNK, 300, when a pair's human is afloat, once until they are dry.
8. **The goal `swim`**: `seconds` (default 10) with the dog and her human both afloat, added up
   over the walk.
9. **It costs the others nothing.** A layout with no `swim` has no sea in its sim, and its state
   hash is what it was.

## The data

```json
"swim": {"shore": 143, "far": 166, "sand": 0.08, "level": -1.3, "span": [-50, 180],
	"zones": [[-48, 9], [21, 178.5]]}
```

`shore` and `far` are z, where the sand begins to shelve and how far out one may go. `span` is
the stretch of shore that is sea, and `zones` the parts of it one may swim in, west to east.

## How it looks

- A dog paddles with her head up and her tail out behind (`view/off_ground.gd`). Out of the
  water she drips and then shakes herself (`view/swim_view.gd`).
- A human swims on their front, kicking, with the phone held high and a worried face. Now and
  then they say so.
- Rings widen behind a swimmer, and going in makes a splash (`view/sound/swim_synth.gd`).
- Others are in too (`view/sea_swimmers.gd`): most do lengths along the shore, some stand up to
  their necks and talk. They leave everybody room, and nobody is in at night or in the rain.
  Drawing only: the sim does not know them, and no leash catches on them.

## Tests

- `tests/unit/test_swimming.gd`.
- `tests/unit/test_badalona.gd` loads the walk First Swim of the Year; the mission bots swim it.

## Later

The other barris with a beach (Barceloneta, Sitges, Tarragona, Sant Adrià); a wave that carries
a dog in; a stick thrown out to sea (`docs/IDEAS.md`).
