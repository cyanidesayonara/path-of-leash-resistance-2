class_name PinyaView
extends Node3D
## The colla under the cathedral drawn from PinyaSim (docs/specs/tarragona.md):
## castellers about in twos and threes, a chalk ring and a call before they run
## in, the pinya packed round the tower's foot, the tower going up and down,
## two musicians, and the spotted kerchief on a dog who was in it. Reads the
## sim, never writes it.

const SHIRT := Color("#2f8f86")  # nobody's real colors
const CHALK := Color("#e8862a")
const HOT := Color("#e5487a")
const INK := Color("#26282c")
const CREAM := Color("#f4ecd8")
const KERCHIEF := Color("#c8323a")
const WOOD := Color("#7a4a2c")
const CALL := "PINYA!"
const HEARD := 60.0  # m
const LINE := 0.3  # m, the chalk
const RINGS: Array[Vector2i] = [
	Vector2i(4, 42), Vector2i(8, 95), Vector2i(12, 160), Vector2i(12, 228)
]
const TRUNK := 4  # the first ring: they carry the tower
const TIERS: Array[int] = [4, 4, 2, 1]
const TIER_AT: Array[float] = [0.4, 0.38, 0.24, 0.0]  # m from the middle
const TIER_H := 1.24  # m, shoulder height
const CHILD := 0.72
const PUSH := 1.65  # rad, the pinya's arms: on the back before them
const HOLD := 2.5  # rad, the trunk's: up to whoever stands on them
const RESTS: Array[Vector2] = [
	Vector2(-5.2, 0.6),
	Vector2(-4.4, 3.4),
	Vector2(5.3, 0.7),
	Vector2(4.5, 3.5),
	Vector2(-1.7, 5.3),
	Vector2(1.7, 5.3)
]  # m from the middle: where they stand about, off the lane to the north
const BAND: Array[Vector2] = [Vector2(6.6, 4.6), Vector2(7.6, 3.9)]
const DOT := 0.011  # m

## Every body of the crowd, and the shadows they cast.
var bodies: Array[MultiMesh] = []
## Where each of them was last drawn, m from the middle.
var spots := PackedVector2Array()
var _world: SimWorld
var _mats: Array[ShaderMaterial] = []
var _rest: Array[Vector2] = []
var _face := PackedFloat32Array()  # rad, while they stand about
var _place: Array[Vector2] = []
var _tower: Node3D
var _tiers: Array[Node3D] = []
var _ring: MeshInstance3D
var _call: Label3D
var _scarves: Array[MeshInstance3D] = []
var _gralla: AudioStreamPlayer3D
var _rush: AudioStreamPlayer3D
var _cheer: AudioStreamPlayer3D
var _was := PinyaSim.Phase.REST


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	bodies.clear()
	_mats.clear()
	_rest.clear()
	_place.clear()
	_face.clear()
	_tiers.clear()
	_scarves.clear()
	visible = world.pinya != null
	if world.pinya == null:
		return
	position = world.pinya.middle
	_was = PinyaSim.Phase.REST
	_add_colla()
	_add_tower()
	_add_band()
	_ring = _still("Ring", _ring_mesh(), CHALK)
	_ring.position.y = 0.02
	_add_call()
	for i in world.dogs.size():
		var scarf := _still("Kerchief%d" % i, _kerchief_mesh(), Color.WHITE)
		scarf.material_override = null
		scarf.top_level = true
		_scarves.append(scarf)
	_gralla = _sound(PinyaSynth.call_in(PinyaSim.CALL_TIME), 0.0)
	_rush = _sound(PinyaSynth.climb(PinyaSim.CLOSE_TIME + PinyaSim.CLIMB_TIME), -3.0)
	_cheer = _sound(PinyaSynth.cheer(PinyaSim.CROWN_TIME + 0.8), 0.0)
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _world.pinya == null:
		return
	var sim := _world.pinya
	var phase := sim.phase()
	var share := sim.share()
	var t := sim.time() + alpha * SimClock.DT
	if phase != _was and is_inside_tree():
		match phase:
			PinyaSim.Phase.CALL:
				_gralla.play()
			PinyaSim.Phase.CLOSE:
				_rush.play()
			PinyaSim.Phase.CROWN:
				_cheer.play()
	_was = phase
	_draw_colla(phase, share, t)
	_draw_tower(sim, phase, t)
	_ring.visible = phase in [PinyaSim.Phase.CALL, PinyaSim.Phase.CLOSE]
	_call.visible = _ring.visible
	if _ring.visible:
		var f := share if phase == PinyaSim.Phase.CALL else 1.0
		var m: StandardMaterial3D = _ring.material_override
		m.albedo_color = Color(CHALK.lerp(HOT, f), 0.75 + 0.25 * sin(t * TAU * lerpf(1.5, 4.5, f)))
	for i in _scarves.size():
		var scarf := _scarves[i]
		scarf.visible = sim.kerchief[i] > 0.0
		if scarf.visible:
			var d := _world.dogs[i]
			var ahead := Vector3(d.facing.x, 0.0, d.facing.z)
			if ahead.length_squared() > 1e-6:
				var neck := _world.ropes[i].points[0]
				scarf.global_transform = Transform3D(Basis.looking_at(ahead.normalized()), neck)


