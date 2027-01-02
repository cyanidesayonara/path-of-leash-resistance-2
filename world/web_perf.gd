class_name WebPerf
extends RefCounted
## Browser and phone rendering profile (docs/specs/mobile-web.md): keeps
## WebGL2 and phone GPUs smooth without changing the sim or native desktop look.

const WEB_PIXELS := 1280.0 * 720.0
const PHONE_PIXELS := 960.0 * 540.0
const WEB_SCALE_MAX := 0.85
const PHONE_SCALE_MAX := 0.67
const SCALE_MIN := 0.5
const DESKTOP_SHELLS := 15
const WEB_SHELLS := 6
const PHONE_SHELLS := 5
const DESKTOP_CROWD_NEAR := 15.0
const WEB_CROWD_NEAR := 11.0
const PHONE_CROWD_NEAR := 8.0
const WEB_CROWD_MAX := 85.0
const PHONE_CROWD_MAX := 60.0
const WEB_PROP_RANGE_SCALE := 0.7
const PHONE_PROP_RANGE_SCALE := 0.55
const WEB_SHADOW_DIST := 85.0
const PHONE_SHADOW_DIST := 55.0

## Set by tests or --touch=1 to exercise the phone profile on desktop.
static var force_mobile := false
static var _web_checked := false
static var _web_value := false
static var _phone_checked := false
static var _phone_value := false


static func is_web() -> bool:
	if not _web_checked:
		_web_value = OS.has_feature("web")
		_web_checked = true
	return _web_value


static func is_phone() -> bool:
	if force_mobile:
		return true
	if not _phone_checked:
		_phone_value = (
			DisplayServer.is_touchscreen_available()
			or OS.has_feature("web_android")
			or OS.has_feature("web_ios")
			or OS.has_feature("mobile")
		)
		_phone_checked = true
	return _phone_value


## Target 3D render scale for a viewport of `screen` pixels, snapped to `scales`.
## Native desktop stays at 1.0; browsers and high-DPI phones cap 3D pixel count.
static func default_render_scale(
	screen: Vector2, on_web: bool, phone: bool, scales: Array[float]
) -> float:
	if not on_web and not phone:
		return 1.0
	var area := maxf(screen.x * screen.y, 1.0)
	var budget := PHONE_PIXELS if phone else WEB_PIXELS
	var cap := PHONE_SCALE_MAX if phone else WEB_SCALE_MAX
	var raw := clampf(sqrt(budget / area), SCALE_MIN, cap)
	var best := scales[-1]
	for s in scales:
		if absf(s - raw) < absf(best - raw):
			best = s
	return best


## Max fur shells grown by SkinMesh.fleece: fewer layers cut WebGL2 discard overdraw.
static func max_fur_shells(on_web: bool, phone: bool) -> int:
	if phone:
		return PHONE_SHELLS
	if on_web:
		return WEB_SHELLS
	return DESKTOP_SHELLS


## Distance (m) within which CrowdView draws full pedestrian meshes instead of coarse twins.
static func crowd_near_dist(on_web: bool, phone: bool) -> float:
	if phone:
		return PHONE_CROWD_NEAR
	if on_web:
		return WEB_CROWD_NEAR
	return DESKTOP_CROWD_NEAR


## Max distance (m) at which CrowdView draws pedestrians; 0 means unlimited (desktop).
static func crowd_max_dist(on_web: bool, phone: bool) -> float:
	if phone:
		return PHONE_CROWD_MAX
	if on_web:
		return WEB_CROWD_MAX
	return 0.0


## Multiplier for prop and facade detail visibility ranges on web/phone.
static func prop_range_scale(on_web: bool, phone: bool) -> float:
	if phone:
		return PHONE_PROP_RANGE_SCALE
	if on_web:
		return WEB_PROP_RANGE_SCALE
	return 1.0


## Caps title-screen sim catch-up to one tick per frame on web/phone to stop stutter spirals.
static func title_sim_dt(delta: float, on_title: bool) -> float:
	if on_title and (is_web() or is_phone()):
		return minf(delta, SimClock.DT)
	return delta


## Tunes shadows, MSAA, and glow for browsers and phones. Native desktop is untouched.
static func tune_viewport(
	viewport: Viewport, sun: DirectionalLight3D, env: Environment, on_web: bool, phone: bool
) -> void:
	if not on_web and not phone:
		return
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = PHONE_SHADOW_DIST if phone else WEB_SHADOW_DIST
		sun.directional_shadow_blend_splits = false
	if env != null:
		env.glow_enabled = false
	if viewport != null:
		viewport.msaa_3d = Viewport.MSAA_DISABLED if phone else Viewport.MSAA_2X
