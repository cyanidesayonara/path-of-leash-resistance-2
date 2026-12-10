# Spec: the tilt-shift lens

Status: built for the look test (backlog 20, `look.md`); its numbers wait
on play (DECISIONS.md 7).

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

## As built (backlog 20)

`view/tilt_shift_lens.gd` holds the numbers and `view/tilt_shift_effect.gd`
draws them, a `CompositorEffect` after transparent geometry, through
`view/shaders/tilt_shift.glsl`:

1. the picture is halved (one linear read per half texel),
2. blurred across and then down at half size, each pixel by its weight
   times the widest blur, Gaussian taps read in pairs,
3. laid back over the full picture where the weight is above 0, mixed in
   under 2 pixels of blur and replacing it above.

A pixel's weight is the larger of the band's (0 inside the band, rising
smoothly to 1 one falloff past its edge) and a share of the depth's (0
inside the sharp depth range, rising to 1 half its near edge nearer or one
and a half times its far edge farther), times the strength. The band and
the depth range are framed every frame round each dog, each human from feet
to head, and every leash point, padded: the band is at least 30% of the
screen and spans all of them, so none of them is ever blurred, whatever the
camera does (the sim's positions, up to a tick from the drawn ones: the
padding covers that). That is the audit the rules below ask for, as a test
(`tests/unit/test_tilt_shift.gd`). The strength is the setting's share
(subtle 0.5, full 1) times the pitch's: none at 20 degrees or lower, a third
at 40, all of it at 60.

The grade is the environment's adjustment, saturation +20% and contrast +8%
at full strength. The lens draws on Forward+ only (`look.md`, The lens on
Mobile).

## Rules

- Never blur gameplay. Anything the player must react to (a telegraph, a
  threat, a goal marker, the rope, the pair) is in focus or carries an
  in-focus marker. An audit checks this from fixed camera spots.
- The strength follows the camera's pitch: full at street-camera height,
  about a third at the follow camera, off in tight interiors.
- It is a setting (off, subtle, full), and it is full in a photo mode.
- Budget: at most 1.0 ms on the low-end target, the integrated GPU at
  1280 x 800 (DECISIONS.md 14). This said 1080p, written before that
  decision set the low end at 800p; at 1080p the lens takes 1.2 to 1.5 ms.
  At 800p it takes 0.5 to 0.8 ms on average, with a 95th percentile up to
  2.7 ms (`look.md`).

## Numbers to tune in play

Band height (start at 30% of the screen), maximum blur radius (start at 8 px
at 1080p), falloff curve, saturation boost, pitch-to-strength curve.

## How it can fail

- It hides things the player needs to see. The audit and the in-focus
  markers guard against this.
- It makes some players feel ill or tires their eyes, so the setting exists.
- A sharp thing's color bleeds a few pixels into the blur round it: its
  own pixels are never touched, but the blur beside it reads them. Against
  a far wall inside the band (depth alone, up to 3 px) the dog can look
  haloed.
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