## How packed the pinya is, 0 standing about to 1 closed.
static func packed(phase: PinyaSim.Phase, share: float) -> float:
	match phase:
		PinyaSim.Phase.CLOSE:
			return smoothstep(0.0, 1.0, share)
		PinyaSim.Phase.CLIMB, PinyaSim.Phase.CROWN, PinyaSim.Phase.DOWN:
			return 1.0
		PinyaSim.Phase.OPEN:
			return 1.0 - smoothstep(0.0, 1.0, share)
	return 0.0


## Everybody at a point between where they rest and their place in the pinya,
## the long way round so nobody runs through the trunk.
func _draw_colla(phase: PinyaSim.Phase, share: float, t: float) -> void:
	var f := packed(phase, share)
	var moving := phase in [PinyaSim.Phase.CLOSE, PinyaSim.Phase.OPEN]
	var steps := 3.2 if phase == PinyaSim.Phase.CLOSE else 1.8  # a second
	for i in _rest.size():
		var from := _rest[i]
		var to := _place[i]
		var turn := angle_difference(from.angle(), to.angle())
		var a := from.angle() + turn * smoothstep(0.0, 0.8, f)
		var r := lerpf(from.length(), to.length(), smoothstep(0.25, 1.0, f))
		var at := Vector2.from_angle(a) * r
		var look := lerp_angle(_face[i], _yaw(-at), smoothstep(0.0, 0.15, f))
		if phase == PinyaSim.Phase.OPEN:
			look = lerp_angle(_yaw(at), _face[i], smoothstep(0.7, 1.0, share))
		elif phase == PinyaSim.Phase.CALL:  # heads turn to the middle
			look = lerp_angle(_face[i], _yaw(-from), smoothstep(0.1, 0.6, share))
		var hop := absf(sin(t * TAU * steps + i)) * 0.05 if moving else 0.0
		var size := CrowdBodies.build(i, false) * CastellersView.ADULT
		var body := Transform3D(
			Basis(Vector3.UP, look).scaled_local(size), Vector3(at.x, hop, at.y)
		)
		var swing := CrowdBodies.SWING * 1.3 if moving else 0.0
		var gait := CrowdBodies.pack(
			CrowdBodies.seed_of(i, false), _mask(i), t * TAU * steps * 0.5 + i, swing
		)
		spots[i] = at
		for mm in bodies:
			mm.set_instance_transform(i, body)
			mm.set_instance_custom_data(i, gait)
	var up := smoothstep(0.7, 1.0, f) * PUSH
	for m in _mats:
		m.set_shader_parameter("lift", Vector2(up, up))


static func _yaw(way: Vector2) -> float:
	return atan2(-way.x, -way.y)


