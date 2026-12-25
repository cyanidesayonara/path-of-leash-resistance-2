class_name SprayView
extends Node3D
## What moves at the muralist's wall (docs/specs/sant-adria.md), drawn from
## SpraySim: her arm rattling the can, the burst on the wall and the cloud
## the sea wind blows back over the walk, the ring on the ground that says
## where it comes down, the wall filling up burst by burst, and the colored
## paws of a dog who went through it. Reads the sim, never writes it.

const PUFFS := 26
const PUFF := 0.34  # m
const PRINTS := 160
const STRIDE := 0.34  # m between two prints
const PRINT_STAYS := 0.004  # m over the ground
const RING_WIDE := 0.1  # m
const FULL_WALL := 9  # bursts until the wall is done
const CALL := "TAKA-TAKA!"
const CALL_HEIGHT := 2.3  # m
const SHOULDER := Vector3(0.19, WorksFurniture.SHOULDER, 0.0)
const REST_HAND := Vector3(0.3, 0.98, -0.12)
const SHAKE_HAND := Vector3(0.42, 1.62, 0.12)
const SPRAY_HAND := Vector3(0.24, 1.55, -0.52)
const CHALK := Color("#ffd166")
const HOT := Color("#e5487a")
const INK := Color("#26282c")
const HEARD := 45.0  # m
const PAINT_OFF := 0.012  # m the paint lies off the wall

var arm: MeshInstance3D
var puffs: MultiMesh
var paws: MultiMesh
var printed := 0
var wall: ShaderMaterial
var _world: SimWorld
var _hand: Node3D
var _ring: MeshInstance3D
var _call: Label3D
var _rattle: AudioStreamPlayer3D
var _hiss: AudioStreamPlayer3D
var _can_paint: StandardMaterial3D
var _was := SpraySim.Phase.LOOK
var _last: Array[Vector3] = []


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	wall = null
	printed = 0
	visible = world.spray != null
	if world.spray == null:
		return
	var sim := world.spray
	var she := Node3D.new()
	she.name = "Muralist"
	she.position = sim.can
	add_child(she)
	_add_arm(she)
	_call = _label(she)
	_rattle = _sound(she, SpraySynth.rattle(SpraySim.SHAKE_TIME), -2.0)
	_hiss = _sound(she, SpraySynth.hiss(SpraySim.SPRAY_TIME), 0.0)
	_ring = _add_ring(sim.zone)
	puffs = _many("Cloud", _puff_mesh(), PUFFS, true)
	paws = _many("Paws", _paw_mesh(), PRINTS, false)
	for k in PRINTS:
		paws.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), sim.zone))
	_last.clear()
	for d in world.dogs:
		_last.append(d.position)
	for s in world.solids:
		if s.id.begins_with(WorksFurniture.LIVE):
			_add_paint(s)
	draw(0.0)


func draw(alpha: float) -> void:
	if _world == null or _world.spray == null:
		return
	var sim := _world.spray
	var phase := sim.phase()
	var share := sim.share()
	var t := sim.time() + alpha * SimClock.DT
	if phase != _was and is_inside_tree():
		if phase == SpraySim.Phase.SHAKE:
			_rattle.play()
		elif phase == SpraySim.Phase.SPRAY:
			_hiss.play()
	_was = phase
	_can_paint.albedo_color = color(sim.burst())
	var hand := REST_HAND
	if phase == SpraySim.Phase.SHAKE:
		hand = SHAKE_HAND + Vector3(0.03, 0.13, 0.0) * sin(t * TAU * 6.0)
	elif phase == SpraySim.Phase.SPRAY:
		hand = SPRAY_HAND + Vector3(0.2 * sin(share * TAU), 0.16 * cos(share * TAU * 1.5), 0.0)
	_pose(hand)
	_call.visible = phase == SpraySim.Phase.SHAKE
	_ring.visible = phase != SpraySim.Phase.LOOK
	if _ring.visible:
		var m: StandardMaterial3D = _ring.material_override
		var hot := 1.0 if phase == SpraySim.Phase.SPRAY else share
		m.albedo_color = CHALK.lerp(HOT, hot)
		m.albedo_color.a = 0.6 + 0.35 * sin(t * TAU * lerpf(2.0, 5.0, hot))
	_draw_cloud(sim, phase, share)
	if wall != null:
		var laid := float(sim.burst()) + (share if phase == SpraySim.Phase.SPRAY else 0.0)
		wall.set_shader_parameter("done", minf(laid / FULL_WALL, 1.0))
	_draw_prints(sim)


## The color of a burst: the can she has in her hand.
static func color(burst: int) -> Color:
	return WorksFurniture.CANS[burst % SpraySim.COLORS]


## Out of the can onto the wall, then off it on the wind, thinning.
func _draw_cloud(sim: SpraySim, phase: SpraySim.Phase, share: float) -> void:
	var from := sim.can + SPRAY_HAND
	var col := color(sim.burst() - (1 if phase == SpraySim.Phase.LOOK else 0))
	var age := -1.0
	if phase == SpraySim.Phase.SPRAY:
		age = share
	elif phase == SpraySim.Phase.LOOK and sim.burst() > 0:
		age = 1.0 + sim.time()  # the last of it blows away
	for k in PUFFS:
		var born := k / float(PUFFS) * 0.7
		var life := (age - born) / 0.55
		if age < 0.0 or life <= 0.0 or life >= 1.0:
			puffs.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), from))
			continue
		var a := k * 2.4
		var r := SpraySim.RADIUS * sqrt(fposmod(k * 0.618, 1.0)) * 0.9
		var to := sim.zone + Vector3(sin(a) * r, 0.35 + 1.1 * fposmod(k * 0.37, 1.0), cos(a) * r)
		var at := from.lerp(to, smoothstep(0.0, 0.7, life))
		var big := lerpf(0.35, 1.5, life) * (1.0 - smoothstep(0.75, 1.0, life))
		puffs.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * big), at))
		puffs.set_instance_color(k, Color(col, 0.75))


