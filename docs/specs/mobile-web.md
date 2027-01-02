# Spec: browser and phone performance, menu scaling, and touch controls

Status: draft 1, 2027-01-02. Keeps the web build smooth in browsers and on phones,
makes full-screen menus readable and tappable on phones, and adds multi-touch
controls without touching `sim/` determinism or native desktop quality.

## Browser and phone performance (`world/web_perf.gd`)

- **3D render scale (`WebPerf.default_render_scale`)**: native desktop stays at
  `1.0`. On web desktop, caps effective 3D pixels near `1280 x 720` (max `0.85`).
  On phones, caps effective 3D pixels near `960 x 540` (max `0.67`, floor `0.5`).
  Applied only when the player has not saved a custom `render_scale` in Settings.
- **Fur shell cap (`WebPerf.max_fur_shells`)**: `SkinMesh.fleece` caps fur shells
  at `6` on web desktop and `5` on phones (down from `15` on native desktop),
  cutting alpha-discard fragment overdraw and dog triangles by over 60% in WebGL2.
- **Crowd near-detail and max distance (`WebPerf.crowd_near_dist`, `WebPerf.crowd_max_dist`)**:
  switches distant pedestrians to their coarse MultiMesh twin at `11 m` on web
  desktop and `8 m` on phones (vs `15 m` on native desktop), culls distant
  pedestrians beyond `85 m` on web and `60 m` on phones, and skips rebuilding
  off-screen NPC leash meshes.
- **Shadows, MSAA, glow, and prop culling (`WebPerf.tune_viewport`, `WebPerf.prop_range_scale`)**:
  on web/phone uses 2 directional shadow splits (`SHADOW_PARALLEL_2_SPLITS`),
  tighter shadow reach (`85 m` web, `55 m` phone), no split blending, disables
  post-process glow, caps MSAA at `2x` on web desktop and `0x` on phones, scales
  prop/facade/ground-bit visibility ranges (`0.7x` web, `0.55x` phone), disables
  loose-prop shadows, and caps `StreetLife` mesh variants to `2`.
- **Startup & menu smoothness**: `HouseMesh` and `ToyMesh` emit directly into
  packed arrays without `SurfaceTool` indexing, `SoundSynth` caches all
  synthesized WAV streams statically, `BarriAudio` creates the tension music
  layer lazily on first excitement, `DebugOverlay` builds lazily on toggle, and
  the title screen caps sim catch-up to one tick per frame on web/phone.

## Phone menu scaling (`ui/ui_fit.gd`)

- Desktop keeps `DESIGN = 1600 x 900` capped at scale `1.0`.
- Phones (`UiFit.is_phone()`) fit against `PHONE_DESIGN = 1120 x 680` and allow
  scaling up to `2.4x` on high-DPI screens, so menus are large and tappable in
  both landscape and portrait without clipping.

## Touch controls (`ui/touch_controls.gd`)

- Shown automatically on touchscreens, on `--touch=1`, or on the first real
  `InputEventScreenTouch` in live play; hidden when a physical key is pressed
  (unless `--touch=1`) or while any menu, overlay, title, or results card is up.
- **Left half**: floating virtual thumbstick (deadzone `0.14`; dragging past
  `0.88` also sprints).
- **Right side**: multi-touch circular buttons for `Plant`, `Run` (Sprint),
  `Sniff`, `Mark`, and `Dig`, plus a top-right `||` Pause button.
- Feeds `InputSetup.read_devices` for player 1, so camera-relative steering and
  replays work identically to keyboard and gamepad.

## Tests

- `tests/unit/test_mobile_web.gd`: verifies render scale budgets, fur shell caps,
  crowd detail distances, viewport tuning, phone menu scale factors, and multi-touch
  stick/button/pause handling.
