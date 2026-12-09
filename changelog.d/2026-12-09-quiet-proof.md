## 2026-12-09 - Proof shots that only change when the game does

- Fixed: CI's proof comment listed `camera_modes` and `test_street` shots
  as changed on every pull request, even with the game bit-identical. Two
  causes, both the wall clock leaking into a drive's picture: the follow
  camera and occlusion fades eased by the real frame time after a shot
  snapped them, and the engine's physics interpolation drew the camera and
  bodies up to a physics tick behind where the view put them, so a shot
  taken on fast frames could show the camera's previous spot.
- Changed: under a drive the camera and fades step by `Drive.FRAME_DT`
  (1/60 s) instead of the frame's real time.
- Changed: physics interpolation is off. Nothing uses engine physics; the
  sim runs on its own clock and the view interpolates between ticks itself.
- Added: each shot in a drive's report.json records the camera pose it was
  drawn from, and `tests/tools/test_drive_repeat.py` plays a drive at 60 and
  1000 frames a second and requires the same pose for every shot.
