class_name WaveView
extends Node3D
## The big wave at Sitges drawn from WaveSim (docs/specs/sitges.md): the sea
## heaping up behind the wall while spray jumps over it, the burst, the sheet
## that runs over the promenade and back, the stone that stays dark, a chalk
## line round the ground it will take, and a dog who drips. Reads the sim,
## never writes it.

const WASH := preload("res://view/shaders/wave_wash.gdshader")
const DROPS := 260
const DROP := 0.09  # m
const HUMP_OUT := 2.6  # m, how far off the wall the sea heaps up
const HUMP_HIGH := 3.1  # m over the promenade at its worst
const BURST := 5.2  # m the water flies up
const AIRTIME := 1.25  # s
const LAID := 0.03  # m the sheet lies over the stone
const LINE := 0.2  # m, the chalk line
const DRIES := 5.0  # s
const CALL := "FSSSSH!"
const HEARD := 70.0  # m
const CHALK := Color("#e8862a")
const HOT := Color("#e5487a")
const INK := Color("#26282c")
const SEA := Color("#3f8fa6")
const FOAM := Color("#eef5f2")

var drops: MultiMesh
var sheet: ShaderMaterial
var _world: SimWorld
var _hump: MeshInstance3D
var _line: MeshInstance3D
var _call: Label3D
var _roar: AudioStreamPlayer3D
var _crash: AudioStreamPlayer3D
var _was := WaveSim.Phase.CALM
var _foot := 0.0  # m, the promenade's height


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	visible = world.wave != null
	if world.wave == null:
		return
	var g := world.wave.ground
	_foot = Collide.floor_y(world.solids, Vector3(g.get_center().x, 1.0, g.get_center().y), 0.0)
	sheet = ShaderMaterial.new()
	sheet.shader = WASH
	var water := PlaneMesh.new()
	water.size = g.size
	var over := _still("Wash", water, sheet)
	# its far edge is the reach, its near one the wall
	over.transform = Transform3D(
		Basis(Vector3.UP, PI), _at(g.get_center().x, g.get_center().y, LAID)
	)
	_hump = _still("Swell", _hump_mesh(g.size.x + 3.0), _paint(SEA, 0.25, 0.94))
	_line = _still("Line", _line_mesh(g.size), _paint(CHALK, 1.0, 1.0))
	var m: StandardMaterial3D = _line.material_override
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line.position = _at(g.get_center().x, g.get_center().y, 0.02)
	_add_drops()
	_add_call(_at(g.get_center().x, g.end.y - 1.0, 3.2))
	_roar = _sound(WaveSynth.roar(WaveSim.SWELL_TIME), -1.0)
	_crash = _sound(WaveSynth.crash(WaveSim.WASH_TIME + WaveSim.DRAIN_TIME + 0.6), 2.0)
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _world.wave == null:
		return
	var sim := _world.wave
	var phase := sim.phase()
	var share := sim.share()
	var t := sim.time() + alpha * SimClock.DT
	if phase != _was and is_inside_tree():
		if phase == WaveSim.Phase.SWELL:
			_roar.play()
		elif phase == WaveSim.Phase.WASH:
			_crash.play()
	_was = phase
	var g := sim.ground
	var up := 0.0
	if phase == WaveSim.Phase.SWELL:
		up = share * share
	elif phase == WaveSim.Phase.WASH:
		up = 1.0 - smoothstep(0.0, 0.7, share)
	_hump.visible = up > 0.01
	var off := g.end.y + lerpf(HUMP_OUT, 0.7, up)
	_hump.transform = Transform3D(
		Basis.from_scale(Vector3(1.0, maxf(up, 0.01), 1.0)), _at(g.get_center().x, off, -1.4)
	)
	sheet.set_shader_parameter("reach", sim.reach())
	var came := sim.reach() if phase == WaveSim.Phase.WASH else 1.0
	sheet.set_shader_parameter("wetted", came)
	sheet.set_shader_parameter("churn", 1.0 if phase == WaveSim.Phase.WASH else 0.0)
	sheet.set_shader_parameter("damp", _damp(phase, t))
	_line.visible = phase == WaveSim.Phase.SWELL
	_call.visible = _line.visible
	if _line.visible:
		var m: StandardMaterial3D = _line.material_override
		var beat := 0.6 + 0.4 * sin(t * TAU * lerpf(1.5, 4.5, share))
		m.albedo_color = Color(CHALK.lerp(HOT, share), beat)
	_draw_drops(sim, t)


## The stone is wet from the wash on and dries through the calm.
static func _damp(phase: WaveSim.Phase, t: float) -> float:
	match phase:
		WaveSim.Phase.WASH, WaveSim.Phase.DRAIN:
			return 1.0
		WaveSim.Phase.CALM:
			return clampf(1.0 - t / DRIES, 0.0, 1.0)
	return 0.0


