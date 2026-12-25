class_name BoarView
extends Node3D
## The boars drawn from BoarSim (docs/specs/collserola.md): the sow and her
## file of young, noses down where they root, her line on the ground as she
## makes up her mind, dust as she comes, stars when she has met a tree. Reads
## the sim, never writes it.

const HEARD := 42.0  # m
const LANE := 0.62  # m, half her line's width
const CHALK := Color("#ffd166")
const HOT := Color("#e5487a")
const DUST := Color("#b79c74")
const STAR := Color("#ffe08a")
const PUFFS := 26
const STARS := 4
const SETTLES := 5.0  # 1/s, how fast a pose turns into the next
const SCATTER := 1.1  # m the young run aside from a charge

var sow: BoarBody
var young: Array[BoarBody] = []
var _world: SimWorld
var _prev := Vector3.ZERO
var _was := BoarSim.Phase.ROAM
var _lane: MeshInstance3D
var _stars: Array[MeshInstance3D] = []
var _dust: CPUParticles3D
var _down := 0.0
var _cross := 0.0
var _at := 0.0
var _snort: AudioStreamPlayer3D
var _hooves: AudioStreamPlayer3D
var _squeal: AudioStreamPlayer3D
var _grunt: AudioStreamPlayer3D
var _grunt_at := 2.0


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	young.clear()
	_stars.clear()
	if world.boars == null:
		return
	_prev = world.boars.pos
	_was = world.boars.phase
	sow = BoarBody.new()
	sow.build(false)
	add_child(sow)
	for _k in BoarSim.YOUNG:
		var piglet := BoarBody.new()
		piglet.build(true)
		add_child(piglet)
		young.append(piglet)
	_lane = MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_lane.mesh = plane
	_lane.material_override = _paint(CHALK)
	_lane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_lane)
	for _k in STARS:
		var star := MeshInstance3D.new()
		var gem := PrismMesh.new()
		gem.size = Vector3(0.14, 0.14, 0.05)
		star.mesh = gem
		star.material_override = _paint(STAR)
		add_child(star)
		_stars.append(star)
	_dust = _puffs()
	add_child(_dust)
	_snort = _sound(BoarSynth.snort(), 0.0)
	_hooves = _sound(BoarSynth.hooves(), -2.0)
	_squeal = _sound(BoarSynth.squeal(), -1.0)
	_grunt = _sound(BoarSynth.grunt(), -9.0)
	draw(0.0)


func before_step() -> void:
	if _world != null and _world.boars != null:
		_prev = _world.boars.pos


func draw(alpha: float) -> void:
	if _world == null or _world.boars == null:
		return
	var sim := _world.boars
	var t := (_world.tick + alpha) * SimClock.DT
	var dt := clampf(t - _at, 0.0, 0.1)
	_at = t
	if sim.phase != _was:
		_changed(sim.phase)
	_was = sim.phase
	var snorting := sim.phase == BoarSim.Phase.SNORT
	var charging := sim.phase == BoarSim.Phase.CHARGE
	_down = move_toward(_down, 1.0 if sim.rooting() else 0.25, dt * SETTLES * 0.4)
	_cross = move_toward(_cross, 1.0 if snorting or charging else 0.0, dt * SETTLES)
	var at := _prev.lerp(sim.pos, alpha)
	var pace := _prev.distance_to(sim.pos) / SimClock.DT
	sow.transform = Transform3D(Basis.looking_at(sim.facing), at)
	sow.pose(t, pace, _down * (1.0 - _cross), _cross)
	if charging:
		sow.position.y += 0.07 * absf(sin(t * 15.0))
	elif sim.phase == BoarSim.Phase.DAZED:  # sat down, seeing stars
		sow.rotate_object_local(Vector3.RIGHT, 0.32)
		sow.position.y -= 0.06
		sow.head.rotation.z = 0.25 * sin(t * 5.0)
	_file(sim, t, pace, alpha)
	_line(sim, t)
	for k in _stars.size():
		var a := t * 4.0 + TAU * k / STARS
		_stars[k].visible = sim.phase == BoarSim.Phase.DAZED
		_stars[k].position = at + Vector3(cos(a) * 0.4, 1.15 + 0.05 * sin(a * 2.0), sin(a) * 0.4)
		_stars[k].rotation = Vector3(0.0, a * 2.0, 0.0)
	_dust.emitting = charging or sim.phase == BoarSim.Phase.FLEE
	_dust.position = at + Vector3.UP * 0.1
	for p: AudioStreamPlayer3D in [_snort, _hooves, _squeal, _grunt]:
		p.position = at + Vector3.UP * 0.6
	if sim.phase == BoarSim.Phase.ROAM and t > _grunt_at:
		_grunt_at = t + 2.6 + 2.2 * absf(sin(t))
		_play(_grunt)