func _draw_prints(sim: SpraySim) -> void:
	for i in _world.dogs.size():
		var p := _world.dogs[i].position
		var way := Vector3(p.x - _last[i].x, 0.0, p.z - _last[i].z)
		if way.length() < STRIDE:
			continue
		_last[i] = p
		if sim.dyed[i] == 0:
			continue
		var n := printed % PRINTS
		var ahead := way.normalized()
		var side := ahead.cross(Vector3.UP) * (0.09 if printed % 2 == 0 else -0.09)
		var turn := Basis.looking_at(ahead, Vector3.UP)
		paws.set_instance_transform(n, Transform3D(turn, p + side + Vector3.UP * PRINT_STAYS))
		paws.set_instance_color(n, WorksFurniture.CANS[sim.dyed[i] - 1])
		printed += 1


func _add_arm(she: Node3D) -> void:
	arm = MeshInstance3D.new()
	arm.name = "Arm"
	var limb := CylinderMesh.new()
	limb.top_radius = 0.045
	limb.bottom_radius = 0.055
	limb.height = 1.0
	limb.radial_segments = 8
	limb.rings = 1
	arm.mesh = limb
	var cache: Dictionary[String, Material] = {}
	arm.material_override = ToyMesh.paint(cache, "shirt", WorksFurniture.SHIRT, 0.9)
	she.add_child(arm)
	_hand = Node3D.new()
	she.add_child(_hand)
	_can_paint = ToyMesh.paint(cache, "can", color(0), 0.4)
	var t := ToyMesh.new()
	t.ball(ToyMesh.paint(cache, "skin", WorksFurniture.SKIN, 0.8), 0.06, Vector3.ZERO)
	t.cylinder(_can_paint, 0.05, 0.05, 0.24, Vector3.UP * 0.08, 10)
	t.cylinder(ToyMesh.paint(cache, "cap", INK, 0.5), 0.025, 0.025, 0.05, Vector3.UP * 0.22, 8)
	var held := MeshInstance3D.new()
	held.mesh = t.mesh()
	_hand.add_child(held)


func _pose(hand: Vector3) -> void:
	_hand.position = hand
	var way := hand - SHOULDER
	var side := way.cross(Vector3.RIGHT).normalized()
	arm.basis = Basis(side.cross(way).normalized(), way, side)
	arm.position = (hand + SHOULDER) * 0.5


## The paint itself, a skin over the bare wall's street side.
func _add_paint(s: Solid) -> void:
	wall = ShaderMaterial.new()
	wall.shader = PowerStation.MURAL_SHADER
	wall.set_shader_parameter("seed", 17.0)
	wall.set_shader_parameter("from_x", s.center.x - s.half.x)
	wall.set_shader_parameter("wide", s.half.x * 2.0)
	var mi := MeshInstance3D.new()
	mi.name = "Paint"
	var quad := QuadMesh.new()
	quad.size = Vector2(s.half.x * 2.0, s.half.y * 2.0 - 0.12)
	mi.mesh = quad
	mi.material_override = wall
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = s.center + Vector3(0.0, -0.06, s.half.z + PAINT_OFF)
	add_child(mi)


func _add_ring(at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Ring"
	var torus := TorusMesh.new()
	torus.outer_radius = SpraySim.RADIUS
	torus.inner_radius = SpraySim.RADIUS - RING_WIDE * 2.0
	torus.rings = 48
	torus.ring_segments = 6
	mi.mesh = torus
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = at + Vector3.UP * 0.02
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _label(she: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = CALL
	l.font_size = 64
	l.pixel_size = 0.005
	l.outline_size = 16
	l.modulate = CHALK
	l.outline_modulate = INK
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3.UP * CALL_HEIGHT
	she.add_child(l)
	return l


func _many(label: String, mesh: Mesh, count: int, soft: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var mi := MultiMeshInstance3D.new()
	mi.name = label
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.9
	if soft:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.custom_aabb = AABB(_world.spray.zone, Vector3.ZERO).grow(140.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mm


static func _puff_mesh() -> Mesh:
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 5
	ball.radius = PUFF
	ball.height = PUFF * 2.0
	return ball


## A pad and three toes, flat on the ground, pointing along -z.
static func _paw_mesh() -> Mesh:
	var t := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var m := ToyMesh.paint(cache, "paw", Color.WHITE)
	t.cylinder(m, 0.042, 0.042, 0.004, Vector3.ZERO, 10)
	for k in 3:
		var out := HillFurniture.round_at(PI + (k - 1) * 0.6, 0.066)
		t.cylinder(m, 0.018, 0.018, 0.004, out, 7)
	return t.mesh()


func _sound(she: Node3D, stream: AudioStreamWAV, db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 7.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	p.position = Vector3.UP
	she.add_child(p)
	return p