## Spray that jumps the wall while it heaps up, then the burst: every drop on
## its own arc from the wall in over the promenade. The last ones fall off a
## dog who was in it.
func _draw_drops(sim: WaveSim, t: float) -> void:
	var g := sim.ground
	var broke := t - WaveSim.CALM_TIME - WaveSim.SWELL_TIME
	var nothing := Transform3D(Basis.from_scale(Vector3.ZERO), _at(g.position.x, g.end.y, 0.0))
	var shed := 0
	for d in sim.dripping:
		shed += 8 if d > 0.0 else 0
	for k in DROPS:
		if k < shed:
			drops.set_instance_transform(k, _drip(sim, k, t))
			drops.set_instance_color(k, SEA.lerp(FOAM, 0.5))
			continue
		var along := fposmod(k * 0.618, 1.0)
		var rnd := fposmod(k * 0.377 + 0.21, 1.0)
		var life := (broke - rnd * 0.35) / AIRTIME
		var high := BURST * lerpf(0.45, 1.0, fposmod(k * 0.271, 1.0))
		var inland := g.size.y * lerpf(0.1, 0.95, rnd)
		if broke < 0.0 and k % 3 == 0:  # the warning: it spits over the wall
			life = fposmod((broke + WaveSim.SWELL_TIME) * 1.6 + rnd, 1.0)
			high = 0.5 + 1.7 * sim.share()
			inland = 0.4 + rnd * 1.4
			if sim.phase() != WaveSim.Phase.SWELL:
				life = -1.0
		if life <= 0.0 or life >= 1.0:
			drops.set_instance_transform(k, nothing)
			continue
		var x := lerpf(g.position.x, g.end.x, along) + (rnd - 0.5) * 3.0 * life
		var y := 0.5 + high * 4.0 * life * (1.0 - life) - 0.5 * life
		var big := (
			lerpf(2.0, 0.7, life)
			* (0.45 + 1.1 * fposmod(k * 0.719, 1.0))
			* (1.0 - smoothstep(0.85, 1.0, life))
		)
		var at := _at(x, g.end.y - inland * life, maxf(y, 0.05))
		drops.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * big), at))
		drops.set_instance_color(k, FOAM.lerp(SEA, 0.35 * fposmod(k * 0.53, 1.0)))


## Eight drops a wet dog, off her belly one after another.
func _drip(sim: WaveSim, k: int, t: float) -> Transform3D:
	@warning_ignore("integer_division")
	var nth := k / 8
	for i in sim.dripping.size():
		if sim.dripping[i] <= 0.0:
			continue
		if nth > 0:
			nth -= 1
			continue
		var fall := fposmod(t * 1.8 + k * 0.29, 1.0)
		var d := _world.dogs[i]
		var out := HillFurniture.round_at(k * 2.4, 0.14)
		var at := d.position + out + Vector3.UP * (0.34 - 0.34 * fall * fall)
		return Transform3D(Basis.from_scale(Vector3(0.25, 0.42, 0.25)), at)
	return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)


func _at(x: float, z: float, over: float) -> Vector3:
	return Vector3(x, _foot + over, z)


## A rounded ridge of sea, highest in the middle, its crest gone to foam.
static func _hump_mesh(wide: float) -> Mesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var mats: Array[Material] = [
		ToyMesh.paint(cache, "sea", SEA, 0.2), ToyMesh.paint(cache, "foam", FOAM, 0.9)
	]
	var points := PackedVector3Array()
	var pick := PackedInt32Array()
	var cols := 25
	for r in 9:
		var a := PI * r / 8.0
		for c in cols:
			var u := 2.0 * c / (cols - 1) - 1.0
			var high := (HUMP_HIGH + 1.4) * (1.0 - 0.6 * u * u) + 0.12 * sin(c * 1.1)
			var lean := 0.9 * pow(sin(a), 3.0)  # it curls toward the wall
			points.append(Vector3(u * wide * 0.5, high * sin(a), 1.5 * cos(a) - lean))
			if r > 0 and c > 0:
				pick.append(1 if r in [4, 5] or (r == 3 and c % 3 == 0) else 0)
	t.skin(points, cols, mats, pick)
	return t.mesh()


## A frame of chalk on the ground, open at the wall.
static func _line_mesh(size: Vector2) -> Mesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var m := ToyMesh.paint(cache, "line", Color.WHITE)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (size.x - LINE) * 0.5, 0.0, 0.0)
		t.box(m, Vector3(LINE, 0.01, size.y), at)
	t.box(m, Vector3(size.x, 0.01, LINE), Vector3(0.0, 0.0, -(size.y - LINE) * 0.5))
	return t.mesh()


func _add_drops() -> void:
	drops = MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_colors = true
	var ball := SphereMesh.new()
	ball.radius = DROP
	ball.height = DROP * 2.0
	ball.radial_segments = 8
	ball.rings = 4
	drops.mesh = ball
	drops.instance_count = DROPS
	var mi := MultiMeshInstance3D.new()
	mi.name = "Drops"
	mi.multimesh = drops
	var m := _paint(Color.WHITE, 0.5, 1.0)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	mi.material_override = m
	mi.custom_aabb = AABB(_at(0.0, 0.0, 0.0), Vector3.ZERO).grow(400.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


static func _paint(col: Color, rough: float, alpha: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col, alpha)
	m.roughness = rough
	if alpha < 1.0 or col == CHALK:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _still(label: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	if label != "Swell":  # the ridge has its sea and its foam
		mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _add_call(at: Vector3) -> void:
	_call = Label3D.new()
	_call.text = CALL
	_call.font_size = 72
	_call.pixel_size = 0.014
	_call.outline_size = 18
	_call.modulate = FOAM
	_call.outline_modulate = INK
	_call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_call.position = at
	add_child(_call)


func _sound(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 10.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	var g := _world.wave.ground
	p.position = _at(g.get_center().x, g.end.y, 0.5)
	add_child(p)
	return p
