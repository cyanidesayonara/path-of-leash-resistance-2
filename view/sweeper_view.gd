class_name SweeperView
extends Node3D
## La Neteja drawn from SweeperSim (docs/specs/chases.md): the machine, its
## brushes going round and its eyes on whoever is last; the street it has
## wetted; the spray it throws, and the wake off a human who slides; the bins
## and bags it scatters and the scooters that stop it. Reads the sim, never
## writes it.

const WET := preload("res://view/shaders/wet_street.gdshader")
const WIDE := 3.7  # m to each side the street is wet
const LAID := 0.022  # m over the stone
const DROPS := 300
const GRAVITY := 9.0  # m/s^2
const JETS := 130.0  # drops a second
const WAKE := 34.0  # drops a second for each m/s
const PEELS := 14  # bits from a burst bag
const FLY := 1.5  # s a thing the brushes throw is in the air
const TIP := 0.32  # s a bin takes to go over
const CREAM := Color("#f3ead8")
const WATER := Color("#cfe6ee")
const FOAM := Color("#ffffff")
const LAMP_ON := Color("#fff2b8")
const LAMP_RED := Color("#ff5a3c")
const BEACON := Color("#ff9a2a")
const SMOKE := Color("#8d9097")
const LITTER: Array[Color] = [
	Color("#f0b429"), Color("#d6402c"), Color("#3f9a5a"), Color("#e9e4da"), Color("#8a5a34")
]
const CALLS: Dictionary[int, String] = {
	SweeperSim.State.JAM: "GRRRNK!",
}
const CALL_UP := Vector3(0.0, 3.1, 0.0)  # of the machine, as SPARK_AT is
const PUPIL := 0.11
const SPARK_AT := Vector3(0.0, 0.25, 2.0)

var _world: SimWorld
var _sim: SweeperSim
var _machine: Node3D
var _shell: Node3D
var _discs: Array[Node3D] = []
var _tash: Node3D
var _wheels: Array[Node3D] = []
var _pupils: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _lamps: StandardMaterial3D
var _beacon: StandardMaterial3D
var _call: Label3D
var _wet: ShaderMaterial
var _junk: Array[Node3D] = []
var _fates := PackedByteArray()
var _since := PackedFloat32Array()  # s since each met its fate
var _hires: Array[Node3D] = []
var _freed := PackedFloat32Array()
var _drops: MultiMesh
var _at := PackedVector3Array()
var _vel := PackedVector3Array()
var _left := PackedFloat32Array()
var _next := 0
var _owed := 0.0
var _wake := PackedFloat32Array()
var _soapy := PackedFloat32Array()
var _sweeps := 0
var _time := 0.0
var _rolled := 0.0
var _pos := Vector3.ZERO
var _turn := Vector3.BACK
var _reach := 0.0
var _rng := RandomNumberGenerator.new()
var _was := SweeperSim.State.START
var _floor := 0.0


func bind(world: SimWorld) -> void:
	_world = world
	_sim = world.boss as SweeperSim
	_rng.seed = 11
	_floor = world.humans[0].position.y
	_build_machine()
	_build_street()
	_build_junk()
	_build_drops()
	_wake.resize(world.humans.size())
	_soapy.resize(world.humans.size())
	_pos = _sim.pos
	_turn = _sim.facing
	_draw(0.0)


func _process(delta: float) -> void:
	if _sim != null:
		_draw(delta)


func _draw(dt: float) -> void:
	_time += dt
	var soon := 1.0 - exp(-22.0 * dt)
	_pos = _pos.lerp(_sim.pos + _sim.facing * _sim.speed / 22.0, soon)
	_turn = _turn.lerp(_sim.facing, 1.0 - exp(-10.0 * dt)).normalized()
	_draw_machine(dt)
	_draw_street(dt)
	_draw_junk(dt)
	_spray(dt)
	_draw_drops(dt)


