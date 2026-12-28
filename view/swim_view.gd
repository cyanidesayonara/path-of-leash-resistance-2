class_name SwimView
extends Node3D
## What the sea does round whoever is in it (docs/specs/swimming.md): rings that
## widen behind a swimmer, a splash going in, and a dog who comes out dripping
## and shakes herself dry. Reads the sim, never writes it.

const RINGS := 64
const RING_TIME := 1.5  # s
const EVERY := 0.26  # s between a swimmer's rings, moving
const IDLE := 0.8  # s, treading water
const WADES := 0.12  # how deep in before the water shows it
const DRIPS := 3.4  # s she drips
const SHAKE_AT := 0.7  # s after coming out
const SHAKE_TIME := 0.9
const SHAKE := 0.3  # rad
const FOAM := Color("#eef5f2")
const DROP := Color("#a9d3dc")

var vfx: DogVfx
var _world: SimWorld
var _rings: MultiMesh
var _born := PackedFloat32Array()  # s, when each ring began; -INF for none
var _on := PackedVector3Array()  # and where
var _next := 0
var _time := 0.0
var _due := PackedFloat32Array()  # dogs, then humans
var _deep := PackedFloat32Array()  # the deepest each has been since it was dry
var _out := PackedFloat32Array()  # s since each dog came out; INF dry
var _splash: AudioStreamPlayer3D


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	visible = world.solid_grid.sea != null
	if not visible:
		return
	var bodies := world.dogs.size() + world.humans.size()
	_due.resize(bodies)
	_deep.resize(bodies)
	_out.resize(world.dogs.size())
	_out.fill(INF)
	_born.resize(RINGS)
	_born.fill(-INF)
	_on.resize(RINGS)
	_rings = MultiMesh.new()
	_rings.transform_format = MultiMesh.TRANSFORM_3D
	_rings.use_colors = true
	_rings.mesh = _ring()
	_rings.instance_count = RINGS
	for k in RINGS:
		MeshSpots.put(_rings, k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MultiMeshInstance3D.new()
	mi.name = "Rings"
	mi.multimesh = _rings
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_splash = AudioStreamPlayer3D.new()
	_splash.stream = SwimSynth.splash()
	_splash.unit_size = 6.0
	_splash.max_distance = 60.0
	_splash.bus = AudioBuses.EFFECTS
	add_child(_splash)


## `at` is where each body is drawn, dogs and then humans.
func draw(at: PackedVector3Array, dt: float) -> void:
	if _world == null or not visible:
		return
	_time += dt
	for i in at.size():
		var dog := i < _world.dogs.size()
		var human := i - _world.dogs.size()
		var water := _world.dogs[i].water if dog else _world.humans[human].water
		_wet(i, at[i], water, dt)
		if dog:
			_dry(i, at[i], water, dt)
	for k in RINGS:
		if _born[k] == -INF:
			continue
		var f := minf((_time - _born[k]) / RING_TIME, 1.0)
		var wide := lerpf(0.6, 2.5, sqrt(f))
		MeshSpots.put(_rings, k, Transform3D(Basis.from_scale(Vector3(wide, 1.0, wide)), _on[k]))
		if f == 1.0:
			_born[k] = -INF
		_rings.set_instance_color(k, Color(FOAM, 0.55 * (1.0 - f) * (1.0 - f)))


## How far over a dog is rolled, shaking herself dry (rad).
func roll(dog: int) -> float:
	if dog >= _out.size():
		return 0.0
	var f := (_out[dog] - SHAKE_AT) / SHAKE_TIME
	return SHAKE * sin(f * PI) * sin(_out[dog] * 44.0) if f > 0.0 and f < 1.0 else 0.0


func _wet(i: int, p: Vector3, water: float, dt: float) -> void:
	var level := _world.solid_grid.sea.level
	var was := _deep[i]
	_deep[i] = maxf(was, water) if water > 0.0 else 0.0
	if was < 0.5 and _deep[i] >= 0.5:
		_splashes(Vector3(p.x, level, p.z))
	if water < WADES:
		return
	_due[i] -= dt * lerpf(0.5, 1.0, water)
	if _due[i] > 0.0:
		return
	var v := _world.dogs[i].velocity if i < _world.dogs.size() else Vector3.ZERO
	var going := i >= _world.dogs.size() and not _world.humans[i - _world.dogs.size()].stands()
	_due[i] = EVERY if going or v.length() > 0.4 else IDLE
	ring(p)


## One that widens round `p` from now.
func ring(p: Vector3) -> void:
	_on[_next] = Vector3(p.x, _world.solid_grid.sea.level + 0.03, p.z)
	_born[_next] = _time
	_next = (_next + 1) % RINGS


## Drops go up, and it is heard.
func _splashes(on: Vector3) -> void:
	if vfx != null:
		vfx.burst(on, 9, FOAM, 1.5, 2.6, 0.11, 0.6)
		vfx.burst(on, 5, DROP, 1.0, 3.2, 0.07, 0.7)
	if _splash.is_inside_tree():
		_splash.position = on
		_splash.play()


func _dry(i: int, p: Vector3, water: float, dt: float) -> void:
	if water > 0.0:
		if _deep[i] >= SwimSea.DEEP:
			_out[i] = 0.0
		return
	if _out[i] > DRIPS:
		_out[i] = INF
		return
	var was := _out[i]
	_out[i] += dt
	if vfx == null:
		return
	var shaking := absf(roll(i)) > 0.0
	var each := 0.045 if shaking else 0.24
	if floorf(was / each) != floorf(_out[i] / each):
		var from := p + Vector3.UP * (0.42 if shaking else 0.24)
		vfx.burst(from, 3 if shaking else 1, DROP, 2.4 if shaking else 0.2, 1.4, 0.05, 0.5)


## A flat ring 1 m across, its edges fading into the water.
static func _ring() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rims: Array[Vector2] = [Vector2(0.38, 0.0), Vector2(0.46, 1.0), Vector2(0.5, 0.0)]
	const SIDES := 24
	for r in 2:
		for k in SIDES:
			for v: Vector2i in [
				Vector2i(0, 0),
				Vector2i(1, 0),
				Vector2i(1, 1),
				Vector2i(0, 0),
				Vector2i(1, 1),
				Vector2i(0, 1)
			]:
				var rim := rims[r + v.x]
				var a := TAU * (k + v.y) / SIDES
				st.set_normal(Vector3.UP)
				st.set_color(Color(1.0, 1.0, 1.0, rim.y))
				st.add_vertex(Vector3(cos(a) * rim.x, 0.0, sin(a) * rim.x))
	return st.commit()
