class_name WindView
extends Node3D
## A gust one can see coming (docs/specs/weather.md), drawn from WindSim: dry
## leaves and scraps of paper run past low down, pale streaks over them, the
## washing, palms and trees lean by the `gust` shader global, and the sound
## rises. Reads the sim, never writes it.

const GUST := &"gust"
const LEAVES := 110
const STREAKS := 40
const FIELD := 15.0  # m about the dog, a leaf's whole run
const LEAF := Vector2(0.3, 0.19)  # m
const STREAK := Vector3(3.0, 0.022, 0.022)  # m
const RUN := 9.0  # m/s, a leaf with a gust behind it
const STREAK_RUN := 17.0  # m/s
const HIGH := 1.6  # m, the highest a leaf jumps
const EASE := 5.0  # /s
const QUIET_DB := -60.0
const FULL_DB := -7.0
const PAPER: Array[Color] = [
	Color("#a5713a"), Color("#c49a4c"), Color("#7f5a34"), Color("#ece4d0"), Color("#8c8a45")
]

## 0-1, what is drawn of the warning and the gust.
var shown := 0.0
var _world: SimWorld
var _leaves: MultiMeshInstance3D
var _streaks: MultiMeshInstance3D
var _at := PackedVector3Array()  # x and z in the field, y a phase
var _streak_at := PackedVector3Array()
var _audio: AudioStreamPlayer
var _was := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 8712
	var quad := QuadMesh.new()
	quad.size = LEAF
	_leaves = _field(quad, LEAVES, 1.0)
	var line := BoxMesh.new()
	line.size = STREAK
	_streaks = _field(line, STREAKS, 0.45)
	_at.clear()
	_streak_at.clear()
	for i in LEAVES:
		_at.append(_spot(rng))
		_leaves.multimesh.set_instance_color(i, PAPER[i % PAPER.size()])
	for i in STREAKS:
		_streak_at.append(_spot(rng))
		_streaks.multimesh.set_instance_color(i, Color(1.0, 0.98, 0.92))
	_audio = AudioStreamPlayer.new()
	_audio.stream = WindSynth.loop()
	_audio.bus = AudioBuses.EFFECTS
	_audio.volume_db = QUIET_DB
	add_child(_audio)
	shown = 0.0
	draw(1.0)


func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set(GUST, Vector3.ZERO)


func draw(alpha: float) -> void:
	if _world == null or _world.wind == null:
		return
	var sim := _world.wind
	var now := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(now - _was, 0.0, 0.1)
	_was = now
	var want := maxf(sim.strength, sim.warning() * 0.75)
	shown = lerpf(shown, want, 1.0 - exp(-EASE * dt))
	RenderingServer.global_shader_parameter_set(GUST, sim.way * shown)
	var on := shown > 0.02
	_leaves.visible = on
	_streaks.visible = on
	_sound(on)
	if not on or _world.dogs.is_empty():
		return
	var focus := _world.dogs[0].position
	_blow_leaves(sim.way, focus, dt, now)
	_blow_streaks(sim.way, focus, dt)


## Bounding along the ground, each at its own height and tumble.
func _blow_leaves(way: Vector3, focus: Vector3, dt: float, now: float) -> void:
	for i in LEAVES:
		var p := _run(_at[i], way, RUN * shown * (0.7 + 0.6 * _at[i].y), dt)
		_at[i] = p
		var hop := absf(sin(now * (2.0 + 2.0 * p.y) + p.y * 40.0))
		var spin := Vector3(now * (5.0 + 4.0 * p.y), now * 3.0 + i, now * 6.0 * p.y)
		var size := Vector3.ONE * minf(shown * 2.0, 1.0)
		var at := Vector3(focus.x + p.x, focus.y + 0.06 + hop * HIGH * p.y * shown, focus.z + p.z)
		var turned := Basis.from_euler(spin).scaled(size)
		_leaves.multimesh.set_instance_transform(i, Transform3D(turned, at))


func _blow_streaks(way: Vector3, focus: Vector3, dt: float) -> void:
	var along := Basis(way, Vector3.UP, way.cross(Vector3.UP))
	for i in STREAKS:
		var p := _run(_streak_at[i], way, STREAK_RUN, dt)
		_streak_at[i] = p
		var end := 1.0 - absf(Vector2(p.x, p.z).dot(Vector2(way.x, way.z))) / FIELD
		var size := Vector3(clampf(end * 1.5, 0.0, 1.0) * shown, 1.0, 1.0)
		var at := Vector3(focus.x + p.x, focus.y + 0.3 + 2.4 * p.y, focus.z + p.z)
		_streaks.multimesh.set_instance_transform(i, Transform3D(along.scaled_local(size), at))


## A place in the field moved downwind, and back upwind once it is through.
static func _run(p: Vector3, way: Vector3, speed: float, dt: float) -> Vector3:
	var out := p + way * speed * dt
	out.y = p.y
	if out.x * way.x + out.z * way.z > FIELD:
		out -= way * FIELD * 2.0
		out.y = p.y
	return out


static func _spot(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(rng.randf_range(-FIELD, FIELD), rng.randf(), rng.randf_range(-FIELD, FIELD))


func _sound(on: bool) -> void:
	if not is_inside_tree():
		return
	if on != _audio.playing:
		_audio.playing = on
	_audio.volume_db = lerpf(-34.0, FULL_DB, shown) if on else QUIET_DB
	_audio.pitch_scale = 0.8 + 0.35 * shown


func _field(mesh: Mesh, count: int, opacity: float) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.95
	if opacity < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 1.0, 1.0, opacity)
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(out)
	return out
