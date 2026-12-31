class_name PestView
extends Node3D
## Procedural 3D visuals for street pests (PestSim, docs/specs/street-pests.md):
## Pickpockets in a dark hoodie and beanie with a crouching stalk and bright `!`
## warning marker, and Unfriendly Dogs in a spiky collar with a crouching growl,
## red lunge-line ground decal, rope tie coil, and dizzy stars when downed.
## Reads SimWorld, never writes it.

const HOODIE := Color("#232732")
const TROUSERS := Color("#191c24")
const BEANIE := Color("#151922")
const SKIN := Color("#d8b090")
const SNEAKER := Color("#3d4452")
const DOG_COAT := Color("#36302b")
const DOG_MUZZLE := Color("#24201d")
const COLLAR_RED := Color("#c9303e")
const SPIKE_METAL := Color("#d6dde5")
const ALERT_COL := Color("#ff4757")
const ALERT_WARN := Color("#ffb020")
const LUNGE_WARN := Color("#ff4d4d")
const LUNGE_LOCK := Color("#ff1e38")
const STAR_COL := Color("#ffe066")
const ROPE_COL := Color("#e09f3e")
const STARS := 3
const LUNGE_WIDTH := 0.56  # m

var _world: SimWorld
var _prev: Array[Vector3] = []
var _roots: Array[Node3D] = []
var _bodies: Array[Node3D] = []
var _alerts: Array[Node3D] = []
var _lanes: Array[MeshInstance3D] = []
var _lane_mats: Array[StandardMaterial3D] = []
var _coils: Array[MeshInstance3D] = []
var _stars: Array[Array] = []
var _cache: Dictionary[String, Material] = {}
var _time := 0.0


## Opens PestView under `parent` when `world.pests` exists; returns null else.
static func open(parent: Node, world: SimWorld) -> PestView:
	if world.pests == null:
		return null
	var v := PestView.new()
	parent.add_child(v)
	v.bind(world)
	return v


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_prev.clear()
	_roots.clear()
	_bodies.clear()
	_alerts.clear()
	_lanes.clear()
	_lane_mats.clear()
	_coils.clear()
	_stars.clear()
	if world.pests == null:
		return
	var p := world.pests
	for i in p.size():
		_prev.append(p.pos[i])
		var root := Node3D.new()
		root.position = p.pos[i]
		add_child(root)
		_roots.append(root)
		var is_pick := p.kinds[i] == PestSim.Kind.PICKPOCKET
		var body := _build_pickpocket() if is_pick else _build_dog()
		root.add_child(body)
		_bodies.append(body)
		var alert := _build_alert()
		alert.position = Vector3(0.0, 2.05 if is_pick else 1.15, 0.0)
		alert.visible = false
		root.add_child(alert)
		_alerts.append(alert)
		var lane_mat := _unshaded_alpha(LUNGE_WARN, 0.45)
		var lane := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		lane.mesh = plane
		lane.material_override = lane_mat
		lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lane.visible = false
		add_child(lane)
		_lanes.append(lane)
		_lane_mats.append(lane_mat)
		var coil := _build_coil()
		coil.position = Vector3(0.0, 0.32, 0.0)
		coil.visible = false
		root.add_child(coil)
		_coils.append(coil)
		var group: Array[MeshInstance3D] = []
		for _s in STARS:
			var star := _build_star()
			star.visible = false
			root.add_child(star)
			group.append(star)
		_stars.append(group)
	draw(1.0, 0.0)


func before_step() -> void:
	if _world == null or _world.pests == null:
		return
	var p := _world.pests
	_prev.resize(p.size())
	for i in p.size():
		_prev[i] = p.pos[i]


func draw(alpha: float, dt := SimClock.DT) -> void:
	if _world == null or _world.pests == null:
		return
	_time += dt
	var p := _world.pests
	for i in mini(p.size(), _roots.size()):
		var at := _prev[i].lerp(p.pos[i], alpha)
		var root := _roots[i]
		root.position = at
		var fwd := Vector3(p.facing[i].x, 0.0, p.facing[i].z)
		if fwd.length_squared() > 1e-6:
			root.basis = Basis.looking_at(fwd.normalized(), Vector3.UP)
		var st := p.state[i]
		var is_pick := p.kinds[i] == PestSim.Kind.PICKPOCKET
		var downed := (
			st == PestSim.State.TRIPPED or st == PestSim.State.TIED or st == PestSim.State.KO
		)
		_pose_body(_bodies[i], is_pick, st, i)
		_draw_alert(_alerts[i], is_pick, st)
		_draw_lane(i, p, at)
		_coils[i].visible = st == PestSim.State.TIED
		_draw_stars(_stars[i], downed, is_pick, i)


