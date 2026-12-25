class_name KiteView
extends Node3D
## The stunt kite drawn from KiteSim (docs/specs/kite.md): a red and yellow
## sail that leans into its turns and shivers when the breeze drops, two tails
## of bows, two lines to its flyer's hands, the ring on the sand where it will
## come down, his shout, its rush and its flutter. Reads the sim, never writes
## it.

const SPAN := 1.15  # m, half its wings
const NOSE := 0.75  # m ahead of its middle
const BACK := 0.55  # m behind it
const BOWS := 9  # a tail
const BOW_GAP := 0.22  # m
const LINE := 0.011  # m
const EIGHT := Vector2(2.6, 1.3)  # m, the lazy figure it flies
const EIGHT_TIME := 5.0  # s
const HEARD := 55.0  # m
const CALL := "Que baixa!"
const SAVED := "Ben agafat!"
const UP_AGAIN := "Ep! Amunt!"
const SAID := 1.8  # s
const RED := Color("#d8372f")
const YELLOW := Color("#f6c62d")
const SPAR := Color("#2b2b30")
const THREAD := Color("#f4f1e8")
const CHALK := Color("#ffd166")
const HOT := Color("#e5487a")
const INK := Color("#26282c")

var sail: MeshInstance3D
var _world: SimWorld
var _bows: MultiMesh
var _lines: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _call: Label3D
var _rush: AudioStreamPlayer3D
var _flap: AudioStreamPlayer3D
var _was := KiteSim.Phase.FLY
var _prev := Vector3.ZERO
var _way := Vector3.FORWARD
var _hands: Array[Vector3] = []
var _said := -INF  # s, when he last shouted
var _now := 0.0  # s


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_lines.clear()
	_hands.clear()
	_said = -INF
	if world.kite == null:
		return
	var sim := world.kite
	_prev = sim.pos
	_was = sim.phase
	for s in world.solids:
		if s.kind.id == KiteFlyer.KIND:
			for h in KiteFlyer.HANDS:
				_hands.append(
					Vector3(s.center.x, s.bottom(), s.center.z) + h.rotated(Vector3.UP, s.yaw)
				)
	sail = MeshInstance3D.new()
	sail.mesh = _sail_mesh()
	add_child(sail)
	_bows = MultiMesh.new()
	_bows.transform_format = MultiMesh.TRANSFORM_3D
	_bows.use_colors = true
	_bows.mesh = _bow_mesh()
	_bows.instance_count = BOWS * 2
	var tails := MultiMeshInstance3D.new()
	tails.multimesh = _bows
	tails.custom_aabb = AABB(sim.home - Vector3.ONE * 30.0, Vector3.ONE * 60.0)
	add_child(tails)
	for k in _hands.size():
		var line := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.top_radius = LINE
		tube.bottom_radius = LINE
		tube.height = 1.0
		tube.radial_segments = 4
		tube.rings = 0
		line.mesh = tube
		line.material_override = _paint(THREAD, true)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(line)
		_lines.append(line)
	_ring = MeshInstance3D.new()
	_ring.mesh = _ring_mesh()
	_ring.material_override = _paint(CHALK, true)
	_ring.position = sim.land + Vector3.UP * 0.02
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_call = Label3D.new()
	_call.font_size = 64
	_call.pixel_size = 0.016
	_call.outline_size = 16
	_call.modulate = Color("#fff7e6")
	_call.outline_modulate = INK
	_call.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_call.position = sim.flyer + Vector3.UP * 2.5
	add_child(_call)
	_rush = _sound(KiteSynth.rush(KiteSim.DIVE_TIME + 0.3), 0.0)
	_flap = _sound(KiteSynth.flap(KiteSim.STALL_TIME), -3.0)
	draw(0.0)


func before_step() -> void:
	if _world != null and _world.kite != null:
		_prev = _world.kite.pos


