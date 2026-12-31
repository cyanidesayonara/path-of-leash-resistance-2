# Spec: 2.5D Dollhouse Cross-Section Stages

Status: draft 1, 2026-12-30.

## Why

Path of Leash Resistance 2 already runs a full 3D deterministic simulation
(`SimWorld`, `RopeSim`, `Collide`, `SolidGrid`). A 2.5D dollhouse cross-section
stage needs **zero second physics engine**: by slicing a Barcelona building open
along its south face, fixing the camera to a telephoto side-on view, and fixing
three small vertical assumptions in the existing sim, every leash wrap, tug,
whirl, fling, loose prop and co-op crossing works vertically across stacked
storeys.

## Engine additions (all backward-compatible)

1. **Multi-story pole clearance (`RopeNear`, `RopeSim`, `RopeObstacles`):**
   - `RopeNear.pole_bottom` stores `obs.bottom[o] - RopeSim.CLEARANCE`.
   - `RopeSim._push_points` skips pole push when `y <= pole_bottom[k]`.
   - `RopeObstacles.push_pole_segments` and `_outside_pole` skip segments whose
     height at the pole lies at or below `pole_bottom[k]`.
   - `RopeSim._near_line` ignores poles whose `bottom` sits above `high`.
   - Result: poles placed on upper `deck: true` balconies can be wrapped and
     whirled on their own floor without snagging leashes walking underneath.

2. **Sloped awnings and drop edges (`Solid`, `Layout`, `Collide`, `SolidGrid`, `GroundMesh`):**
   - `Solid` adds `slope_axis` (`0` flat, `1` local X, `2` local Z), `slope_at0`,
     `slope_at1`, `slide_boost` (m/s), and `drop_ok` (bool).
   - `Layout._surface` parses:
     - `"grade": {"axis": "x"|"z", "at0": float, "at1": float, "slide_boost": float}`
     - `"drop": true`
     - `"deck": true` on `"stairs"` surfaces (so stacked switchback stairs let
       bodies and leashes pass underneath cleanly).
   - `Layout.camera_spec` parses view-only `manifest.camera` (never read by
     `SimWorld` or `state_hash`).
   - `Collide.floor_y` and `Collide.floor_near` interpolate sloped surfaces with
     `Solid.top_at(lx, lz)` when `slope_axis != 0`.
   - `Collide.slide_near(grid, p)` returns the downhill velocity vector
     (`slide_boost` m/s along local downhill axis) when standing on a sloped
     surface with `slide_boost > 0`, and `Vector3.ZERO` elsewhere (O(1) early
     exit via `SolidGrid.has_slopes` on flat layouts).
   - `GroundMesh._sloped` skews mesh vertices along `top_at` so sloped awnings
     render tilted to match the sim surface.

3. **Controlled drop gravity and awning slide (`DogSim`, `HumanSim`, `SimWorld`, `HumanAutopilot`):**
   - `DogSim` and `HumanSim` gain `fall_vel := 0.0` (only written to
     `write_state` when `fall_vel != 0.0`, keeping all existing golden replay
     hashes bit-identical).
   - When `floor_h < position.y - Collide.STEP_UP`, `collide(grid, dt)`
     accelerates `fall_vel += RopeSim.GRAVITY * dt` (9.81 m/s^2) and descends
     `position.y = maxf(floor_h, position.y - fall_vel * dt)` over multiple
     ticks instead of snapping down in one tick, resetting `fall_vel = 0.0` on
     landing.
   - `collide(grid, dt)` applies `Collide.slide_near(grid, position) * dt` so
     dogs and humans zip smoothly down tilted shop awnings.
   - `HumanAutopilot` clamps `TURN`, `DASH`, `SELFIE`, and `SIGNAL` moves via
     `_safe_step` whenever the next step drops more than `Collide.STEP_UP`,
     preventing accidental off-edge wander while still allowing intentional
     dog pulls and awning slides.

4. **Ledge audit (`LedgeAudit`):**
   - Skips the fall-off check on edges of `drop_ok` surfaces.
   - Allows poles standing on `deck: true` surfaces now that `pole_bottom`
     isolates lower floors from upper-deck poles.

