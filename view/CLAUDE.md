# view/: drawing the sim

Reads `SimWorld` and draws it: bodies, the camera, overlays, effects.

- Never writes to the sim. Interpolate between the last two ticks
  (`SimClock.alpha()`) for smooth motion at any frame rate.
- Read `docs/ART_DIRECTION.md` before anything a player sees, and
  `docs/specs/camera.md` before touching the camera. `FollowCamera` and
  `OcclusionFader` are placeholders until M2's camera.
- Prove a visual change with a contact sheet (`bash tools/capture.sh`) and
  look at it before saying it works. Check `budget.md` on both GPUs for
  anything that adds draw calls or post-processing.
