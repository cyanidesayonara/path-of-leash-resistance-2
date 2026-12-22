class_name PigeonView
extends Node3D
## The flock drawn (docs/specs/pigeons.md): birds a little over life size so
## they read from the play camera, a body, a head that pecks and two wings
## each, one MultiMesh per part so the flock costs four draw calls; the
## flutter when it bursts and a coo now and then while it pecks. Reads the
## sim and never writes it.

const GREY := Color("#8b95a3")
const PALE := Color("#b3bac3")
const SLATE := Color("#4f5a69")
const GREEN := Color("#3f7f73")
const VIOLET := Color("#7d5a8c")
const FEET := Color("#c9675a")
const EYE := Color("#e8842c")
## Rings, forward is +z: [z, y, half width, half height].
const BODY: Array[Vector4] = [
	Vector4(-0.27, 0.09, 0.03, 0.004),
	Vector4(-0.26, 0.09, 0.042, 0.008),
	Vector4(-0.16, 0.1, 0.045, 0.02),
	Vector4(-0.08, 0.115, 0.075, 0.062),
	Vector4(0.02, 0.125, 0.09, 0.082),
	Vector4(0.09, 0.145, 0.074, 0.074),
	Vector4(0.12, 0.185, 0.045, 0.045),
	Vector4(0.12, 0.2, 0.01, 0.01),
]
## About the neck, NECK_AT.
const HEAD: Array[Vector4] = [
	Vector4(-0.02, -0.03, 0.02, 0.02),
	Vector4(0.0, -0.01, 0.046, 0.046),
	Vector4(0.012, 0.035, 0.035, 0.036),
	Vector4(0.024, 0.066, 0.038, 0.042),
	Vector4(0.034, 0.092, 0.024, 0.026),
	Vector4(0.036, 0.1, 0.004, 0.004),
]
const BEAK: Array[Vector4] = [
	Vector4(0.055, 0.066, 0.011, 0.01),
	Vector4(0.085, 0.06, 0.007, 0.006),
	Vector4(0.1, 0.053, 0.001, 0.001),
]
const NECK_AT := Vector3(0.0, 0.17, 0.095)
const WING_AT := Vector3(0.062, 0.165, 0.03)  # a shoulder
const PECK_EVERY := 1.7  # s, each bird on its own beat
const PECK := 1.75  # rad, head down to the crumbs
const FLAP_RATE := 9.0  # beats a second in the air
const COO_MIN := 3.0  # s between coos
const COO_MAX := 8.0  # s
const COO_DB := -10.0
const FLUTTER_DB := -2.0
const SOUND_RANGE := 30.0  # m, where a sound fades out

var _world: SimWorld
var _prev := PackedVector3Array()
var _parts: Array[MultiMesh] = []
var _flutter: AudioStreamPlayer3D
var _coo: AudioStreamPlayer3D
var _seen_bursts := 0
var _coo_in := 0.0
var _clock := 0.0
var _rng := RandomNumberGenerator.new()


func bind(world: SimWorld) -> void:
	_world = world
	if world.flock == null:
		return
	for mesh: Mesh in [_body_mesh(), _head_mesh(), _wing_mesh(-1.0), _wing_mesh(1.0)]:
		_parts.append(_part(mesh))
	_flutter = _player(SoundSynth.flutter(), FLUTTER_DB)
	_coo = _player(SoundSynth.coo(), COO_DB)
	_seen_bursts = world.flock.bursts
	_coo_in = _rng.randf_range(COO_MIN, COO_MAX)
	before_step()


## Call before each sim step: remembers where every bird was.
func before_step() -> void:
	if _world == null or _world.flock == null:
		return
	_prev = _world.flock.birds.duplicate()


func draw(alpha: float, dt: float) -> void:
	if _world == null or _world.flock == null:
		return
	var f := _world.flock
	_clock += dt
	for i in PigeonSim.BIRDS:
		var p := _prev[i].lerp(f.birds[i], alpha) if i < _prev.size() else f.birds[i]
		var face := f.facing[i]
		var basis_y := Basis.looking_at(Vector3(face.x, 0.0, face.y), Vector3.UP, true)
		var up := Transform3D(basis_y, p)
		var up_there := f.airborne(i)
		_parts[0].set_instance_transform(i, up)
		var beat := fposmod(_clock / PECK_EVERY + i * 0.37, 1.0)
		var down := 0.0 if up_there else smoothstep(0.55, 0.65, beat) * smoothstep(0.92, 0.82, beat)
		down *= 0.8 + 0.2 * cos(_clock * 24.0)
		var nod := Transform3D(Basis(Vector3.RIGHT, down * PECK), NECK_AT)
		_parts[1].set_instance_transform(i, up * nod)
		for side in 2:
			var out := -1.0 if side == 0 else 1.0
			# folded, a wing lies back along the body; open, it beats
			var pose := Basis(Vector3.UP, out * 1.42) * Basis(Vector3.RIGHT, 0.12)
			pose = Basis(Vector3.BACK, -out * 0.95) * pose
			if up_there:
				pose = Basis(Vector3.BACK, out * sin(TAU * FLAP_RATE * _clock + i) * 0.95)
			var at := WING_AT * Vector3(out, 1.0, 1.0)
			_parts[2 + side].set_instance_transform(i, up * Transform3D(pose, at))
	_sound(f, dt)