5. **2.5D side-lock camera (`SideLock`, `CameraRig`, `FollowCamera`, `Session`, `SessionUi`):**
   - Activated automatically when `layout.camera_spec.get("mode", "") == "side_lock"`.
   - Locks yaw to `yaw_deg` (default `0.0`, looking north `-z`).
   - Caps pitch at `pitch_deg` (default `7.0` deg); during pole wrapping or
     whirling, adds `whirl_zoom` (`+2.0 m`) to camera distance instead of
     pitching up to 62 deg through upper floors.
   - Uses telephoto `fov_deg` (default `42.0` deg) to minimize perspective
     distortion between storeys.
   - Soft-locks `pivot.z` toward `z_center` and clamps `pivot.x/y` to
     `bounds_x` / `bounds_y`.
   - `CameraRig._group_radius` includes `absf(p.y - center.y)` so a vertically
     separated dog and human stay framed together.

6. **Vertical soft-lock recovery:**
   - Storey height is 3.2 m vs. standard leash `RopeSim.REST` = 5.0 m, so a
     one-storey drop stays within slack reach and the dog can pull the human to
     the awning lip or climb back via either parallel staircase.
   - If stretched beyond `STRETCH_CAP` across multiple storeys, `SimWorld._hold_cap`
     releases pole friction via `rope.let_go` so the leash never jams permanently.
   - Every vertical drop route has a parallel switchback stair return route on
     both ends of the facade, and `R` resets the mission cleanly if desired.

## First prototype: "Escala i Tendals" (Gràcia Apartment Block)

- Generator: `tools/gen_dollhouse_gracia.py`
- Layout: `data/layouts/dollhouse_gracia.json` (`style: "gracia"`)
- Mission: `data/missions/dollhouse_gracia.json` (title `"Stairs and Awnings"`,
  playable with `--mission=dollhouse_gracia` or
  `--mission=res://data/missions/dollhouse_gracia.json`)
- Layout summary:
  - 5-storey Gràcia apartment backdrop (`z: [0, 8]`), open south cut-away.
  - 4 tiers at `y = 0.15, 3.35, 6.55, 9.75` (`3.2 m` per storey), `4.2 m`
    playable Z depth (`z: [8.0, 12.2]`) on every deck for full whirls.
  - East (`x: [46, 54]`) and West (`x: [2, 10]`) switchback scaffolding
    staircases (`rise = 0.16 m`, `deck = true`) connecting all 4 tiers.
  - Wrappable poles on Tiers 1, 2, and 3 (`z = 9.8`), loose flower pots and
    cardboard boxes along front ledges (`z = 11.9`), overhead laundry `garland`
    across Tier 2, and rooftop pigeons and flower bed on Tier 3.
  - East Tier 1 -> Street express awning (`axis: "z"`, `slide_boost: 1.5`,
    `drop: true`) and West Grand Awning Cascade (Tier 3 -> Tier 2 -> Tier 1 ->
    Street, `axis: "x"`, `slide_boost: 1.5`, `drop: true`).

## Future 2.5D stage outlines

### Sagrada Família Scaffolding (vertical climb)
- Open stone facade backdrop (`z: [0, 8]`) rising 6–8 tiers (`y = 0.15` to
  `~22.55 m`) with steel scaffolding decks (`deck: true`), narrow crane-hoist
  poles (`z = 9.8`), wind gusts (`WindSim`), and canvas dust-chute slides
  (`grade`, `drop: true`, `slide_boost: 2.0`) returning to lower landings.
- Camera: `side_lock` with `bounds_y` spanning the full tower height and
  telephoto `fov_deg: 40`.

### Metro Escalator Shaft (diagonal descent)
- Cut-away underground L3 station shaft (Fontana / Diagonal): street entrance
  deck -> ticket mezzanine -> twin opposing sloped escalator decks (`grade`
  along X with opposing `slide_boost` vectors: up-escalator and down-escalator)
  -> platform deck with commuter crowd (`CrowdSim`) and wrappable stanchions.
- Camera: `side_lock` with `pitch_deg: 5`, framing the diagonal shaft descent
  from street daylight down to the tiled platform.
