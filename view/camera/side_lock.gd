class_name SideLock
extends RefCounted
## 2.5D dollhouse cross-section camera profile (docs/specs/dollhouse.md):
## activated when a layout's manifest.camera sets mode = "side_lock".
## Locks yaw, caps pitch during whirls (zooming out instead of pitching
## through upper floors), uses a telephoto FOV, soft-locks Z, and clamps
## pivot X/Y to the apartment facade.

const DEFAULT_PITCH_DEG := 7.0
const DEFAULT_FOV_DEG := 42.0
const DEFAULT_DIST_MIN := 13.0
const DEFAULT_DIST_MAX := 22.0
const DEFAULT_WHIRL_ZOOM := 2.0  # m extra distance on whirl
const DEFAULT_Z_FREEDOM := 0.2  # fraction of depth drift kept from z_center

var active := false
var yaw_rad := 0.0
var pitch_deg := DEFAULT_PITCH_DEG
var fov_deg := DEFAULT_FOV_DEG
var dist_min := DEFAULT_DIST_MIN
var dist_max := DEFAULT_DIST_MAX
var whirl_zoom := DEFAULT_WHIRL_ZOOM
var has_z_center := false
var z_center := 0.0
var z_freedom := DEFAULT_Z_FREEDOM
var has_bounds_x := false
var bounds_x := Vector2.ZERO
var has_bounds_y := false
var bounds_y := Vector2.ZERO


static func from_spec(spec: Dictionary) -> SideLock:
	var cfg := SideLock.new()
	if spec.is_empty():
		return cfg
	var mode_val: Variant = spec.get("mode", "")
	if typeof(mode_val) != TYPE_STRING:
		return cfg
	var mode_str: String = mode_val
	if mode_str != "side_lock":
		return cfg
	cfg.active = true
	cfg.yaw_rad = deg_to_rad(_num(spec, "yaw_deg", 0.0))
	cfg.pitch_deg = _num(spec, "pitch_deg", DEFAULT_PITCH_DEG)
	cfg.fov_deg = _num(spec, "fov_deg", DEFAULT_FOV_DEG)
	cfg.dist_min = _num(spec, "dist_min", DEFAULT_DIST_MIN)
	cfg.dist_max = _num(spec, "dist_max", DEFAULT_DIST_MAX)
	cfg.whirl_zoom = _num(spec, "whirl_zoom", DEFAULT_WHIRL_ZOOM)
	cfg.z_freedom = clampf(_num(spec, "z_freedom", DEFAULT_Z_FREEDOM), 0.0, 1.0)
	if spec.has("z_center"):
		cfg.has_z_center = true
		cfg.z_center = _num(spec, "z_center", 0.0)
	if spec.has("bounds_x"):
		var bx := _pair(spec, "bounds_x")
		if bx.y >= bx.x:
			cfg.has_bounds_x = true
			cfg.bounds_x = bx
	if spec.has("bounds_y"):
		var by := _pair(spec, "bounds_y")
		if by.y >= by.x:
			cfg.has_bounds_y = true
			cfg.bounds_y = by
	return cfg


func clamp_pivot(p: Vector3) -> Vector3:
	if not active:
		return p
	var out := p
	if has_z_center:
		out.z = lerpf(z_center, out.z, z_freedom)
	if has_bounds_x:
		out.x = clampf(out.x, bounds_x.x, bounds_x.y)
	if has_bounds_y:
		out.y = clampf(out.y, bounds_y.x, bounds_y.y)
	return out


func mode_dist(t: float) -> float:
	return lerpf(dist_min, dist_max, t)


func whirl_dist(base_dist: float, pole_blend: float) -> float:
	return base_dist + whirl_zoom * pole_blend


static func _num(d: Dictionary, key: String, fallback: float) -> float:
	if not d.has(key):
		return fallback
	var v: Variant = d[key]
	if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
		var f: float = v
		return f
	return fallback


static func _pair(d: Dictionary, key: String) -> Vector2:
	if not d.has(key):
		return Vector2.ZERO
	var v: Variant = d[key]
	if typeof(v) == TYPE_ARRAY:
		var arr: Array = v
		if arr.size() >= 2:
			var a: float = arr[0]
			var b: float = arr[1]
			return Vector2(a, b)
	return Vector2.ZERO