func _draw_tower(sim: PinyaSim, phase: PinyaSim.Phase, t: float) -> void:
	var high := sim.height()
	_tower.visible = high > 0.01
	if not _tower.visible:
		return
	var shake := sin(t * 7.0) * (0.008 + 0.09 * sim.sway / PinyaSim.SWAY)
	_tower.rotation = Vector3(shake * 0.6, 0.0, shake)
	var under := 0.0
	for k in _tiers.size():
		var got := clampf(high * _tiers.size() - k, 0.0, 1.0)
		_tiers[k].visible = got > 0.02
		under += TIER_H * got if k < TIERS.size() else TIER_H * 0.72 * got
		_tiers[k].position.y = under
	var top := _tiers[-1]
	top.rotation.y = sin(t * 2.0) * 0.3 if phase == PinyaSim.Phase.CROWN else 0.0


func _add_colla() -> void:
	var groups := RESTS.size()
	var count := 0
	for ring in RINGS:
		for k in ring.x:
			_place.append(
				Vector2.from_angle(TAU * (k + 0.5 * (ring.y % 2)) / ring.x) * ring.y * 0.01
			)
			count += 1
	# whoever stands nearest by angle takes the place, group by group
	_place.sort_custom(func(a: Vector2, b: Vector2) -> bool: return _round(a) < _round(b))
	var order: Array[int] = []
	for g in groups:
		order.append(g)
	order.sort_custom(func(a: int, b: int) -> bool: return _round(RESTS[a]) < _round(RESTS[b]))
	for i in count:
		@warning_ignore("integer_division")
		var g := order[i * groups / count]
		var nth := (
			_rest.filter(func(p: Vector2) -> bool: return p.distance_to(RESTS[g]) < 1.0).size()
		)
		var out := Vector2.from_angle(TAU * nth / 6.0 + g) * (0.72 + 0.12 * (i % 3))
		_rest.append(RESTS[g] + out)
		_face.append(_yaw(-out) + 0.5 * sin(i * 2.3))
	spots.resize(count)
	for shade: bool in [false, true]:
		var mesh := CrowdBodies.shade_mesh(false) if shade else CrowdBodies.person_mesh()
		var mm := CrowdBodies.multimesh(mesh, count)
		var mat := CrowdBodies.material(false)
		mat.set_shader_parameter("colla", true)
		mat.set_shader_parameter("shirt", SHIRT)
		var node := CrowdBodies.drawn(mm, shade)
		node.name = "Shadows" if shade else "Colla"
		node.material_override = mat
		node.custom_aabb = AABB(Vector3(-9.0, -1.0, -9.0), Vector3(18.0, 5.0, 18.0))  # coord-ok: a size
		add_child(node)
		bodies.append(mm)
		_mats.append(mat)


## Round from north, so the two sides split over the lane.
static func _round(p: Vector2) -> float:
	return fposmod(p.angle() + PI * 0.5, TAU)


static func _mask(who: int) -> int:
	var hair := CrowdBodies.Feature.SHORT_HAIR if who % 3 else CrowdBodies.Feature.BUN
	return 1 << hair


func _add_tower() -> void:
	_tower = Node3D.new()
	_tower.name = "Tower"
	add_child(_tower)
	for k in TIERS.size():
		var turned := PI / TIERS[k] * (k % 2)
		_tiers.append(CastellersView.ring(TIERS[k], TIER_AT[k], turned, 40 + 5 * k))
	var child := CastellersView.ring(1, 0.0, 0.0, 61, true)
	child.scale = Vector3.ONE * CHILD
	_tiers.append(child)
	for tier in _tiers:
		for body: MultiMeshInstance3D in tier.get_children():
			var mat: ShaderMaterial = body.material_override
			mat.set_shader_parameter("shirt", SHIRT)
		_tower.add_child(tier)


