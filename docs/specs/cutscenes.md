# Spec: cutscenes

Status: built (backlog 56, decision 30: cutscenes are in-engine 3D, with
the animated characters, the diorama lens and real camera moves). The
first is PoLR 1's "Walkies?" intro, remade.

## What a cutscene is

A cutscene is data, `data/cutscenes/<id>.json`, played by
`CutscenePlayer` (`view/cutscene_player.gd`) in a 3D world of its own: it
never touches the sim, so no walk's state hash or replay sees it. A
cutscene names:

- `length`, in seconds.
- `light`: `day` (the default) or `golden`, the lens's light presets
  (`LightPreset`).
- `room`: the modeled set it plays in (Sets, below), and `set`: boxes (`box` center,
  `size`, `color`; `glow` draws one unlit, a lamp or a screen; `moves`,
  keys `[t, [x, y, z], ease]`, carry one about, a light that comes on is
  a lit box cut out from inside its housing; a door, `open_at`, swings outward,
  away from the room, and cannot also move; no actor may cross one), built as a cutaway diorama: walls on the far sides,
  open to the camera, no ceiling, so the lens reads it as a miniature.
- `actors`: each a `dog` or a `human`, an optional `color` (Millie is
  black), with keys `[t, [x, y, z], yaw, pose]`.
  Yaw is in degrees, 0 facing -z. Poses: `stand`, `sit` (a human on a
  sofa), `crouch` (the dog low, braced to pull), `pull` (leaning back on
  the leash), `rear` (the dog up on her hind legs), `look_up` (the human
  tips back off the phone). The
  bodies are the game's (`CapsuleView`), so Millie looks as she does in
  play. Legs stride by how fast a key moves
  the actor.
- The reel is where the leash is held: in a human's hand only while an anchor is that
  `hand`, or else by itself in her mouth, on its hook or on the floor (`FilmLeash.lay_reel`).
- `leash`: keys `[t, [anchor, anchor, ...]]`, each anchor a fixed point
  or a point on an actor, named `<actor>.<point>`: a dog's `mouth` or
  `collar`, a human's `hand` (`millie.collar`, `human.hand`). Between keys the leash
  jumps, as a held leash does; along its anchors it sags into a curve,
  less as it shortens towards its length (`LEASH_LENGTH`). The leash keeps
  the player's color (decision 30).
- `camera`: keys `[t, [eye], [target], fov, ease]`, `ease` either `cut`
  (jump at the key), `linear` or `io` (ease in and out). Between equal
  keys the camera holds still; a creep is written as keys.
- `cues`: `[t, name]`, the sounds the film wants (`bark`, `door`), fired
  in order and recorded, and played by `FilmSounds`, which must know every
  name. `surf` and `drums` loop quietly under a film.
- `captions`: `[from, to, text, actor]`, a word over the scene, such as
  the phone's "...": over the named actor's head, or with no actor
  across the foot of the screen, smaller in a narrow window so the longest
  name fits in every language (`test_cutscene.gd` measures them).

Keys between two values ease as the later key says (`io` by default).
Every time is a number within 0 and `length`, in order; every actor has
a key; a fov is within 1-179; colors are `#rrggbb`. A film that breaks
one of these does not play, and says why, naming its file.

### On location

A film with a `stage`, the name of an anchor in the walk's layout, plays in
the walk's own world, with every coordinate measured from that anchor
(`FilmStage`). It has the barri's light, buildings and sea and needs no
`set`; the walk's dogs, people and pigeons are hidden until it ends, the
first dog is the breed on the leash, and the lens is on the film's camera
alone. In a walk without that anchor it does not play, and says so.

A stage called `world` is the layout itself: such a film is written in the
layout's own coordinates and plays in any walk on it.

### First sights

From behind a dog you see the ground floor. So the first ride into a barri goes
on from the arrival to `sight_<station>.json`: two moves of the camera over what
the barri is known by, about 7 s, its name and nobody in it, with the barri's
own sound. Each plays once a save, also for those who arrived before there were
any; skipping the arrival skips both. `test_first_sights.gd` holds that every
barri has one and that no camera goes through a wall or a roof.

Such a film may also have a `gull`, a `gegant`, a `gat` or a `drac` among its actors, with poses
of their own (`GullBody.ACTS`, `GegantBody.ACTS`,
`GatBody.ACTS`, `DracBody.ACTS`); a dog may `sniff` or
`plant`, and a human `film`.

A set box can be `round`, and can be `carried`: `[t, where]`, a point on an
actor (`human.hand`, `gull.beak`, `millie.mouth`) or a fixed one, with an
`offset`.

## Playing one

- The player draws over everything else (canvas layer 40, above the
  title and the metro ride), full screen, through its own viewport
  (`own_world_3d`), with its own `Look`: the day light and the
  full tilt-shift lens, framed round the actors (decision 23: the
  diorama lens belongs to the wide, staged shot).
