# Spec: the tilt-shift lens

Status: draft, to prove in M2 (DECISIONS.md 7).

## What it is

Real tilt-shift photos of a city look like a model because of a few things
together:

1. a narrow band in focus, with blur growing above and below it,
2. a high camera looking down at 30-60 degrees,
3. boosted saturation and contrast,
4. movement that reads slightly fast and stiff, like toys.

A blur alone, from a low camera behind the dog, reads as ordinary depth of
field, not as a miniature. So the lens is strongest in the high street camera
and gentler in the follow camera.

## How (Godot 4.7)

- **Option 1, a screen-space band shader:** blur by screen height around a
  focus line that tracks the dog's screen position. Cheap and predictable,
  and it reads as a photograph. It ignores depth, so a tall building in the
  focus band stays sharp.
- **Option 2, depth of field** (`CameraAttributesPractical`, far and near
  blur) focused on the dog's distance. Physically right, but its cost grows
  with blur size and it softens the far street evenly.
- **Likely answer:** the band blur as a `CompositorEffect` compute pass
  (`POST_TRANSPARENT`, resolved depth, half resolution, separable blur),
  weighted by depth so near and far objects inside the band still soften a
  little, plus a colour grade (+15-25% saturation, a slight S-curve). Built
  in-house; see `docs/research/2026-12-06-rendering.md`.

## Rules

- Never blur gameplay. Anything the player must react to (a telegraph, a
  threat, a goal marker, the rope, the pair) is in focus or carries an
  in-focus marker. An audit checks this from fixed camera spots.
- The strength follows the camera's pitch: full at street-camera height,
  about a third at the follow camera, off in tight interiors.
- It is a setting (off, subtle, full), and it is full in a photo mode.
- Budget: at most 1.0 ms at 1080p on the low-end target.

## Numbers to tune in play

Band height (start at 30% of the screen), maximum blur radius (start at 8 px
at 1080p), falloff curve, saturation boost, pitch-to-strength curve.

## How it can fail

- It hides things the player needs to see. The audit and the in-focus
  markers guard against this.
- It makes some players feel ill or tires their eyes, so the setting exists.
- Text drawn into the world (shop signs, street names) is unreadable when
  blurred. Signs the player needs are placed in the band or drawn as UI.

## Feel card (for the M2 look test)

1. Street camera, lens full: does the plaza read as a miniature model?
2. Follow camera, lens a third: does it still feel like a diorama, or just
   blurry?
3. A threat (a scooter) coming from the blurred top of the screen: is it
   seen in time?
4. Circle a lamppost five times: is the rope always sharp?
5. The lens off and back on: which do you prefer after five minutes?
