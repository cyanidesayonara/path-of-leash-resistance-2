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
field, not as a miniature. So the lens belongs to the high, zoomed-out
views, and play stays sharp (DECISIONS.md 23).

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
(subtle 0.5, full 1) times the view's: none in play, all of it in the
overview, eased in and out with the zoom (`Overview.share`; DECISIONS.md
23). The setting defaults to full, so zooming out shows it.

The grade is the environment's adjustment, saturation +20% and contrast +8%
at full strength. The lens draws on Forward+ only (`look.md`, The lens on
Mobile).

Zoomed out, the barri's four corners and its name are sharp points too
(`SkylineLandmarks.in_focus`), so only what lies round it goes soft.

## Rules

- Never blur gameplay. Anything the player must react to (a telegraph, a
  threat, a goal marker, the rope, the pair) is in focus or carries an
  in-focus marker. An audit checks this from fixed camera spots.
- Only in cutscenes and zoomed-out views of the barri (DECISIONS.md 23):
  for now the overview (V). Every camera the dog is played from stays sharp.
  Play goes on under the overview, so before a threat or telegraph exists
  it pauses play there or keeps that sharp too (`camera.md`, Overview).
- It is a setting (off, subtle, full), and it is full in a photo mode.
- Budget: at most 1.0 ms on the low-end target, the integrated GPU at
  1280 x 800 (DECISIONS.md 14). This said 1080p, written before that
  decision set the low end at 800p; at 1080p the lens takes 1.0 to 1.35 ms.
  At 800p it takes 0.5 to 0.6 ms on average, with a 95th percentile of 0.5
  to 1.4 ms (2.7 ms in the first run; `look.md`).

## Numbers to tune in play

Band height (start at 30% of the screen), maximum blur radius (5 px at 1080p;
8 was "a little bit too blurry", Santtu, 2026-12-26), falloff curve, saturation boost, where the band sits in the
overview (round the pair, or the plaza's middle).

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

Rewritten for DECISIONS.md 23: the lens only zoomed out.

1. Zoom out (V), lens full (`--view=overview`): does the plaza read as a
   miniature model?
2. Zoom in and out while the dog runs: does the drop back to play feel
   good, and is play sharp at once?
3. Zoomed out, the lens off and back on (L): which do you prefer?
4. Play from every camera (C) for five minutes: is anything ever blurred?
