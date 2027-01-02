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
const WEB_SHADOW_DIST := 85.0
const PHONE_SHADOW_DIST := 55.0

## Set by tests or --touch=1 to exercise the phone profile on desktop.
static var force_mobile := false


static func is_web() -> bool:
	return OS.has_feature("web")


static func is_phone() -> bool:
	return (
		force_mobile
		or DisplayServer.is_touchscreen_available()
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or OS.has_feature("mobile")
	)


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


## Tunes shadows, MSAA, and glow for browsers and phones. Native desktop is untouched.
static func tune_viewport(
	viewport: Viewport, sun: DirectionalLight3D, env: Environment, on_web: bool, phone: bool
) -> void:
	if not on_web and not phone:
		return
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = PHONE_SHADOW_DIST if phone else WEB_SHADOW_DIST
	if phone:
		if viewport != null:
			viewport.msaa_3d = Viewport.MSAA_DISABLED
		if env != null:
			env.glow_enabled = false