- While it plays, the game's own 3D under it is not drawn
  (`disable_3d`) and its Music and Effects buses are muted; both come back
  when it ends or is freed. The film has a bus of its own, as loud as the
  effects, and the player's mute, on Master, holds for it too.
- It takes every key, mouse button and gamepad button while it plays, so
  nothing under it (the title, the playtest hub) sees them.
- Any key, mouse button (not the wheel) or gamepad button skips it, once it has played
  `SKIP_AFTER` (0.25 s, so the press that started it does not). A hint,
  "any key skips", fades in at 1.2 s in the bottom right corner.
- It fades out over its last half second and says `finished(skipped)`.
- In a drive (`app/drive_cutscene.gd`, a `cutscene` step with its
  `path`, an optional `skip_at` and `shots` times) it is stepped one frame
  at a time at 1/60 s, so a drive's report is the same on every run; the
  skip is a real key press, and the film's last state is the drive
  state's `cutscene`.

## Sets

A film with a `room` plays in a modeled set (`FilmRoom.ROOMS`): `piso`, the
flat; `plaza`, a square with a metro mouth; `station`, the gates; `lookout`,
a terrace over the city at sunset. Each is one mesh, built and baked by
`tools/sculpt/piso.py` and `tools/sculpt/sets.py` (run them again to change
one; never edit a `.glb`). As it is written, `tools/sculpt/slim.py` takes out
what moves the picture less than a pixel, more the further off it is, and the
backs of solid things past the stage: a film's camera stays within 3.6 m of
the middle to each side, 3 m up, and 4.5 m behind to 5.5 m before it. The soft
light, sky and bounces are in its vertices, the sun is live on top, and
`FilmRoom.LIGHTS` says how the set and the actors are lit. `"light": "golden"` gives the piso its evening. A film may
still add `set` boxes: a light that changes, a mug (`"mug": true`).

No place is a real one and no sight of Barcelona is modeled (decision 34).

### The piso

Invented, and nobody's: a rented flat in an old house. Vaults between beams,
a floor of hydraulic tiles in a pattern of our own, a kilim, striped paper up
to the picture rail, a teal sofa that has seen things, books, plants that are
winning, the washing by the balcony, a butane bottle and a guitar. Millie's
portrait in oils over the sofa is the game's own Millie, painted by
`tools/paint_portrait.gd`. Tofu has the arm of the sofa. The front door is
hinged on the right and swings into the flat (`door_at`): whoever is near
must stand clear, which a test holds every film to.

## Acting

- `looks`: `[t, at]`, what an actor looks at from `t`: an anchor
  (`human.phone`, `millie.head`, `tofu.head`), a point, or null. Eyes go
  first and all the way, the head most of it.
- `faces`: `[t, name]`, over the pose's own: `HumanBody.EXPRESSIONS` for a
  human, `FilmActing.FEELINGS` for a dog (ears, tail, neck, eyes).
- `hops`: `[from, to, height]`. A hop crouches before, stretches through the
  air, and lands flat and wobbling (`FilmActing.stretch`), keeping its volume.
- `shakes`: `[t, size]`, a knock the camera feels.
- A `cat` sits, washes, is `wary`, puts a paw out (`swipe`)
  or sleeps curled up (`sleep`).
- A human being pulled is `fly`, then `stumble`: their arm goes to the leash.
- `ease` may also be `in` (gathers speed) or `out` (loses it). Feet go at the
  speed the ease has at that moment, so they do not slide.
- Nobody jumps. A body eases into every pose (`EaseSpring`, and the bodies'
  own blends), and starts the film already in its first one. A `cut` in an
  actor's keys belongs on a cut of the camera, and a thing changes hands where
  the two hands are.
- What somebody says is a paper bubble over their head (`FilmBubble`); a line
  with no actor is a title low in the frame. A film is letterboxed.

Each beat gets one idea and one look to carry it: who sees what, then who
sees that they saw.

## Walkies?

The intro, 16.5 s, no words. Morning in the piso. The human on the sofa with
the phone, Tofu washing on its arm, Millie sitting by the door. She looks at
them, at the leash on its hook, at them, and jumps for it. She trots it over,
sits and hopes. They glance at her ("...") and go back to the phone. She
looks at Tofu, who has seen this before; puts the reel in their hand; turns,
goes low, and looks fierce. They look up a moment too late: off the sofa and
across the room by one arm. Millie leaps at the door's handle, the door swings
in, and they are gone. Tofu goes on washing.

It plays when Play is chosen on the title with a save that has no
progress (no finished walk, no station but the first) and has not seen it
(`intro_seen`, set as it starts), before the first walk begins (`docs/specs/first-walk.md`): once, so
Play again, after a relaunch, starts the walk at once. Continue never
plays it. A save without `intro_seen` has not seen it, so no older save
needs a migration.

## At home

What happens in the piso between walks, on the way from the results card to
the map (`SessionHome`): one film at most, each once a save
(`SaveProgress.films`), and none after a walk that already showed a stamp's
film. They hold for a player's own walks only, never a drive or a replay.

