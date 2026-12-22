class_name GullView
extends Node3D
## La Gavina in grey box (docs/specs/bosses.md): a gull taller than your
## human, her shadow, and what she is about to do drawn on the sand. Reads
## GullSim, never writes it.

const WHITE := Color("#f4f3ee")
const MANTLE := Color("#9aa7b4")
const TIPS := Color("#2a2d33")
const BEAK := Color("#f2b233")
const SPOT := Color("#d5402b")
const LEG := Color("#e8a598")
const RING := Color(0.96, 0.32, 0.22, 0.3)
const FILL := Color(0.96, 0.32, 0.22, 0.6)
const SHADE := Color(0.05, 0.07, 0.12, 0.38)
const FOLLOW := 24.0  # 1/s, how closely the body keeps to the sim
const JUMP := 4.0  # m, farther than this is not a flight
const OFF_SAND := 0.03  # m
const SPAN := 2.1  # m, each wing
const LEG_Y := 0.95
## Rings [z, y, half width, half height], her front at -z, her feet at 0.
const BODY: Array[Vector4] = [
	Vector4(-0.5, 1.72, 0.05, 0.05),
	Vector4(-0.47, 1.7, 0.2, 0.22),
	Vector4(-0.25, 1.42, 0.36, 0.36),
	Vector4(0.1, 1.24, 0.42, 0.38),
	Vector4(0.5, 1.2, 0.33, 0.27),
	Vector4(0.9, 1.24, 0.17, 0.11),
	Vector4(1.25, 1.27, 0.16, 0.035),
	Vector4(1.27, 1.27, 0.02, 0.02),
]
const HEAD: Array[Vector4] = [
	Vector4(-0.86, 2.0, 0.04, 0.04),
	Vector4(-0.82, 2.02, 0.14, 0.13),
	Vector4(-0.64, 2.06, 0.22, 0.22),
	Vector4(-0.44, 2.0, 0.21, 0.22),
	Vector4(-0.3, 1.84, 0.2, 0.2),
	Vector4(-0.22, 1.6, 0.05, 0.05),
]
const BILL: Array[Vector4] = [
	Vector4(-1.34, 1.9, 0.01, 0.01),
	Vector4(-1.32, 1.93, 0.035, 0.05),
	Vector4(-1.22, 1.99, 0.05, 0.08),
	Vector4(-0.8, 2.01, 0.075, 0.085),
	Vector4(-0.78, 2.01, 0.02, 0.02),
]
## A wing along z from the shoulder: [out, y, half chord, half thickness].
const WING: Array[Vector4] = [
	Vector4(0.0, 0.0, 0.3, 0.07),
	Vector4(0.5, 0.05, 0.36, 0.05),
	Vector4(1.1, 0.08, 0.3, 0.035),
	Vector4(1.7, 0.03, 0.18, 0.02),
	Vector4(2.1, -0.04, 0.03, 0.01),
]

var _world: SimWorld
var _body: Node3D
var _wings: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _ring: MeshInstance3D
var _fill: MeshInstance3D
var _wind: MeshInstance3D
var _shade: MeshInstance3D
var _time := 0.0
var _yaw := 0.0
var _open := 1.0


func bind(world: SimWorld) -> void:
	_world = world
	if world.gull == null:
		return
	_body = Node3D.new()
	add_child(_body)
	_build()
	_ring = _disc(GullSim.RING, RING)
	_fill = _disc(GullSim.RING, FILL)
	_shade = _disc(0.9, SHADE)
	_wind = _wedge()
	_body.position = world.gull.pos


func _process(delta: float) -> void:
	if _world == null or _world.gull == null:
		return
	var g := _world.gull
	_time += delta
	var k := 1.0 - exp(-FOLLOW * delta)
	if _body.position.distance_to(g.pos) > JUMP:
		_body.position = g.pos
	_body.position = _body.position.lerp(g.pos, k)
	_yaw = lerp_angle(_yaw, atan2(-g.facing.x, -g.facing.z), k * 0.5)
	_pose(g, delta)
	_ground(g)


func _pose(g: GullSim, delta: float) -> void:
	var beat := g.state == GullSim.State.BEAT
	var lift := g.state == GullSim.State.LIFT
	var down := g.state == GullSim.State.DOWN
	var flying := _body.position.y > g.ring.y + 0.6 or lift
	var stands := g.state in [GullSim.State.SPENT, GullSim.State.SETTLED, GullSim.State.WINDED]
	var open := 1.0 if flying or beat or down or g.state == GullSim.State.WARN else 0.0
	_open = move_toward(_open, open, delta * 4.0)
	var rate := 17.0 if beat or lift else 6.5
	var flap := sin(_time * rate) * (0.75 if beat or lift else 0.4) * _open
	if g.state == GullSim.State.DIVE:
		flap = 0.9
	elif down:
		flap = -0.35 + sin(_time * 21.0) * 0.08
	for s in 2:
		var side := 1.0 if s == 1 else -1.0
		# out to the side when open, back along her flank when folded
		var back := lerpf(-0.12, 0.0, _open)
		_wings[s].rotation = Vector3(-flap, side * lerpf(0.1, PI * 0.5, _open), side * back)
		_wings[s].scale = Vector3(lerpf(0.55, 1.0, _open), 1.0, lerpf(0.55, 1.0, _open))
	# one leg up when she has had enough
	_legs[0].position.y = 0.3 if g.state == GullSim.State.SPENT else 0.0
	var tip := 0.0
	if down:
		tip = 0.55
	elif g.state == GullSim.State.DIVE:
		tip = -0.9
	elif stands and g.state != GullSim.State.SETTLED:
		tip = sin(_time * 5.0) * 0.05
	_body.rotation = Vector3(tip, _yaw, sin(_time * 2.3) * 0.04)