func _draw_machine(dt: float) -> void:
	var jam := _sim.state == SweeperSim.State.JAM
	var choke := _sim.choke > 0.0
	var on := _pos
	on.y = Collide.floor_near(_world.solid_grid, on + Vector3.UP * 0.15, _floor)
	_machine.position = on
	_machine.basis = Basis.looking_at(-_turn, Vector3.UP).scaled(Vector3.ONE * Sweeper.BIG)
	var shake := 0.012 + 0.05 * float(jam) + 0.035 * float(choke)
	shake += 0.03 * _sim.warning()
	_shell.position = Vector3(
		sin(_time * 47.0) * shake, absf(sin(_time * 31.0)) * shake, sin(_time * 39.0) * shake * 0.5
	)
	# it leans into its brushes, and back on its heels when they stick
	var lean := 0.05 * _sim.speed / 5.0 - 0.09 * float(jam) - 0.06 * float(choke)
	_shell.rotation.x = lerpf(_shell.rotation.x, lean, 1.0 - exp(-6.0 * dt))
	_shell.rotation.z = sin(_time * 5.3) * 0.02 * _sim.speed / 5.0
	_rolled += _sim.speed * dt
	for w in _wheels:
		w.rotation.x = _rolled / (Sweeper.WHEEL * Sweeper.BIG)
	var spin := 0.0 if jam else (3.0 if choke else 11.0)
	_discs[0].rotation.y += spin * dt
	_discs[1].rotation.y -= spin * dt
	_tash.position.y = Sweeper.TASH.y + sin(_time * 26.0) * 0.018
	_tash.rotation.z = sin(_time * 17.0) * 0.05
	_look()
	var lit := 0.5 + 0.5 * sin(_time * 9.0)
	_beacon.albedo_color = BEACON.darkened(0.5 * (1.0 - lit))
	_beacon.emission_energy_multiplier = 0.3 + 2.6 * lit
	var cross := jam or choke
	_lamps.albedo_color = LAMP_RED if cross else LAMP_ON
	_lamps.emission = _lamps.albedo_color
	if _sim.state != _was:
		_was = _sim.state
		_call.text = CALLS.get(_sim.state, "")
	_call.visible = jam and _sim.timer < 1.6
	_call.position = CALL_UP + Vector3.UP * minf(_sim.timer, 1.0) * 0.3


## Its eyes: on whoever is last, lids down in a scowl, wide when it is stuck.
func _look() -> void:
	var prey := _world.humans[_sim.prey].position + Vector3.UP * 1.2
	for k in 2:
		var eye: Node3D = _pupils[k].get_parent()
		var to := (eye.to_local(prey) if eye.is_inside_tree() else Vector3.BACK).normalized()
		var off := Vector2(to.x, to.y).limit_length(0.6) * 0.17
		_pupils[k].position = Vector3(off.x, off.y, 0.07)
		var side := -1.0 if k == 0 else 1.0
		var stuck := _sim.state == SweeperSim.State.JAM or _sim.choke > 0.0
		var down := 0.05 if stuck else 0.155
		_lids[k].position = Vector3(0.0, 0.3 - down, 0.05)
		_lids[k].rotation.z = side * (-0.25 if stuck else 0.38)


func _draw_street(dt: float) -> void:
	var goes := _sim.state == SweeperSim.State.SWEEP
	_reach = lerpf(_reach, SweeperSim.WET if goes else 0.0, 1.0 - exp(-(3.0 if goes else 0.8) * dt))
	_wet.set_shader_parameter("nose", _sim.nose())
	_wet.set_shader_parameter("reach", _reach)


