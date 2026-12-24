class_name TracaView
extends Node3D
## The firecrackers across Carrer del Mar (docs/specs/badalona.md), drawn from
## TracaSim: a red paper string sagging from balcony to balcony, the spark
## climbing its fuse, the bangs and the smoke running along it, scraps on the
## ground. While it is lit the street under it glows: that is where not to be.

const CRACKERS := 88
const SAG := 0.9  # m
const CRACKER := Vector2(0.055, 0.3)  # m, its girth and length
const FUSE_LONG := 1.7  # m of fuse hanging from the west balcony
const FLASHES := 5
const PUFFS := 18
const PUFF_LIFE := 2.6  # s
const SCRAPS := 110
const FALL := 1.5  # m/s
const RED := Color("#c8321f")
const PAPER := Color("#e06a4a")
const SPARK := Color("#ffd97a")
const SMOKE := Color("#e9e4da")
const GLOW := Color("#ff9c3a")
const LOUD := 4.0  # dB

var _world: SimWorld
var _string: MultiMesh
var _flash: MultiMesh
var _puffs: MultiMesh
var _scraps: MultiMesh
var _spark: MeshInstance3D
var _ground: MeshInstance3D
var _ground_mat: StandardMaterial3D
var _fizz: AudioStreamPlayer3D
var _bang: AudioStreamPlayer3D
var _was: TracaSim.State = TracaSim.State.HUNG
var _street := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	visible = world.traca != null
	if world.traca == null:
		return
	var body := CylinderMesh.new()
	body.top_radius = CRACKER.x
	body.bottom_radius = CRACKER.x
	body.height = CRACKER.y
	body.radial_segments = 6
	body.rings = 1
	_string = _many("Crackers", body, CRACKERS, _paint(RED), true)
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	ball.radius = 0.5
	ball.height = 1.0
	_flash = _many("Flashes", ball, FLASHES, _paint(SPARK, 5.0), false)
	var smoke := _paint(SMOKE)
	smoke.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke.albedo_color.a = 0.32
	_puffs = _many("Smoke", ball, PUFFS, smoke, false)
	var scrap := QuadMesh.new()
	scrap.size = Vector2.ONE * 0.07
	scrap.orientation = PlaneMesh.FACE_Y
	var paper := _paint(PAPER)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	_scraps = _many("Scraps", scrap, SCRAPS, paper, false)
	_spark = MeshInstance3D.new()
	_spark.mesh = ball
	_spark.material_override = _paint(SPARK, 6.0)
	add_child(_spark)
	_street = _floor(world.traca.from.lerp(world.traca.to, 0.5))
	_draw_cord()
	_draw_ground()
	var time := TracaSim.FUSE_TIME
	_fizz = _sound(CoastSynth.fuse(time), LOUD - 8.0)
	_bang = _sound(CoastSynth.bangs(TracaSim.POP_TIME), LOUD)
	_was = world.traca.state
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _world.traca == null:
		return
	var string := _world.traca
	if string.state != _was:
		if string.state == TracaSim.State.FUSE and is_inside_tree():
			_fizz.play()
		elif string.state == TracaSim.State.POP and is_inside_tree():
			_fizz.stop()
			_bang.play()
		_was = string.state
	var popping := string.state == TracaSim.State.POP
	var spent := string.state == TracaSim.State.SPENT
	var t := string.state_t + alpha * SimClock.DT
	var burnt := string.share() if popping else (1.0 if spent else 0.0)
	# s since the bangs began, INF before
	var since := t if popping else (TracaSim.POP_TIME + t if spent else -1.0)
	for k in CRACKERS:
		var u := (k + 0.5) / CRACKERS
		var lean := (1.0 if k % 2 == 0 else -1.0) * 0.5
		var tilt := Basis(Vector3.RIGHT, lean).scaled(Vector3.ONE * (0.0 if u < burnt else 1.0))
		var at := along(u) + tilt * Vector3.DOWN * CRACKER.y * 0.5
		_string.set_instance_transform(k, Transform3D(tilt, at))
	for k in FLASHES:
		var beat := floorf(t * 26.0)
		var size := (0.22 + 0.34 * _hash(k + beat * 7.0)) if popping else 0.0
		var u := clampf(burnt + (_hash(k * 3.0 + beat) - 0.5) * 0.09, 0.0, 1.0)
		var off := Vector3(0.0, _hash(beat + k) - 0.6, _hash(beat * 3.0 + k) - 0.5) * 0.4
		_flash.set_instance_transform(k, _ball(along(u) + off, size))
	for k in PUFFS:
		var u := (k + 0.5) / PUFFS
		var age := since - u * TracaSim.POP_TIME if since >= 0.0 else -1.0
		var f := age / PUFF_LIFE
		var size := sin(PI * clampf(f, 0.0, 1.0)) * (1.0 + 0.9 * _hash(k + 5.0))
		var drift := Vector3(0.0, 0.9 * f, 0.5 * f * (_hash(k * 1.0) - 0.2))
		_puffs.set_instance_transform(k, _ball(along(u) + drift, size))
	for k in SCRAPS:
		_scraps.set_instance_transform(k, _scrap(k, since))
	_spark.visible = string.state == TracaSim.State.FUSE
	var climb := string.share()
	_spark.position = along(0.0) + Vector3.DOWN * FUSE_LONG * (1.0 - climb)
	_spark.scale = Vector3.ONE * (0.12 + 0.1 * _hash(floorf(t * 30.0)))
	_ground.visible = string.lit()
	var beat_on := 0.5 + 0.5 * sin(t * TAU * lerpf(1.5, 4.0, climb))
	_ground_mat.albedo_color.a = 0.42 if popping else 0.12 + 0.22 * beat_on


