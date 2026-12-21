class_name PigeonView
extends Node3D
## The flock drawn (docs/specs/pigeons.md): grey-box birds a little over
## life size so they read from the play camera, a body, a head
## and a pair of wings each, one MultiMesh per part so the flock costs three
## draw calls; the flutter when it bursts and a coo now and then while it
## pecks. Reads the sim and never writes it.

const BODY_COLOR := Color("#7d8794")
const HEAD_COLOR := Color("#4f5f6e")
const WING_COLOR := Color("#9aa3ad")
const BODY_SIZE := Vector3(0.2, 0.17, 0.32)  # m
const HEAD_SIZE := Vector3(0.12, 0.12, 0.12)  # m
const HEAD_AT := Vector3(0.0, 0.18, 0.15)  # m from the feet, forward is +z
const BODY_AT := 0.1  # m, the body's middle above the feet
const WING_SIZE := Vector3(0.55, 0.03, 0.18)  # m spread
const WING_FOLDED := 0.45  # of the spread, on the ground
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
	_parts.append(_part(SphereMesh.new(), BODY_COLOR))
	_parts.append(_part(SphereMesh.new(), HEAD_COLOR))
	_parts.append(_part(BoxMesh.new(), WING_COLOR))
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
		_parts[0].set_instance_transform(
			i, up * Transform3D(Basis.from_scale(BODY_SIZE), Vector3(0.0, BODY_AT, 0.0))
		)
		_parts[1].set_instance_transform(i, up * Transform3D(Basis.from_scale(HEAD_SIZE), HEAD_AT))
		var spread := WING_FOLDED
		if f.airborne(i):
			spread = lerpf(0.6, 1.0, 0.5 + 0.5 * sin(TAU * FLAP_RATE * _clock + i))
		var wing := Basis.from_scale(Vector3(WING_SIZE.x * spread, WING_SIZE.y, WING_SIZE.z))
		_parts[2].set_instance_transform(
			i, up * Transform3D(wing, Vector3(0.0, BODY_AT + 0.04, 0.0))
		)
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


func _part(mesh: PrimitiveMesh, color: Color) -> MultiMesh:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mesh.material = mat
	if mesh is SphereMesh:
		var s: SphereMesh = mesh
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = 10
		s.rings = 6
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = PigeonSim.BIRDS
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