func _draw_junk(dt: float) -> void:
	for j in _junk.size():
		var node := _junk[j]
		var bin := _sim.kinds[j] == SweeperSim.Junk.BIN
		if _sim.fates[j] != _fates[j]:
			if _sim.fates[j] == SweeperSim.Fate.GONE:
				_burst(node.position + Vector3.UP * 0.4, _sim.sent[j], bin)
			_fates[j] = _sim.fates[j]
			_since[j] = 0.0
		if _fates[j] == SweeperSim.Fate.UP or _since[j] > FLY + 1.0:
			continue
		_since[j] += dt
		var way := _sim.sent[j]
		var flat := Vector3(way.x, 0.0, way.z)
		var axis := Vector3.UP.cross(flat.normalized() if flat.length() > 0.1 else Vector3.BACK)
		var t := _since[j]
		if _fates[j] == SweeperSim.Fate.DOWN:
			var f := minf(t / TIP, 1.0)
			var bounce := sin(clampf((t - TIP) / 0.25, 0.0, 1.0) * PI) * 0.14
			node.basis = Basis(axis, f * f * PI * 0.47 - bounce) * _stood(j)
			node.position = _sim.junk[j] + flat * f * 0.16 + Vector3.UP * 0.18 * f
		elif not bin and way.length() < 3.0:
			node.visible = false  # burst under a pair of shoes
		else:
			var f := minf(t, FLY)
			var high := maxf(0.0, 4.6 * f - 0.5 * GRAVITY * f * f)
			node.position = _sim.junk[j] + flat * minf(f, 1.0) * 0.8 + Vector3.UP * (high + 0.2)
			node.basis = Basis(axis, minf(f, 1.05) * 7.5) * _stood(j)
	for n in _hires.size():
		if _sim.wear <= n or (_sim.wear == n + 1 and _sim.state == SweeperSim.State.JAM):
			if _sim.wear == n + 1:
				_hires[n].rotation.y += sin(_time * 40.0) * 0.05
			continue
		_freed[n] += dt
		var f := minf(_freed[n], FLY)
		var d := _sim.track.dir(_sim.jam_at(n))
		var p := _sim.track.at(_sim.jam_at(n)) + ChaseTrack.aside(d) * f * 3.2
		_hires[n].position = p + Vector3.UP * maxf(0.0, 5.0 * f - 0.5 * GRAVITY * f * f)
		_hires[n].rotation.x = minf(f, 1.1) * 5.7


func _stood(j: int) -> Basis:
	return Basis(Vector3.UP, float(hash(j * 7 + 3) % 628) * 0.01)


func _spray(dt: float) -> void:
	if dt <= 0.0:
		return
	var side := ChaseTrack.aside(_turn)
	if _sim.state == SweeperSim.State.SWEEP:
		_owed += JETS * dt
		while _owed >= 1.0:
			_owed -= 1.0
			var s := -1.0 if _rng.randf() < 0.5 else 1.0
			var from := (
				_machine.position + (_turn * Sweeper.JET.z + side * s * Sweeper.JET.x) * Sweeper.BIG
			)
			var out := _turn * _rng.randf_range(4.0, 9.5) + side * s * _rng.randf_range(-0.6, 3.2)
			_throw(from + Vector3.UP * 0.6, out + Vector3.UP * _rng.randf_range(1.0, 3.4), WATER)
	elif _sim.state == SweeperSim.State.JAM:
		_owed += 26.0 * dt
		while _owed >= 1.0:
			_owed -= 1.0
			var from := (
				_machine.position + (_turn * SPARK_AT.z + Vector3.UP * SPARK_AT.y) * Sweeper.BIG
			)
			var out := side * _rng.randf_range(-4.0, 4.0) + _turn * _rng.randf_range(-1.0, 2.0)
			_throw(from, out + Vector3.UP * _rng.randf_range(2.0, 5.0), BEACON)
			if _rng.randf() < 0.4:
				from = _machine.to_global(Sweeper.PIPE)
				_throw(from, Vector3.UP * _rng.randf_range(3.0, 5.0), SMOKE)
	if _sim.sweeps > _sweeps:
		_sweeps = _sim.sweeps
		_soapy[_sim.prey] = 2.6
	for i in _world.humans.size():
		var h := _world.humans[i]
		var v := Vector3(h.velocity.x, 0.0, h.velocity.z)
		if _sim.slides(i) and v.length() > 1.2:
			_wake[i] += WAKE * v.length() * dt * 0.35
			while _wake[i] >= 1.0:
				_wake[i] -= 1.0
				var s := -1.0 if _rng.randf() < 0.5 else 1.0
				var over := ChaseTrack.aside(v.normalized()) * s
				var out := over * _rng.randf_range(0.8, 2.2) - v * _rng.randf_range(0.0, 0.25)
				_throw(
					h.position + over * 0.14, out + Vector3.UP * _rng.randf_range(0.8, 2.4), WATER
				)
		if _soapy[i] > 0.0:
			_soapy[i] -= dt
			var bob := Vector3(_rng.randf() - 0.5, _rng.randf() * 1.7, _rng.randf() - 0.5)
			_throw(h.position + bob, v * 0.5 + bob + Vector3.UP * 1.6, FOAM)