func draw(alpha: float) -> void:
	if _world == null or _world.kite == null:
		return
	var sim := _world.kite
	var t := (_world.tick + alpha) * SimClock.DT
	_now = t
	var phase := sim.phase
	if phase != _was:
		_changed(sim, phase)
	_was = phase
	var at := _prev.lerp(sim.pos, alpha) + _eight(sim, t)
	var ground := sim.land.y + 0.06
	at.y = maxf(at.y, ground)
	_aim(sim, at, t)
	for k in _lines.size():
		var tip := sail.transform * Vector3(SPAN * 0.45 * (-1.0 if k == 0 else 1.0), 0.0, 0.05)
		_stretch(_lines[k], _hands[k], tip)
	_draw_tails(sim, t, ground)
	_ring.visible = phase == KiteSim.Phase.STALL or phase == KiteSim.Phase.DIVE
	if _ring.visible:
		var hot := 1.0 if phase == KiteSim.Phase.DIVE else sim.share()
		var m: StandardMaterial3D = _ring.material_override
		m.albedo_color = CHALK.lerp(HOT, hot)
		m.albedo_color.a = 0.65 + 0.35 * sin(t * TAU * lerpf(2.0, 5.0, hot))
	_call.visible = t - _said < SAID


func _changed(sim: KiteSim, phase: KiteSim.Phase) -> void:
	if phase == KiteSim.Phase.STALL:
		_say(CALL)
	elif phase == KiteSim.Phase.PINNED:
		_say(SAVED)
	elif phase == KiteSim.Phase.CLIMB and _was in [KiteSim.Phase.STALL, KiteSim.Phase.DIVE]:
		_say(UP_AGAIN)
	if not is_inside_tree():
		return
	_rush.position = sim.pos
	if phase == KiteSim.Phase.STALL:
		_flap.play()
	elif phase == KiteSim.Phase.DIVE:
		_rush.play()


func _say(text: String) -> void:
	_call.text = text
	_said = _now


## The lazy figure of eight it flies on the wind, gone as it stalls.
static func _eight(sim: KiteSim, t: float) -> Vector3:
	var much := 0.0
	match sim.phase:
		KiteSim.Phase.FLY:
			much = smoothstep(0.0, 0.2, sim.share())
		KiteSim.Phase.STALL:
			much = 1.0 - smoothstep(0.0, 0.5, sim.share())
	var a := t * TAU / EIGHT_TIME
	return Vector3(sin(a) * EIGHT.x, sin(a * 2.0) * EIGHT.y, cos(a) * 0.6) * much


## Nose where it is going, belly to the lines; flat on the sand when down.
func _aim(sim: KiteSim, at: Vector3, t: float) -> void:
	var gone := at - sail.position
	if gone.length() > 0.004 and gone.length() < 3.0:
		_way = _way.lerp(gone.normalized(), 0.18).normalized()
	var to_him := (sim.flyer + Vector3.UP * 1.2 - at).normalized()
	var nose := _way
	var up := -to_him
	match sim.phase:
		KiteSim.Phase.SKID:
			nose = Vector3(to_him.x, 0.0, to_him.z).normalized()
			up = Vector3.UP + nose.cross(Vector3.UP) * 0.35 * sin(t * 21.0)
		KiteSim.Phase.PINNED:
			nose = Vector3(to_him.x, 0.0, to_him.z).normalized()
			up = Vector3.UP + nose.cross(Vector3.UP) * 0.12 * sin(t * 30.0)
		KiteSim.Phase.STALL:
			nose = (Vector3.UP + nose * 0.3).normalized()
			up += nose.cross(up) * 0.5 * sin(t * 34.0)
		KiteSim.Phase.FLY:
			nose = (nose + Vector3.UP * 0.8).normalized()
	var side := nose.cross(up)
	if side.length() < 0.05:
		side = nose.cross(Vector3.RIGHT)
	side = side.normalized()
	sail.transform = Transform3D(Basis(side, side.cross(nose).normalized(), -nose), at)


