## 2026-12-11 - Zoomed out, the keys steer by the picture

- Fixed: in the overview (V), up on the keys followed play's camera, which
  keeps turning out of sight under the still model, so the dog drifted off
  the direction pressed. The keys and stick now turn by the camera as
  drawn (`FollowCamera.control_yaw`, through `FollowCamera.steer`), zoomed
  out, on the zoom either way and in play. A direction held through a zoom
  keeps its heading until let go. Found in Santtu's playtest of PR 29.
- Added: `tests/unit/test_overview.gd` presses up afresh every half second
  while the dog runs a curve through a zoom out and back, from every
  camera, and checks she heads straight up the picture; `check.py
  control-yaw` fails `app/` or `ui/` code that reads the rig's or the
  overview's yaw or turns input itself.