## A gralla and a drum, a little way off, who never stop looking pleased.
func _add_band() -> void:
	for k in BAND.size():
		var node := CastellersView.ring(1, 0.0, 0.0, 70 + k)
		var lift := Vector2(1.7, 1.7) if k == 0 else Vector2(0.8, 0.8)
		for body: MultiMeshInstance3D in node.get_children():
			var mat: ShaderMaterial = body.material_override
			mat.set_shader_parameter("shirt", SHIRT)
			mat.set_shader_parameter("lift", lift)
		node.position = Vector3(BAND[k].x, 0.0, BAND[k].y)
		node.rotation.y = _yaw(-BAND[k])
		add_child(node)
		var t := ToyMesh.new()
		var cache: Dictionary[String, Material] = {}
		var wood := ToyMesh.paint(cache, "wood", WOOD, 0.6)
		if k == 0:
			var way := Vector3(0.0, -0.42, -1.0).normalized()
			var lip := Vector3(0.0, 1.41, -0.17)
			t.tube(wood, PackedVector3Array([lip, lip + way * 0.34]), 0.02, 6)
			t.cylinder(wood, 0.02, 0.06, 0.09, lip + way * 0.38, 8, Basis(Vector3.RIGHT, 1.98))
		else:
			var skin := ToyMesh.paint(cache, "skin", CREAM, 0.8)
			t.cylinder(wood, 0.2, 0.2, 0.3, Vector3(0.0, 0.82, -0.34), 14)
			t.cylinder(skin, 0.19, 0.19, 0.32, Vector3(0.0, 0.82, -0.34), 14)
		var held := MeshInstance3D.new()
		held.mesh = t.mesh()
		node.add_child(held)


static func _ring_mesh() -> Mesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var m := ToyMesh.paint(cache, "line", Color.WHITE)
	var parts := 64
	for k in parts:
		var a := TAU * k / parts
		var side := Vector3(TAU * PinyaSim.REACH / parts + 0.02, 0.01, LINE)
		t.box(m, side, HillFurniture.round_at(a, PinyaSim.REACH), Basis(Vector3.UP, a))
	return t.mesh()


## A folded square round the neck, its point down the chest, dots all over.
static func _kerchief_mesh() -> Mesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var red := ToyMesh.paint(cache, "red", KERCHIEF, 0.9)
	var dot := ToyMesh.paint(cache, "dot", CREAM, 0.9)
	var r := 0.092
	var band := PackedVector3Array()
	for k in 13:
		var a := TAU * k / 12.0
		band.append(Vector3(sin(a) * r, cos(a) * r, 0.02 + 0.035 * cos(a)))
	t.tube(red, band, 0.022, 7)
	var tip := Vector3(0.0, -0.21, -0.075)
	var left := Vector3(-r, 0.0, -0.01)
	var right := Vector3(r, 0.0, -0.01)
	var chest := Vector3(0.0, -0.07, -0.115)
	for side: Array in [[left, chest], [chest, right]]:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var out := (tip - a).cross(b - a)
		out = out if out.z < 0.0 else -out
		var flap: Array[Vector3] = [a, b, tip, a.lerp(tip, 0.5)]
		t.sheet(red, flap, out)
		t.sheet(red, flap, -out)
		for spot: Vector2 in [Vector2(0.3, 0.2), Vector2(0.65, 0.2), Vector2(0.45, 0.5)]:
			var at := a.lerp(b, spot.x).lerp(tip, spot.y) + out.normalized() * 0.004
			t.ball(dot, DOT, at, Vector3.ONE, 6)
	for k in 6:
		var a := TAU * (k + 0.5) / 6.0
		var up := Vector3(sin(a), cos(a), 0.0)
		t.ball(dot, DOT, up * (r + 0.02) + Vector3.BACK * (0.02 + 0.035 * cos(a)), Vector3.ONE, 6)
	return t.mesh()


func _still(label: String, mesh: Mesh, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _add_call() -> void:
	_call = Label3D.new()
	_call.text = CALL
	_call.font_size = 72
	_call.pixel_size = 0.014
	_call.outline_size = 18
	_call.modulate = CREAM
	_call.outline_modulate = INK
	_call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_call.position = Vector3.UP * 3.4
	add_child(_call)


func _sound(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	p.position = Vector3(BAND[0].x, 1.4, BAND[0].y)
	add_child(p)
	return p