func _burst(at: Vector3, way: Vector3, bin: bool) -> void:
	for k in PEELS + (8 if bin else 0):
		var out := Vector3(_rng.randf() - 0.5, _rng.randf() * 1.4 + 0.4, _rng.randf() - 0.5) * 4.6
		_throw(at, out + way * 0.4, LITTER[k % LITTER.size()])


func _throw(at: Vector3, vel: Vector3, col: Color) -> void:
	_at[_next] = at
	_vel[_next] = vel
	_left[_next] = 1.1
	_drops.set_instance_color(_next, col)
	_next = (_next + 1) % DROPS


func _draw_drops(dt: float) -> void:
	for k in DROPS:
		if _left[k] <= 0.0:
			continue
		_left[k] -= dt
		_vel[k].y -= GRAVITY * dt
		_at[k] += _vel[k] * dt
		if _at[k].y < _floor + 0.03:
			_at[k].y = _floor + 0.03
			_vel[k] = Vector3.ZERO
			_left[k] = minf(_left[k], 0.18)
		var r := 0.0 if _left[k] <= 0.0 else clampf(_left[k] * 3.0, 0.25, 1.0)
		_drops.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * r), _at[k]))


func _build_machine() -> void:
	var cache: Dictionary[String, Material] = {}
	_machine = Node3D.new()
	add_child(_machine)
	_shell = Node3D.new()
	_machine.add_child(_shell)
	_mesh(_shell, Sweeper.body(cache))
	Sweeper.letters(_shell)
	var wheel := Sweeper.wheel(cache)
	for z in Sweeper.AXLES:
		for side: float in [-1.0, 1.0]:
			var w := _mesh(_machine, wheel)
			w.position = Vector3(side * Sweeper.WHEEL_X, Sweeper.WHEEL, z)
			_wheels.append(w)
	var disc := Sweeper.disc(cache)
	for side: float in [-1.0, 1.0]:
		var d := _mesh(_machine, disc)
		d.position = Sweeper.DISC * Vector3(side, 1.0, 1.0)
		_discs.append(d)
	_tash = _mesh(_shell, Sweeper.moustache(cache))
	_tash.position = Sweeper.TASH
	_lamps = _glow(LAMP_ON, 0.9)
	_beacon = _glow(BEACON, 1.0)
	var ink := SkinMesh.flat(Color("#1b1d24"), 0.3)
	var lid := SkinMesh.flat(Sweeper.LID, 0.5)
	for side: float in [-1.0, 1.0]:
		var eye := _mesh(_shell, Sweeper.eye(cache))
		eye.position = Sweeper.EYE * Vector3(side, 1.0, 1.0)
		_ball(eye, _lamps, Sweeper.EYE_R, Vector3(1.0, 1.0, 0.45))
		_pupils.append(_ball(eye, ink, PUPIL, Vector3(1.0, 1.0, 0.5)))
		var brow := BoxMesh.new()
		brow.size = Vector3(Sweeper.EYE_R * 2.5, 0.13, 0.2)  # coord-ok: a size
		var b := _mesh(eye, brow)
		b.material_override = lid
		_lids.append(b)
	var lamp := CylinderMesh.new()
	lamp.top_radius = 0.1
	lamp.bottom_radius = 0.13
	lamp.height = 0.18
	var top := _mesh(_shell, lamp)
	top.material_override = _beacon
	top.position = Sweeper.BEACON
	_call = Label3D.new()
	_call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_call.font_size = 96
	_call.pixel_size = 0.007
	_call.outline_size = 26
	_call.modulate = CREAM
	_call.outline_modulate = Color("#1b2440")
	_call.no_depth_test = true
	_call.visible = false
	_machine.add_child(_call)


