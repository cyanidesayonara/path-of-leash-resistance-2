# Spec: the camera

Status: draft 3, 2026-12-12 (DECISIONS.md 11; surveillance mode added as
a candidate). Numbers are starting points to tune by playing. Sources are
at the end; lines marked [inference] are our own design reasoning, not
sourced practice.

## What it must do

1. **The dog, the human, the rope and how it is wound are always readable.**
   Which side of the pole the rope is on, and how many coils, is the game.
2. **Circling a pole is easy.** The camera never spins with the player and
   never yanks the controls round.
3. **Hazards are seen in time.** A scooter coming from behind is on screen
   at least 1.5 s before it arrives.
4. **It is never noticed.** Players notice cameras only when they fail.

## The lessons it is built on

- Auto-yaw follows the dog's actual velocity, never the stick, so it never
  swings into a wall she is pushing against (Nesky #23).
- **Never rotate toward nearby targets**, which causes constant spinning.
  Move sideways or back instead (Nesky #31-32). A pole is a nearby target:
  this is exactly the walk prototype's 794-degree spin.
- Pitch, distance and FOV are driven together from one parameter, and FOV
  stays fixed while distance changes, so nothing pulses in size (Nesky #16).
- On rises, go up and over rather than around (#11). Thin things like poles
  may pass through the view (#9).
- Authored hints beat raycasts in tight spaces (#29); never take control
  abruptly (#34).
- Nintendo's parallel camera (3D Land, 3D World): a stable direction means
  fewer lost players, and multiplayer framing is easier.
- The walk prototype: recentre only while the dog runs away from the camera;
  never in a whirl; hold the control frame while a direction is held; dither
  away anything between camera and pair.

## The rig

A pivot following the framing point, a yaw and pitch arm, and a
`SpringArm3D` (sphere 0.3 m, margin 0.1) that ignores the pair and every
fadeable layer. Pull in instantly, ease out with a 0.4 s half-life. The
camera logic is pure functions over sim and registry state in
`view/camera/`, so it runs headless in tests. Only the final transform
touches a node.

## Framing

- **Framing point:** the weighted centroid of the dog (1.0), the human (0.7)
  and the rope's midpoint (0.5), plus look-ahead.
- **Look-ahead:** the dog's velocity times 0.35 s, capped at 2.0 m, Y ignored,
  smoothed with a 0.2 s half-life.
- **Hazard pull:** hazards within 18 m with a predicted time to contact under
  2.5 s join the group at weight 0.3. They pull the frame without
  centring it.
- **Dead zone:** 0.6 m round the framing point.
- **Smoothing:** a critically damped spring, half-life 0.18 s (0.12 s while
  sprinting).

## Zoom: pitch, distance, FOV

- FOV is fixed at a 58-degree vertical default (user range 50-75).
- One zoom parameter t from 0 to 1 drives pitch from 24 to 46 degrees and
  distance from 7.2 to 13 m (DECISIONS.md 57; it was 38 to 58 and 8).
- It looks 7 degrees over the pair (`CameraLook`), so they stand low in the
  picture and the street fills the rest; from 50 degrees up it looks at them.
- t comes from the group's bounding radius r: distance needed =
  (r + 1.5 m) / tan(fov / 2). A 5 m leash (r about 3 m) gives about 8.1 m.
- Narrow-street zones add 0.3 to t: higher and further, not pushed in.

## Yaw

- Recentre behind the dog only while she runs away from the camera: a
  cos-squared falloff, zero past 75 degrees, and only when she is faster than
  1.5 m/s. At most 60 degrees per second, times the player's auto-centre
  strength (0-1, default 0.6).
- No recentre for 2.0 s after any manual camera input.
- Never recentre while winding or whirling.
- **Street hints:** in a street zone, ease toward the nearer of the two
  street-axis directions at up to 30 degrees per second, only when within 60
  degrees of it. Zones are authored in the layout data.

## Pole modes

- **Winding** when the rope has more than 0.5 wraps on a pole; **whirl**
  when the human's angular speed round a pole exceeds 90 degrees per second.
- In both: the pole joins the group at weight 1.5, the radius becomes the
  leash length plus 1.5 m, pitch rises to 60-65 degrees so the coils read,
  and yaw freezes. Blend in over 0.4 s.
- **Fling:** follow the flung human at a weight that decays over 1.5 s, then
  return. The art direction's slow-motion beat happens here.

## Occlusion: in this order [inference]

In a 6-10 m street with 14 m facades, pushing in would collapse the framing
of a pair 5 m apart. So:

1. Yaw toward the street axis (the zone hint).
2. Raise the pitch (go over). The arm goes over any solid whose top is
   0.4 m or more below its end: a bollard, bench or bin by the pivot never
   pulls it in (the soak found the dog lost for 1.8 s that way).
3. Dither away what is still in the way. Each frame, capsule sweeps (radius
   0.25 m) run from the camera to seven points: the dog's head and body, the
   human's head and torso, and three points on the rope. Anything hit that
   is not the pair or the rope fades to 15% in 0.12 s and back in 0.4 s.
   Balconies, awnings and umbrellas sit on a fadeable layer and never push
   the arm in. A solid's dressing (a tree's crown, a facade's balconies)
   fades with it when either is in the way, each tested by its own box, so
   a crown fades its tree but a balcony does not widen its facade down to
   the pavement. A facade within 1.5 m of the near plane is cut away fully.
   The web's renderer cannot draw a mesh half see-through, so there anything
   past half faded is left out whole and keeps its shadow.
4. Push in, only as a last resort.

Fallback: the pair and the rope draw a depth-fail silhouette in the player's
colour when hidden (the Mario Odyssey approach).

Vertical: the pivot's height follows the ground smoothly and ignores hops.

## The street camera

A second, high camera (pitch 55-65, no auto-yaw, zone yaw only) for players
who prefer it. One button switches. It is also co-op's shared camera. Like
every camera the dog is played from it stays sharp: the tilt-shift lens is
for the overview (DECISIONS.md 23).

## Overview

V zooms out from play to the whole layout and back (`Overview`,
`--view=overview`): over 1.2 s, eased at both ends, the camera rises to
look down at 52 degrees, always with the sea at the bottom as Barcelona draws
its maps (`skyline.md`, Which way up), swinging round the shorter way and held
there while play's camera turns underneath. The barri's own ground and its name
before it fill the picture, every corner in it (`Overview.pose`), and the
tilt-shift lens eases in with it. The barri's haze thins
to a quarter on the way up (`Look.OVERVIEW_HAZE`): from there the whole barri
is as far off as a hill is in play. Zooming in drops back
to the dog the same way. Play goes on underneath, steered from the side
the overview looks from (Input, below); the whole barri is kept sharp, but before anything
else that moves matters (a threat, a telegraph), the overview either pauses
play or keeps it sharp too (`tilt-shift.md`, Rules). Once there are barris it
frames the current one, and the trip to the next (IDEAS.md, dioramas
floating in a void).

## Modes by situation, no default yet

Santtu, 2026-12-06: the camera changes with the situation, and which mode
is the default is left open until playing shows what works. The follow
camera above is the first one built, not the chosen default. Candidates:

- **Follow (chase):** the rig above, behind and above the pair.
- **Over the shoulder:** the same rig, low and close behind the dog.
- **Street:** the high camera below.
- **Side-on:** a sidescroller view on a fixed plane, for vertical set
  pieces such as climbing the Sagrada Familia scaffolding.
- **Surveillance:** cameras placed round the level that swivel and zoom to
  keep everything in view, the game picking which one (VISION.md question
  8, option A). Cuts never land while winding or whirling, the held
  control frame carries across a cut, and cameras change with hysteresis
  [inference]. Built to compare with follow (DECISIONS.md 26):
  `SurveillanceRig`, on C and `--camera=surveillance`. Mounts are layout
  anchors of kind `camera` (y is the mount height; Plaça del Sol has six,
  on its corners and over two street mouths). The pick is the mount that
  sees the most of the seven sample points per pair (solids it cannot
  fade hide them), less 0.08 a meter of distance and more past 30 m. A
  cut needs a score 1.5 better, 2 s since the last cut, and no leash wound
  past half a turn and no human whirling or flung. The mount swivels to
  the pairs (look half-life 0.25 s) and zooms by field of view to fit them
  with 2.5 m to spare (24-58 degrees, half-life 0.6 s). The keys steer by
  the picture, so a cut turns them once a direction is let go; held, they
  keep their heading through it (ControlFrame). Without mounts the mode
  draws as follow. Known: a lamppost between a mount and the pair still
  counts as seeing round it (a thin pole hides little of the samples).

A zone or set piece names its mode in data (the registry's camera field
and layout zones), never in code. Every mode is switchable on a debug key
and a launch flag, so modes can be compared by playing before one becomes
the default; backlog 18 builds them that way.

## Input

- **Steer by the picture.** Up on the keys or stick is where the camera on
  screen looks: in play, zoomed out and on the zoom either way, not by
  play's rig, which keeps turning under the overview
  (`FollowCamera.control_yaw`, applied by `FollowCamera.steer`). The hold
  below comes first: a direction held through a zoom keeps its heading
  until it is let go. Santtu's PR 29 playtest found the keys on play's yaw
  while zoomed out; `tests/unit/test_overview.gd` presses up through a zoom
  out and back from every camera, and `check.py control-yaw` fails `app/`
  or `ui/` code that reads the rig's or the overview's yaw or turns input
  itself.
- **Hold the control frame** while a direction is held (the walk's rule). On
  a stick, hold it while the magnitude stays above 0.25. Re-lock when it
  returns to the dead zone, or when its direction turns more than 70 degrees
  in 0.2 s. Blend old to new over 0.25 s.
- **The player's hand on the camera** (`CameraHand`, read by
  `CameraInput` in live play; Santtu, 2026-12-16: to look round for the
  pigeons). A right drag turns and tilts it, 0.15 degrees per pixel, the
  cursor held while it lasts. The first pad's right stick, or Z and X,
  turns it: an S-curve (exponent 2) past a 0.2 dead zone, at most 150
  degrees per second of yaw and 90 of pitch, easing to a stop over the last
  10 degrees before the pitch limits (20-70). Tilting stops at a limit; a
  mode whose own pitch lies outside them (shoulder, 18) keeps it until the
  player tilts. The mouse wheel, or - and = (keypad too, repeating while
  held), zooms in steps of a tenth (1.1 times the arm a notch, a touchpad's
  fraction of a notch for less), from 0.6 to 3 times what the mode would
  choose; the arm eases there at the pivot's half-life, so a notch reads as
  a glide, not a jump. Keys are read by position, as `InputSetup` binds
  them. A touch holds off the recentre for 2.0 s (Yaw). The zoom and tilt
  stay until the player changes them, or a new walk or a restart starts a
  fresh camera; they are not saved. The side-on camera takes none of it,
  the shared co-op camera still fits both dogs however far in it is zoomed,
  and the split screen, menus, the map, photo mode, the title, a flythrough
  and the overview take no camera input; drives use the `camera_hand` step.
  `tests/unit/test_camera_hand.gd`, `tools/drives/camera_hand.json`.

## Co-op (two pairs)

- **Shared street camera** while both pairs fit: pitch 55, no auto-yaw
  (any yaw shifts the other player's controls), zone yaw only at up to 20
  degrees per second, zoom fitting both groups: far enough that every dog
  projects inside 85% of the frame, and never so short that one leaves it.
  The arm follows a growing zoom at once; its 0.4 s ease-out is only for
  what an obstacle took.
- **Dynamic split** (the Lego approach) once the pairs are more than 22 m
  apart (3 m hysteresis): the split line is perpendicular to the line
  between them, so where each one is stays readable. Each half runs the
  single-player rig. Godot has an official MIT dynamic split-screen demo to
  start from.
- A fixed vertical split as an option (not built).
- As built (backlog 21, `SplitScreen`, `PairSlice`): each half is a
  street-mode rig over one pair, on the shared camera's yaw when the cut
  happens, so neither player's controls turn at the cut or the join. Pair
  1 is the main camera, pair 2 a SubViewport drawn over it with a
  shader that keeps its side of the cut and draws the line. Over 0.35 s
  after the cut each half slides its pair to the middle of its half. No
  split in the overview (V) or while a drive holds the camera. In a
  dollhouse each half has its side camera (`dollhouse.md`). Occlusion
  fades look from both cameras.
- Keys: two at one keyboard, player 1 has WASD, left Shift, Space and
  player 2 the arrows, right Shift, right Ctrl. Pads go to players in order
  of connection; one pad with two players is player 2's.

## Accessibility

Camera speed 0.25-2x; auto-centre off or 0-100%; FOV slider; shake 0-100%
(default 50); cut instead of blend into pole modes; a "street camera always"
preset; a reduced-motion cap of 45 degrees per second on automatic camera
motion; silhouette colour and strength; tilt-shift off, subtle or full.

## Automated tests

Scenario tests drive scripted input headless, write a per-frame trace (CSV)
and assert. Golden traces are diffed on every camera change.

| Scenario | Pass when |
|---|---|
| Circle a pole 5 times (keys, then stick) | total automatic yaw under 90 degrees (the walk managed 39); peak automatic yaw speed under 60 deg/s |
| Whirl 3 s, then fling | no yaw change in the whirl; human and pole on screen every frame; flung human on screen within 0.5 s |
| 90-degree corners in a 6 m street, both ways | the dog never hidden more than 0.25 s at a time; at least 97% of the seven sample points visible over the run |
| Run under balconies | spring arm never below 70% of its target length |
| A scooter from behind at 6 m/s | on screen at least 1.5 s before contact |
| Two pairs split and merge | at most one split change per 2 s; each control frame turns at most 10 degrees during a merge |

Global metrics on every scenario: angular velocity, acceleration and jerk
(peak jerk under 2000 deg/s3 outside cuts); the share of frames with the
dog, human or rope outside the inner 90% safe frame (under 1%); the longest
continuous occlusion; control-frame turn while input is held.

## Feel card (M2)

1. Circle a lamppost five times with the keys, then with a pad: the view
   stays calm and the coils read.
2. Whirl your human and fling them: the camera frames the pole, then follows
   the flight, then settles.
3. Run a narrow street with balconies, turning corners: you never lose
   sight of the dog, and the camera never jams into a wall.
4. Switch to the street camera and back: which do you play in?
5. Two pairs: walk apart until the screen splits and back together: does
   the split ever confuse you?

## Sources

John Nesky, "50 Game Camera Mistakes", GDC 2014 (gdcvault.com/play/1020460;
summaries habr.com/en/post/272401, habr.com/en/articles/272825); Itay Keren,
"Scroll Back" (gamedeveloper.com); Iwata Asks, Super Mario 3D World;
PlayStation Blog on Astro Bot (2019, 2024); Cinemachine position and group
composer documentation; Haigh-Hutchinson, Real-Time Cameras (excerpt,
gamedeveloper.com); the EuroCG 2018 fair Voronoi split-screen paper; the Godot
dynamic split-screen demo (asset 2806); Godot 4.7 SpringArm3D documentation;
Xbox Accessibility Guideline 117; gameaccessibilityguidelines.com.