## The string's curve, 0 at the west balcony to 1 at the east.
func along(u: float) -> Vector3:
	var string := _world.traca
	return string.from.lerp(string.to, u) + Vector3.DOWN * SAG * 4.0 * u * (1.0 - u)


func _floor(p: Vector3) -> float:
	return Collide.floor_y(_world.solids, Vector3(p.x, 1.0, p.z), 0.0)


func _scrap(k: int, since: float) -> Transform3D:
	var u := _hash(k * 1.7)
	var age := since - u * TracaSim.POP_TIME
	if since < 0.0 or age < 0.0:
		return _ball(Vector3.ZERO, 0.0)
	var top := along(u)
	var floor_y := _street + 0.012 + 0.0004 * (k % 16)
	var y := maxf(top.y - age * FALL * (0.7 + 0.6 * _hash(k + 0.5)), floor_y)
	var down := (top.y - y) / (top.y - floor_y)
	var out := Vector3(_hash(k + 9.0) - 0.5, 0.0, (_hash(k + 4.0) - 0.5) * 3.4) * down
	var falling := y > floor_y + 0.001
	var turn := Basis(Vector3.UP, TAU * _hash(k + 2.0))
	if falling:
		turn = turn * Basis(Vector3.RIGHT, age * 9.0 + k)
	return Transform3D(turn, Vector3(top.x, y, top.z) + out)


func _draw_cord() -> void:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var cord := ToyMesh.paint(cache, "cord", Color("#6b4a34"), 0.95)
	var line := PackedVector3Array([along(0.0) + Vector3.DOWN * FUSE_LONG])
	for k in 17:
		line.append(along(k / 16.0))
	t.tube(cord, line, 0.012, 5)
	var mi := MeshInstance3D.new()
	mi.name = "Cord"
	mi.mesh = t.mesh()
	add_child(mi)


func _draw_ground() -> void:
	var string := _world.traca
	var way := string.to - string.from
	var quad := QuadMesh.new()
	quad.size = Vector2(Vector2(way.x, way.z).length() - 0.4, TracaSim.REACH * 2.0)
	quad.orientation = PlaneMesh.FACE_Y
	_ground_mat = _paint(GLOW, 0.8)
	_ground_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ground_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ground = MeshInstance3D.new()
	_ground.name = "Under"
	_ground.mesh = quad
	_ground.material_override = _ground_mat
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mid := (string.from + string.to) * 0.5
	_ground.position = Vector3(mid.x, _street + 0.02, mid.z)
	_ground.rotation.y = -atan2(way.z, way.x)
	add_child(_ground)


func _many(label: String, mesh: Mesh, n: int, mat: Material, shade: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.name = label
	mi.multimesh = mm
	mi.material_override = mat
	if not shade:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# it is moved about by hand: its box is the whole width of the street
	var string := _world.traca
	var box := AABB(string.from, Vector3.ZERO).expand(string.to).grow(5.0)
	mi.custom_aabb = box
	add_child(mi)
	return mm


func _sound(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = 70.0
	p.bus = AudioBuses.EFFECTS
	p.position = along(0.5)
	add_child(p)
	return p


static func _paint(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m


static func _ball(at: Vector3, size: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * size), at)


static func _hash(x: float) -> float:
	return fposmod(sin(x * 12.9898 + 4.1) * 43758.5453, 1.0)
