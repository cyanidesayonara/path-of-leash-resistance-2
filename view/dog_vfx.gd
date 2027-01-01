class_name DogVfx
extends Node3D
## Tactile gameplay VFX (1 pooled MultiMesh draw call): sprint/brake dust puffs,
## sniff/mark/dig bursts, lamppost bonk/fall impact sparks, and petanca/rosette
## pops. Pure view-layer observer: reads SimWorld and never writes it.

const POOL_SIZE := 96
const SPRINT_SPEED := 4.2  # m/s threshold for paw dust puffs
const PUFF_INTERVAL := 0.14  # s between sprint dust puffs
const GRAVITY := 7.5  # m/s^2
const DUST_COLOR := Color("#e5d4b7")
const SNIFF_COLOR := Color("#7ee8d8")
const MARK_COLOR := Color("#ffd052")
const DIG_COLOR := Color("#7a5233")
const SAND_COLOR := Color("#dcbf8a")
const BONK_COLOR := Color("#ffb020")
const FALL_COLOR := Color("#e5484d")
const WOOF_COLOR := Color("#fff1d6")
const ROSETTE_COLOR := Color("#ff5cc8")

var active_count := 0
var _world: SimWorld
var _mm: MultiMesh
var _pos: PackedVector3Array = []
var _vel: PackedVector3Array = []
var _life: PackedFloat32Array = []
var _max_life: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _col: PackedColorArray = []
var _grav: PackedFloat32Array = []
var _next := 0
var _rng := RandomNumberGenerator.new()
var _puff_cd: PackedFloat32Array = []
var _planted_was: PackedByteArray = []
var _up_was: PackedByteArray = []
var _bumps_was: PackedInt32Array = []
var _falls_was: PackedInt32Array = []
var _sniffs_was := 0
var _marks_was := 0
var _digs_was := 0
var _boops_was := 0
var _woofs_was: PackedInt32Array = []
var _rosettes_was := 0


func bind(world: SimWorld) -> void:
	_world = world
	_rng.seed = 20261214
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.instance_count = POOL_SIZE
	var sp := SphereMesh.new()
	sp.radius = 0.5
	sp.height = 1.0
	sp.radial_segments = 6
	sp.rings = 4
	_mm.mesh = sp
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_pos.resize(POOL_SIZE)
	_vel.resize(POOL_SIZE)
	_life.resize(POOL_SIZE)
	_max_life.resize(POOL_SIZE)
	_size.resize(POOL_SIZE)
	_col.resize(POOL_SIZE)
	_grav.resize(POOL_SIZE)
	for i in POOL_SIZE:
		_life[i] = 0.0
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_puff_cd.resize(world.dogs.size())
	_planted_was.resize(world.dogs.size())
	_up_was.resize(world.dogs.size())
	for d in world.dogs:
		_woofs_was.append(d.woofs)
	_bumps_was.resize(world.autopilots.size())
	_falls_was.resize(world.autopilots.size())
	for i in world.autopilots.size():
		_bumps_was[i] = world.autopilots[i].bumps
		_falls_was[i] = world.autopilots[i].falls
	if world.business != null:
		_sniffs_was = world.business.sniffs
		_marks_was = world.business.marks
		_digs_was = world.business.digs
	_boops_was = world.petanca.boops if world.petanca != null else 0
	_rosettes_was = world.gegant.rosettes if world.gegant != null else 0


func update(dt: float) -> void:
	if _world == null:
		return
	_watch_events(dt)
	var alive := 0
	for i in POOL_SIZE:
		if _life[i] <= 0.0:
			continue
		_life[i] -= dt
		if _life[i] <= 0.0:
			_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		alive += 1
		_vel[i].y -= _grav[i] * dt
		_pos[i] += _vel[i] * dt
		var frac := _life[i] / maxf(_max_life[i], 0.01)
		var sc := _size[i] * sin(PI * (1.0 - 0.85 * frac))  # swells, then shrinks to nothing
		_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), _pos[i]))
	active_count = alive


## Emits `count` particles from `origin` with outward speed, upward lift and color.
func burst(
	origin: Vector3,
	count: int,
	col: Color,
	speed: float,
	lift: float,
	rad: float,
	ttl: float,
	grav := GRAVITY
) -> void:
	for _k in count:
		var idx := _next % POOL_SIZE
		_next += 1
		var ang := _rng.randf_range(0.0, TAU)
		var spd := _rng.randf_range(speed * 0.4, speed)
		_pos[idx] = origin + Vector3(_rng.randf_range(-0.1, 0.1), 0.05, _rng.randf_range(-0.1, 0.1))
		_vel[idx] = Vector3(cos(ang) * spd, _rng.randf_range(lift * 0.6, lift), sin(ang) * spd)
		_life[idx] = ttl
		_max_life[idx] = ttl
		_size[idx] = rad * _rng.randf_range(0.75, 1.25)
		_col[idx] = col
		_grav[idx] = grav
		_mm.set_instance_color(idx, col)