## The young keep their file, and stand aside when mother means it.
func _file(sim: BoarSim, t: float, pace: float, alpha: float) -> void:
	var on := alpha * SimClock.DT * (BoarSim.WALK if pace > 0.1 else 0.0)
	var going := sim.phase in [BoarSim.Phase.ROAM, BoarSim.Phase.FLEE]
	for k in young.size():
		var s := sim.along - BoarSim.FILE * (k + 1) + (on if going else 0.0)
		var f := sim.young_facing(k)
		var side := Vector3(-f.z, 0.0, f.x) * (0.14 * sin(k * 2.0 + t * 1.3) + 0.08)
		side += side.normalized() * SCATTER * _cross * (1.0 if k % 2 == 0 else -1.0)
		young[k].transform = Transform3D(
			Basis.looking_at(f).scaled(Vector3.ONE * BoarBody.YOUNG_SIZE), sim.at(s) + side
		)
		var trot := pace if going else 0.0
		young[k].pose(t + k * 0.37, trot, _down * absf(sin(t * 0.9 + k * 1.7)), _cross * 0.6)
		young[k].position.y += 0.03 * absf(sin(t * 9.0 + k)) * clampf(trot, 0.0, 1.0)


func _line(sim: BoarSim, t: float) -> void:
	_lane.visible = sim.phase == BoarSim.Phase.SNORT
	if not _lane.visible:
		return
	var way := sim.line()
	var long := way.length() * smoothstep(0.0, 0.5, sim.share())
	if long < 0.1:
		_lane.visible = false
		return
	var on := Basis.looking_at(way.normalized())
	var mid := sim.pos + way.normalized() * (long * 0.5 + 0.5) + Vector3.UP * 0.05
	_lane.transform = Transform3D(on.scaled_local(Vector3(LANE * 2.0, 1.0, long)), mid)
	var m: StandardMaterial3D = _lane.material_override
	m.albedo_color = CHALK.lerp(HOT, sim.share())
	m.albedo_color.a = 0.34 + 0.2 * sin(t * TAU * lerpf(2.0, 6.0, sim.share()))


func _changed(to: BoarSim.Phase) -> void:
	match to:
		BoarSim.Phase.SNORT:
			_play(_snort)
		BoarSim.Phase.CHARGE:
			_play(_hooves)
		BoarSim.Phase.DAZED, BoarSim.Phase.FLEE:
			_play(_squeal)


static func _play(p: AudioStreamPlayer3D) -> void:
	if p.is_inside_tree():
		p.play()


static func _paint(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	return m


static func _puffs() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.13
	ball.height = 0.2
	ball.radial_segments = 6
	ball.rings = 3
	ball.material = SkinMesh.flat(DUST)
	p.mesh = ball
	p.amount = PUFFS
	p.lifetime = 0.7
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.4
	p.gravity = Vector3.DOWN * 1.5
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.1
	p.emitting = false
	return p


func _sound(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 8.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	add_child(p)
	return p