func _pose_body(body: Node3D, is_pick: bool, st: int, idx: int) -> void:
	var sway := sin(_time * 10.0 + float(idx) * 1.7)
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	body.scale = Vector3.ONE
	if st == PestSim.State.TRIPPED or st == PestSim.State.KO:
		body.position.y = 0.22 if is_pick else 0.14
		body.rotation.x = -1.35 if is_pick else 0.55
		body.rotation.z = 0.35 if st == PestSim.State.KO else 0.18
		return
	if st == PestSim.State.TIED:
		body.position.y = 0.04 * absf(sin(_time * 7.0 + idx))
		body.rotation.z = 0.14 * sin(_time * 9.0 + idx)
		return
	if is_pick:
		if st == PestSim.State.STALK:
			body.position.y = -0.14 + 0.04 * absf(sway)
			body.rotation.x = -0.34
		elif st == PestSim.State.WARN:
			body.position.y = -0.18
			body.rotation.x = -0.45
			body.rotation.z = 0.06 * sin(_time * 24.0)
		elif st == PestSim.State.ACT:
			body.position.y = -0.10
			body.rotation.x = -0.58
		elif st == PestSim.State.FLEE:
			body.position.y = 0.07 * absf(sway)
			body.rotation.x = -0.22
	else:
		if st == PestSim.State.WARN:
			body.position.y = -0.08
			body.scale = Vector3(1.06, 0.84, 1.08)
			body.rotation.z = 0.07 * sin(_time * 28.0)
		elif st == PestSim.State.ACT:
			body.position.y = 0.09 * absf(sin(_time * 18.0))
			body.rotation.x = 0.14
		elif st == PestSim.State.FLEE:
			body.position.y = 0.06 * absf(sway)


func _draw_alert(alert: Node3D, _is_pick: bool, st: int) -> void:
	var shown := st == PestSim.State.WARN
	alert.visible = shown
	if not shown:
		return
	var pulse := 1.0 + 0.22 * sin(_time * 16.0)
	alert.scale = Vector3.ONE * pulse
	alert.rotation.y = _time * 3.0


func _draw_lane(i: int, p: PestSim, at: Vector3) -> void:
	var lane := _lanes[i]
	var line := p.lunge_line(i)
	if line.length_squared() < 0.04:
		lane.visible = false
		return
	lane.visible = true
	var span := line.length()
	var dir := line / span
	var mid := at + dir * (span * 0.5 + 0.25) + Vector3.UP * 0.06
	var on := Basis.looking_at(dir, Vector3.UP)
	lane.transform = Transform3D(on.scaled_local(Vector3(LUNGE_WIDTH, 1.0, span)), mid)
	var locked := p.is_lunge_locked(i) or p.state[i] == PestSim.State.ACT
	var col := LUNGE_LOCK if locked else LUNGE_WARN
	var alpha := 0.58 + 0.22 * sin(_time * (26.0 if locked else 12.0))
	_lane_mats[i].albedo_color = Color(col, alpha)


func _draw_stars(group: Array, active: bool, is_pick: bool, idx: int) -> void:
	var h := 1.25 if is_pick else 0.85
	for k in group.size():
		var star: MeshInstance3D = group[k]
		star.visible = active
		if not active:
			continue
		var a := _time * 4.5 + TAU * float(k) / float(STARS) + float(idx)
		star.position = Vector3(cos(a) * 0.34, h + 0.06 * sin(a * 2.0), sin(a) * 0.34)
		star.rotation = Vector3(0.0, a * 2.0, 0.0)