## A ribbon the length of the way, which the shader wets.
func _build_street() -> void:
	_wet = ShaderMaterial.new()
	_wet.shader = WET
	_wet.set_shader_parameter("swept", SweeperSim.HALF / WIDE)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	var s := -SweeperSim.START_GAP
	while s < _sim.track.length + 6.0:
		var mid := _sim.track.rounded(s, SweeperSim.CORNER)
		var side := ChaseTrack.aside(_sim.track.heading(s, SweeperSim.CORNER))
		mid.y = Collide.floor_near(_world.solid_grid, mid + Vector3.UP * 0.15, _floor) + LAID
		for x: float in [-1.0, 1.0]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(s, x))
			st.add_vertex(mid + side * x * WIDE)
		if n > 0:
			var a := n * 2
			for k: int in [a - 2, a - 1, a, a - 1, a + 1, a]:
				st.add_index(k)
		n += 1
		s += 0.75
	var mi := _mesh(self, st.commit())
	mi.material_override = _wet
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_junk() -> void:
	var cache: Dictionary[String, Material] = {}
	var bins: Array[ArrayMesh] = []
	var sacks: Array[ArrayMesh] = []
	for k in Sweeper.LIDS.size():
		bins.append(Sweeper.bin(cache, k))
		sacks.append(Sweeper.sack(cache, k))
	for j in _sim.junk.size():
		var n := j * 3 % bins.size()
		var bin := _sim.kinds[j] == SweeperSim.Junk.BIN
		var node := _mesh(self, bins[n] if bin else sacks[n])
		node.position = _sim.junk[j]
		node.basis = _stood(j)
		node.visible = _sim.fates[j] != SweeperSim.Fate.GONE
		_junk.append(node)
	_fates = _sim.fates.duplicate()
	_since.resize(_junk.size())
	_since.fill(FLY + 2.0)
	var hire := Sweeper.scooter(cache)
	for n in SweeperSim.JAMS.size():
		var node := _mesh(self, hire)
		node.position = _sim.track.at(_sim.jam_at(n))
		var d := _sim.track.dir(_sim.jam_at(n))
		node.rotation.y = atan2(d.x, d.z) + 1.2
		_hires.append(node)
		_freed.append(FLY if _sim.wear > n + 1 else 0.0)


func _build_drops() -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	ball.radial_segments = 6
	ball.rings = 3
	var mat := SkinMesh.flat(Color.WHITE, 0.2)
	mat.vertex_color_use_as_albedo = true
	ball.material = mat
	_drops = MultiMesh.new()
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.use_colors = true
	_drops.mesh = ball
	_drops.instance_count = DROPS
	for k in DROPS:
		_drops.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), _pos))
	_at.resize(DROPS)
	_vel.resize(DROPS)
	_left.resize(DROPS)
	var mm := MultiMeshInstance3D.new()
	mm.multimesh = _drops
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mm.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(mm)


static func _mesh(on: Node3D, m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	on.add_child(mi)
	return mi


static func _ball(on: Node3D, mat: Material, r: float, squash: Vector3) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = 20
	m.rings = 10
	var mi := _mesh(on, m)
	mi.material_override = mat
	mi.scale = squash
	return mi


static func _glow(col: Color, energy: float) -> StandardMaterial3D:
	var m := SkinMesh.flat(col, 0.3)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = energy
	return m
