class_name WhirlAimView
extends Node3D
## Ground aim arrow while WHIRLING (Hammer-Throw + Soft Magnetism) and
## Crash-style spinning tornado ring while a Super Whirl is in flight
## (docs/specs/whirl.md). Drawing only; reads SimWorld, never writes it.

const ARROW_COLOR := Color("#ffb020")  # saffron while charging
const SUPER_COLOR := Color("#e5487a")  # magenta when Super Whirl is charged
const LOCK_COLOR := Color("#1fc9b7")  # turquoise when magnetized onto a target
const ARROW_Y := 0.08  # m above the ground
const ARROW_LEN := 3.6  # m base arrow length
const SUPER_ARROW_LEN := 5.0  # m arrow length when Super Whirl is charged
const SHAFT_W := 0.22  # m
const HEAD_W := 0.58  # m
const HEAD_L := 0.72  # m
const RING_Y := 0.65  # m, waist height for the spinning tornado ring
const RING_R := 0.85  # m
const RING_BAND := 0.16  # m

var _world: SimWorld
var _arrows: Array[MeshInstance3D] = []
var _arrow_mats: Array[StandardMaterial3D] = []
var _rings: Array[MeshInstance3D] = []
var _ring_mats: Array[StandardMaterial3D] = []


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		c.queue_free()
	_arrows.clear()
	_arrow_mats.clear()
	_rings.clear()
	_ring_mats.clear()
	var arrow_mesh := _make_arrow_mesh()
	var ring_mesh := _make_ring_mesh()
	for _i in world.whirls.size():
		var am := _flat_mat(ARROW_COLOR, 0.78)
		var arrow := MeshInstance3D.new()
		arrow.mesh = arrow_mesh
		arrow.material_override = am
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		arrow.visible = false
		add_child(arrow)
		_arrows.append(arrow)
		_arrow_mats.append(am)
		var rm := _flat_mat(SUPER_COLOR, 0.55)
		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.visible = false
		add_child(ring)
		_rings.append(ring)
		_ring_mats.append(rm)


func draw(humans_at: PackedVector3Array) -> void:
	if _world == null:
		return
	var targets := WhirlSim.targets_of(_world.boss, _world.pests)
	for i in mini(_world.whirls.size(), _arrows.size()):
		var w := _world.whirls[i]
		var h_at := humans_at[i] if i < humans_at.size() else _world.humans[i].position
		var arrow := _arrows[i]
		var ring := _rings[i]
		if w.state == WhirlSim.State.WHIRLING:
			var raw := w.aim_heading()
			var snap := WhirlSim.aim_snap(raw, h_at, targets)
			var locked := snap != Vector2.ZERO
			var heading := snap if locked else raw
			var charge := w.super_charge()
			var span := lerpf(ARROW_LEN, SUPER_ARROW_LEN, charge)
			arrow.visible = true
			arrow.position = Vector3(h_at.x, h_at.y + ARROW_Y, h_at.z)
			arrow.rotation = Vector3(0.0, atan2(heading.x, heading.y), 0.0)
			arrow.scale = Vector3(1.0 + 0.25 * charge, 1.0, span / ARROW_LEN)
			var tint := (
				LOCK_COLOR if locked else (SUPER_COLOR if w.is_super_ready() else ARROW_COLOR)
			)
			_arrow_mats[i].albedo_color = Color(
				tint, 0.85 if w.is_super_ready() or locked else 0.72
			)
		else:
			arrow.visible = false
		if w.state == WhirlSim.State.FLUNG and w.super_spin:
			ring.visible = true
			ring.position = Vector3(h_at.x, h_at.y + RING_Y, h_at.z)
			ring.rotation = Vector3(0.0, w.spin_angle, 0.0)
			_ring_mats[i].albedo_color = Color(SUPER_COLOR, 0.55)
		else:
			ring.visible = false


static func _flat_mat(col: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.no_depth_test = false
	m.albedo_color = Color(col, alpha)
	return m


static func _make_arrow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := SHAFT_W * 0.5
	var shaft_end := ARROW_LEN - HEAD_L
	var p0 := Vector3(-hw, 0.0, 0.45)
	var p1 := Vector3(hw, 0.0, 0.45)
	var p2 := Vector3(hw, 0.0, shaft_end)
	var p3 := Vector3(-hw, 0.0, shaft_end)
	for v: Vector3 in [p0, p1, p2, p0, p2, p3]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	var h0 := Vector3(-HEAD_W * 0.5, 0.0, shaft_end)
	var h1 := Vector3(HEAD_W * 0.5, 0.0, shaft_end)
	var tip := Vector3(0.0, 0.0, ARROW_LEN)
	for v: Vector3 in [h0, h1, tip]:
		st.set_normal(Vector3.UP)
		st.add_vertex(v)
	return st.commit()


static func _make_ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 20
	var inner := RING_R - RING_BAND
	for k in segs:
		var a0 := TAU * float(k) / float(segs)
		var a1 := TAU * float(k + 1) / float(segs)
		var c0 := Vector3(cos(a0), 0.0, sin(a0))
		var c1 := Vector3(cos(a1), 0.0, sin(a1))
		var i0 := c0 * inner
		var o0 := c0 * RING_R
		var i1 := c1 * inner
		var o1 := c1 * RING_R
		for v: Vector3 in [i0, o0, o1, i0, o1, i1]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()