func _build_pickpocket() -> Node3D:
	var t := ToyMesh.new()
	var hoodie := _paint(HOODIE, 0.85)
	var pants := _paint(TROUSERS, 0.9)
	var beanie := _paint(BEANIE, 0.92)
	var skin := _paint(SKIN, 0.65)
	var shoe := _paint(SNEAKER, 0.6)
	# Legs and sneakers
	for side: float in [-0.1, 0.1]:
		t.cylinder(pants, 0.075, 0.085, 0.68, Vector3(side, 0.38, 0.0), 8)
		t.box(shoe, Vector3(0.11, 0.09, 0.22), Vector3(side, 0.05, -0.04))
	# Dark hoodie torso and hunched shoulders
	t.cylinder(hoodie, 0.17, 0.21, 0.62, Vector3(0.0, 1.0, 0.0), 10)
	t.ball(hoodie, 0.20, Vector3(0.0, 1.26, 0.0), Vector3(1.1, 0.6, 0.85), 8)
	# Reaching arms
	var reach := Basis(Vector3.RIGHT, 0.55)
	for side: float in [-0.22, 0.22]:
		t.cylinder(hoodie, 0.06, 0.055, 0.48, Vector3(side, 1.02, -0.14), 8, reach)
		t.ball(skin, 0.052, Vector3(side, 0.84, -0.30), Vector3.ONE, 6)
	# Head + pulled-low dark beanie/cap with front brim
	t.ball(skin, 0.145, Vector3(0.0, 1.48, -0.02), Vector3(0.95, 1.05, 0.95), 9)
	t.ball(beanie, 0.158, Vector3(0.0, 1.56, 0.01), Vector3(1.02, 0.78, 1.05), 9)
	t.box(beanie, Vector3(0.20, 0.035, 0.14), Vector3(0.0, 1.51, -0.14))
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	return mi


func _build_dog() -> Node3D:
	var t := ToyMesh.new()
	var coat := _paint(DOG_COAT, 0.88)
	var muzzle := _paint(DOG_MUZZLE, 0.8)
	var collar := _paint(COLLAR_RED, 0.5)
	var spike := _paint(SPIKE_METAL, 0.25)
	# Stocky body
	t.ball(coat, 0.22, Vector3(0.0, 0.34, 0.02), Vector3(0.88, 0.82, 1.55), 9)
	# Four muscular legs
	for lx: float in [-0.13, 0.13]:
		for lz: float in [-0.19, 0.20]:
			t.cylinder(coat, 0.052, 0.044, 0.28, Vector3(lx, 0.14, lz), 7)
	# Head, boxy snout, pinned ears, stubby tail
	t.ball(coat, 0.14, Vector3(0.0, 0.45, -0.32), Vector3(0.95, 0.92, 1.05), 8)
	t.box(muzzle, Vector3(0.14, 0.10, 0.16), Vector3(0.0, 0.41, -0.45))
	for side: float in [-0.11, 0.11]:
		t.cylinder(coat, 0.04, 0.01, 0.11, Vector3(side, 0.58, -0.29), 5)
	t.cylinder(coat, 0.038, 0.022, 0.18, Vector3(0.0, 0.43, 0.34), 6, Basis(Vector3.RIGHT, -0.8))
	# Spiky red collar around neck
	var neck := Vector3(0.0, 0.41, -0.20)
	t.cylinder(collar, 0.135, 0.135, 0.08, neck, 10, Basis(Vector3.RIGHT, 1.15))
	for k in 6:
		var a := TAU * float(k) / 6.0
		var dir := Vector3(cos(a), sin(a) * 0.85, 0.0)
		var base := neck + dir * 0.13
		t.ball(spike, 0.028, base + dir * 0.03, Vector3(1.2, 1.2, 1.2), 5)
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	return mi


func _build_alert() -> Node3D:
	var t := ToyMesh.new()
	var mat := _unshaded_alpha(ALERT_COL, 0.95)
	var rim := _unshaded_alpha(ALERT_WARN, 0.95)
	t.box(mat, Vector3(0.12, 0.42, 0.12), Vector3(0.0, 0.34, 0.0))
	t.ball(rim, 0.075, Vector3(0.0, 0.04, 0.0), Vector3.ONE, 6)
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_coil() -> MeshInstance3D:
	var t := ToyMesh.new()
	var rope := _paint(ROPE_COL, 0.7)
	for ring in 2:
		var y := float(ring) * 0.12
		for k in 12:
			var a := TAU * float(k) / 12.0
			t.ball(rope, 0.042, Vector3(cos(a) * 0.32, y, sin(a) * 0.32), Vector3.ONE, 5)
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	return mi


func _build_star() -> MeshInstance3D:
	var star := MeshInstance3D.new()
	var gem := PrismMesh.new()
	gem.size = Vector3(0.15, 0.15, 0.05)
	star.mesh = gem
	star.material_override = _unshaded_alpha(STAR_COL, 0.95)
	star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return star


func _paint(col: Color, rough: float) -> Material:
	return ToyMesh.paint(_cache, "%s_%.2f" % [col.to_html(), rough], col, rough)


static func _unshaded_alpha(col: Color, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(col, alpha)
	return m