## Dirt from a dog digging at `from`, out behind her along `back` as far as
## it lands in the sim (Digging.THROW).
func spray(from: Vector3, back: Vector3) -> void:
	var flat := Vector3(back.x, 0.0, back.z).normalized()
	for k in 20:
		burst(from + flat * 0.25, 1, DIG_COLOR if k % 3 == 0 else SAND_COLOR, 0.4, 4.3, 0.085, 0.95)
		var idx := (_next - 1) % POOL_SIZE
		var side := Vector3(-flat.z, 0.0, flat.x) * _rng.randf_range(-0.55, 0.55)
		_vel[idx] += (flat + side) * _rng.randf_range(1.2, Digging.THROW * 1.3)


## A bark going out: a ring of puffs, low and fast.
func ring(from: Vector3, col: Color) -> void:
	const PUFFS := 18
	for k in PUFFS:
		burst(from, 1, col, 0.1, 0.5, 0.13, 0.45, 0.0)
		var a := TAU * k / PUFFS
		_vel[(_next - 1) % POOL_SIZE] = Vector3(cos(a), 0.0, sin(a)) * 7.0


func _watch_events(dt: float) -> void:
	for i in _world.dogs.size():
		var d := _world.dogs[i]
		_puff_cd[i] = maxf(0.0, _puff_cd[i] - dt)
		var spd := Vector2(d.velocity.x, d.velocity.z).length()
		# a skid (DogSim.SKID) throws up as much as a sprint
		var kicks := spd > 1.5 if d.planted else spd >= SPRINT_SPEED and d.air_left <= 0.0
		if kicks and _puff_cd[i] <= 0.0 and d.water <= 0.0:
			burst(d.position + Vector3.UP * 0.08, 2, DUST_COLOR, 0.8, 0.9, 0.16, 0.38, 1.5)
			_puff_cd[i] = PUFF_INTERVAL
		var pl := 1 if d.planted else 0
		if pl == 1 and _planted_was[i] == 0 and spd > 1.5:
			burst(d.position + Vector3.UP * 0.1, 5, DUST_COLOR, 1.4, 1.1, 0.2, 0.42, 2.0)
		_planted_was[i] = pl
		var up := 1 if d.air_left > 0.0 else 0
		if up != _up_was[i]:  # off the ground, and back on it
			var at := Vector3(d.position.x, d.air_floor + 0.1, d.position.z)
			burst(at, 6, DUST_COLOR, 1.5, 1.0, 0.2, 0.42, 2.0)
		_up_was[i] = up
		if d.woofs != _woofs_was[i]:
			_woofs_was[i] = d.woofs
			ring(d.position + d.facing * 0.4 + Vector3.UP * 0.3, WOOF_COLOR)
	for i in _world.autopilots.size():
		var ap := _world.autopilots[i]
		var hpos := _world.humans[i].position + Vector3.UP * 1.5
		if ap.bumps > _bumps_was[i]:
			burst(hpos, 8, BONK_COLOR, 2.6, 2.4, 0.16, 0.55)
			_bumps_was[i] = ap.bumps
		if ap.falls > _falls_was[i]:
			burst(hpos, 12, FALL_COLOR, 3.2, 2.8, 0.18, 0.7)
			_falls_was[i] = ap.falls
	if _world.business != null and not _world.dogs.is_empty():
		var dpos := _world.dogs[0].position + Vector3.UP * 0.35
		if _world.business.sniffs > _sniffs_was:
			burst(dpos, 7, SNIFF_COLOR, 1.2, 1.8, 0.14, 0.55, 0.6)
			_sniffs_was = _world.business.sniffs
		if _world.business.marks > _marks_was:
			burst(dpos, 7, MARK_COLOR, 1.3, 1.9, 0.14, 0.55, 0.8)
			_marks_was = _world.business.marks
		if _world.business.digs > _digs_was:
			burst(dpos, 10, DIG_COLOR, 2.4, 3.2, 0.17, 0.6)
			_digs_was = _world.business.digs
	if _world.petanca != null and _world.petanca.boops > _boops_was:
		burst(_world.petanca.boule + Vector3.UP * 0.1, 8, BONK_COLOR, 2.5, 2.2, 0.15, 0.45)
		_boops_was = _world.petanca.boops
	if _world.gegant != null and _world.gegant.rosettes > _rosettes_was:
		burst(_world.gegant.pos + Vector3.UP * 0.5, 10, ROSETTE_COLOR, 2.6, 3.0, 0.18, 0.65, 1.5)
		_rosettes_was = _world.gegant.rosettes