func _ground(g: GullSim) -> void:
	var on := Vector3(g.ring.x, g.ring.y + OFF_SAND, g.ring.z)
	var marks := g.state in [GullSim.State.MARK, GullSim.State.GRAB, GullSim.State.DIVE]
	_ring.visible = marks
	_fill.visible = marks
	_ring.position = on
	_fill.position = on + Vector3.UP * 0.01
	var full := 1.0 if g.state == GullSim.State.DIVE else maxf(g.warning(), 0.02)
	_fill.scale = Vector3(full, 1.0, full)
	_wind.visible = g.state == GullSim.State.WARN or g.state == GullSim.State.BEAT
	_wind.position = on
	var gust := 1.0 if g.state == GullSim.State.BEAT else maxf(g.warning(), 0.02)
	_wind.scale = Vector3(gust, 1.0, gust)
	_shade.position = Vector3(_body.position.x, on.y + 0.005, _body.position.z)
	_shade.visible = g.state != GullSim.State.SPENT and g.state != GullSim.State.SETTLED


func _build() -> void:
	var mat := SkinMesh.material(false)
	var back := func(p: Vector3, n: Vector3) -> Color:
		var c := WHITE.lerp(MANTLE, smoothstep(0.1, 0.45, n.y) * smoothstep(-0.35, -0.1, p.z))
		return c.lerp(TIPS, smoothstep(0.95, 1.02, p.z))
	SkinMesh.part(_body, SkinMesh.loft(BODY, back), mat)
	SkinMesh.part(_body, SkinMesh.loft(HEAD, _plain(WHITE)), mat)
	var bill := func(p: Vector3, _n: Vector3) -> Color:
		var spot := Vector2(p.z + 1.2, p.y - 1.93).length()
		return SPOT.lerp(BEAK, smoothstep(0.05, 0.075, spot))
	SkinMesh.part(_body, SkinMesh.loft(BILL, bill), mat)
	var wing := func(p: Vector3, n: Vector3) -> Color:
		var top := WHITE.lerp(MANTLE, smoothstep(-0.1, 0.2, n.y))
		return top.lerp(TIPS, smoothstep(1.35, 1.5, p.z))
	for side: float in [-1.0, 1.0]:
		_ball(0.045, Vector3(side * 0.185, 2.1, -0.68), BEAK)
		_ball(0.026, Vector3(side * 0.217, 2.105, -0.695), TIPS)
		# the brow that makes her look as she does
		var brow := _box(Vector3(0.05, 0.025, 0.17), Vector3(side * 0.2, 2.155, -0.68), MANTLE)
		brow.rotation = Vector3(-0.35, 0.0, side * -0.3)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.3, 1.45, -0.1)
		_body.add_child(arm)
		_wings.append(arm)
		SkinMesh.part(arm, SkinMesh.loft(WING, wing), mat)
		var leg := Node3D.new()
		leg.position.x = 0.0
		_body.add_child(leg)
		_legs.append(leg)
		var x := 0.0 if side > 0.0 else -0.24
		_box(Vector3(0.07, LEG_Y, 0.07), Vector3(x, LEG_Y * 0.5, 0.0), LEG, leg)
		_box(Vector3(0.28, 0.03, 0.34), Vector3(x, 0.02, -0.12), LEG, leg)


static func _plain(col: Color) -> Callable:
	return func(_p: Vector3, _n: Vector3) -> Color: return col


func _ball(r: float, at: Vector3, col: Color) -> void:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	SkinMesh.part(_body, m, SkinMesh.flat(col, 0.3)).position = at


func _box(size: Vector3, at: Vector3, col: Color, on: Node3D = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	var mi := SkinMesh.part(on if on != null else _body, m, SkinMesh.flat(col))
	mi.position = at
	return mi


func _disc(r: float, col: Color) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.004
	return _mark(m, col)


## The ground her wings blow over (GullSim._in_wind).
func _wedge() -> MeshInstance3D:
	var far := GullSim.BEAT_REACH
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array[Vector2] = [
		Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(far, far), Vector2(-far, far)
	]
	pts.append(Vector2(-1, 1))
	for i in range(1, pts.size() - 1):
		for p: Vector2 in [pts[0], pts[i], pts[i + 1]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	return _mark(st.commit(), RING)


func _mark(m: Mesh, col: Color) -> MeshInstance3D:
	var mat := SkinMesh.flat(col)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := SkinMesh.part(self, m, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	return mi