| Film | When | What |
|---|---|---|
| Home (`home`, 10.5 s) | one walk finished | Her human falls onto the sofa for the rest of the year. When they open their eyes she has the leash in her mouth. |
| The mug (`mug`, 11 s) | three different walks finished | Tofu, a mug, and a long look. It goes over the edge. The human looks at Millie. |
| The nap (`nap`, 12 s) | six finished | Evening. They are asleep with the phone in their hand, and Millie gets up beside them. |
| The crack (`cracked`, 9.5 s) | the first walk lost | The phone is mourned. She comes over, low, and is forgiven. |

## Arrival

The first time the metro brings the dog to a barri, 6.5 s, one word.
A stair mouth in a plaza, a red diamond with a paw on it over the steps. Nothing, then
Millie bursts up the steps first, the leash taut down the stairs behind
her; her human comes up after, phone first, and looks up from it ("...")
while she checks left and right. The barri's name hangs over the shot.

It plays after a metro ride (`Session.switch_walk` with `by_metro`) into a
station the save has not arrived at (`SaveProgress.arrived`, kept in
version 4), once: a restart, a walk picked from the walks menu or the
title, and Continue never play it. The walk holds still under it
(`Session.film`, `menus_freeze`). One film serves every barri: a caption's
`{barri}` is filled with the station's name (`Cutscene.fill`, a drive's
`cutscene` step takes `fill`).

## Stamp

A barri's core walked, 5.5 s, played over the results card the first time
the walk stamps it (`SessionUi.check_mission_done`). The T-Passeig is
contactless, as Barcelona's cards are, and lives on the human's phone: a
stamp is a tap, never ink. A validator at a station gate. Her human holds
the phone over the reader, reading it, and nothing happens; Millie rears
against them, the phone dips, the reader beeps (`beep`) and its light goes
from amber to green. "Validated: {barri}". The human looks up ("...") and
back down. The results card's line keeps the word: "Stamped: Gràcia."

## Finale

The last barri stamped plays the finale instead (`Progression.all_stamped`),
12 s at golden hour (`"light": "golden"`): a lookout wall above a dusk city
of lit windows and a sea glow. Millie pulls to the wall and rears on it;
her human comes after, looks up from the phone at 5.2 s and stays looking
("..."). "Every barri, walked." The camera cranes back to the wide shot.
The city is roofs, water tanks, aerials and lit windows, and no sight of
Barcelona's among them (decision 34).

## Checks

- `tests/unit/test_cutscene.gd`: keys ease and cut as written; the leash
  sags, straightens past its length and never goes through the floor;
  cues fire once each in order and the film finishes once; a skip before
  `SKIP_AFTER` is ignored; what counts as a skip (not a release, a
  repeat, the volume keys or the wheel); a drive's film hears only the
  drive's press; every bad film above says why; Walkies? reads whole; and
  the player built without a scene tree puts each body where its keys
  say, the leash on its anchors, and fades to black at the end.
- `tests/unit/test_save_progress.gd`: `intro_seen` is kept, is not
  progress, and an older save has not seen the intro.
- `tools/drives/walkies.json` (CI's proof and the full tier, with its
  expects): plays the intro through (finished, not skipped, every cue
  fired, 16.5 s) as a budget sample, and again skipped by a real key press
  at 2 s (skipped, under 2.1 s), with shots for the capture sheet.
- `tools/loop_walk.gd` (full tier): Play on a new save plays the intro, a
  key skips it and the first walk begins, with no map or arrival film;
  Continue never shows one.
- `tests/unit/test_cutscene.gd`: the arrival reads whole, Millie comes up
  before her human, and its caption names the barri once filled.
- `tests/unit/test_save_progress.gd`: each arrival plays once and is kept.
- `tools/drives/arrival.json` (with expects): the arrival played through
  and skipped.
- `tests/unit/test_cutscene.gd`: a set box moves and cuts as written and a
  still one stays; a moving door and an unknown light say why; the stamp
  beeps while Millie rears, its light comes on at the beep and not before,
  and its caption names the barri; the finale reads whole at golden hour
  and its camera ends wider than it starts.
- `tests/unit/test_progression.gd`: `all_stamped` only once every core is.
- `tools/drives/stamp.json`, `tools/drives/finale.json` (with expects):
  each played through and skipped.
- `tests/unit/test_cutscene.gd`: every film in the piso reads, and nobody is
  in the way of its door; a face, a look, a room or a hop that cannot be
  played says why; a hop keeps its volume and settles; the films at home come
  in their order, once each, and the save remembers.
- `tests/unit/test_film_motion.gd` (full tier): every film stepped at 60
  frames a second; no hand, foot, head or tail changes its step by more than
  20 cm in a frame, but at a cut of the camera; no camera leaves the stage of
  its set; and the gull's sandwich changes hands within 12 cm.
- `tools/drives/at_home.json` (with expects): the four at home, to the end.