func _sound(f: PigeonSim, dt: float) -> void:
	var middle := Vector3.ZERO
	for b in f.birds:
		middle += b
	middle /= PigeonSim.BIRDS
	if f.bursts != _seen_bursts:
		_seen_bursts = f.bursts
		_flutter.position = middle
		_flutter.play()
	if f.state != PigeonSim.State.PECKING:
		return
	_coo_in -= dt
	if _coo_in <= 0.0:
		_coo_in = _rng.randf_range(COO_MIN, COO_MAX)
		_coo.position = middle
		_coo.pitch_scale = _rng.randf_range(0.9, 1.1)
		_coo.play()


static func _add(st: SurfaceTool, mesh: Mesh, at := Transform3D.IDENTITY) -> void:
	st.append_from(mesh, 0, at)


static func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _shell(rings: Array[Vector4], sides: int, paint: Callable) -> ArrayMesh:
	var shell := SkinMesh.shell(rings, sides, 2)
	var points: PackedVector3Array = shell[0]
	var colors := PackedColorArray()
	for p in points:
		var col: Color = paint.call(p)
		colors.append(col)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = shell[1]
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = shell[2]
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func _body_mesh() -> ArrayMesh:
	var st := _start()
	var paint := func(p: Vector3) -> Color:
		var col := GREY.lerp(PALE, smoothstep(0.12, 0.05, p.y))
		return col.lerp(SLATE, smoothstep(-0.2, -0.235, p.z))
	_add(st, _shell(BODY, 12, paint))
	var red := func(_p: Vector3) -> Color: return FEET
	for side: float in [-1.0, 1.0]:
		var x := Transform3D(Basis.IDENTITY, Vector3(side * 0.035, 0.0, 0.0))
		var leg: Array[Vector4] = [
			Vector4(0.0, 0.07, 0.008, 0.008),
			Vector4(0.005, 0.012, 0.006, 0.006),
			Vector4(0.02, 0.006, 0.016, 0.004),
			Vector4(0.05, 0.005, 0.014, 0.003),
		]
		_add(st, _shell(leg, 5, red), x)
	return st.commit()


static func _head_mesh() -> ArrayMesh:
	var st := _start()
	var sheen := func(p: Vector3) -> Color:
		var col := VIOLET.lerp(GREEN, smoothstep(-0.005, 0.015, p.y))
		return col.lerp(SLATE, smoothstep(0.03, 0.045, p.y))
	_add(st, _shell(HEAD, 10, sheen))
	var horn := func(_p: Vector3) -> Color: return SLATE.darkened(0.4)
	_add(st, _shell(BEAK, 6, horn))
	for side: float in [-1.0, 1.0]:
		var eye: Array[Vector4] = [
			Vector4(0.034, 0.072, 0.001, 0.001),
			Vector4(0.038, 0.072, 0.007, 0.006),
			Vector4(0.046, 0.072, 0.007, 0.006),
			Vector4(0.05, 0.072, 0.001, 0.001),
		]
		var orange := func(_p: Vector3) -> Color: return EYE
		var at := Transform3D(Basis.IDENTITY, Vector3(side * 0.032, 0.0, 0.0))
		_add(st, _shell(eye, 6, orange), at)
	return st.commit()


## A wing reaching out to `side`, its two dark bars across the coverts.
static func _wing_mesh(side: float) -> ArrayMesh:
	var st := _start()
	var rings: Array[Vector4] = [
		Vector4(0.0, 0.0, 0.05, 0.012),
		Vector4(0.1, 0.012, 0.075, 0.012),
		Vector4(0.2, 0.006, 0.062, 0.008),
		Vector4(0.3, 0.0, 0.026, 0.004),
		Vector4(0.31, 0.0, 0.004, 0.002),
	]
	var paint := func(p: Vector3) -> Color:
		var bars := maxf(
			smoothstep(0.014, 0.008, absf(p.z - 0.13)), smoothstep(0.014, 0.008, absf(p.z - 0.2))
		)
		var col := PALE.lerp(SLATE, maxf(bars, smoothstep(0.24, 0.28, p.z)))
		return col
	_add(
		st, _shell(rings, 10, paint), Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3.ZERO)
	)
	return st.commit()


func _part(mesh: Mesh) -> MultiMesh:
	var mat := SkinMesh.material(false)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0, mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	# white, or the web renderer reads the birds black (view/crowd_view.gd)
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = PigeonSim.BIRDS
	for i in PigeonSim.BIRDS:
		mm.set_instance_color(i, Color.WHITE)
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	add_child(inst)
	return mm


func _player(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.bus = AudioBuses.EFFECTS
	p.max_distance = SOUND_RANGE
	add_child(p)
	return p