func _draw_tails(sim: KiteSim, t: float, ground: float) -> void:
	var back := sail.basis.z
	var down := sim.phase == KiteSim.Phase.SKID or sim.phase == KiteSim.Phase.PINNED
	for k in _bows.instance_count:
		var which := k % 2
		@warning_ignore("integer_division")
		var n := k / 2 + 1
		var from := sail.transform * Vector3(SPAN * (0.5 if which == 0 else -0.5), 0.0, BACK)
		var sway := sin(t * 7.0 - n * 0.7 + which * 1.9) * 0.05 * n
		var p := from + back * (n * BOW_GAP) + sail.basis.x * sway + Vector3.DOWN * (0.012 * n * n)
		if down:
			p.y = ground + 0.02 + 0.03 * absf(sin(t * 9.0 + n))
		p.y = maxf(p.y, ground)
		var turn := Basis(Vector3.UP, t * 2.0 + n) if not down else Basis(Vector3.UP, n * 1.3)
		_bows.set_instance_transform(k, Transform3D(turn, p))
		_bows.set_instance_color(k, RED if n % 2 == 0 else YELLOW)


static func _stretch(line: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var y := b - a
	var x := y.cross(Vector3.RIGHT if absf(y.normalized().x) < 0.9 else Vector3.UP).normalized()
	line.transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + b) * 0.5)


## A swept wing of four panels, red and yellow by turns, on dark spars.
static func _sail_mesh() -> ArrayMesh:
	var cloth := SurfaceTool.new()
	cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nose := Vector3(0.0, 0.0, -NOSE)
	var panels := 4
	for side: float in [-1.0, 1.0]:
		for k in panels:
			var a := float(k) / panels
			var b := float(k + 1) / panels
			var tail_a := _trailing(a, side)
			var tail_b := _trailing(b, side)
			var lead_a := nose.lerp(_wing(side), a)
			var lead_b := nose.lerp(_wing(side), b)
			cloth.set_color(YELLOW if k % 2 == 0 else RED)
			for p: Vector3 in [lead_a, lead_b, tail_b, lead_a, tail_b, tail_a]:
				cloth.set_normal(Vector3.UP)
				cloth.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.6
	m.emission_enabled = true
	m.emission = Color("#5a2a14")
	m.emission_energy_multiplier = 0.35  # sun through nylon
	cloth.set_material(m)
	var mesh := cloth.commit()
	var t := ToyMesh.new()
	var dark := StandardMaterial3D.new()
	dark.albedo_color = SPAR
	for side: float in [-1.0, 1.0]:
		t.tube(dark, PackedVector3Array([nose, _wing(side)]), 0.016, 5)
	t.tube(dark, PackedVector3Array([nose, _trailing(0.0, 1.0)]), 0.014, 5)
	t.tube(dark, PackedVector3Array([_wing(-1.0) * 0.62, _wing(1.0) * 0.62]), 0.012, 5)
	var spars := t.mesh()
	for k in spars.get_surface_count():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, spars.surface_get_arrays(k))
		mesh.surface_set_material(mesh.get_surface_count() - 1, spars.surface_get_material(k))
	return mesh


static func _wing(side: float) -> Vector3:
	return Vector3(side * SPAN, 0.08, BACK * 0.75)


## Its trailing edge, scooped between the keel and the wing tip.
static func _trailing(f: float, side: float) -> Vector3:
	var scoop := sin(f * PI) * 0.16
	return Vector3(side * SPAN * f, 0.08 * f, lerpf(BACK * 0.55, BACK * 0.75, f) - scoop)


static func _bow_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for side: float in [-1.0, 1.0]:
		for p: Vector3 in [
			Vector3.ZERO, Vector3(side * 0.12, 0.05, 0.0), Vector3(side * 0.12, -0.05, 0.0)
		]:
			st.add_vertex(p)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	return st.commit()


## The ground it takes: a chalk ring as wide as its wings.
static func _ring_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var far := KiteSim.REACH + HumanSim.RADIUS
	for k in 40:
		if k % 5 == 4:
			continue
		var a := Vector3(cos(TAU * k / 40.0), 0.0, sin(TAU * k / 40.0))
		var b := Vector3(cos(TAU * (k + 1) / 40.0), 0.0, sin(TAU * (k + 1) / 40.0))
		for p: Vector3 in [
			a * (far - 0.12), a * far, b * far, a * (far - 0.12), b * far, b * (far - 0.12)
		]:
			st.add_vertex(p)
	return st.commit()


static func _paint(color: Color, flat: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	if flat:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _sound(stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 9.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	p.position = _world.kite.land + Vector3.UP * 3.0
	add_child(p)
	return p
