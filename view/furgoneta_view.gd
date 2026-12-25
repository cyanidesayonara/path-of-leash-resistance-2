class_name FurgonetaView
extends Node3D
## What moves on the Fur-goneta (docs/specs/furgoneta.md). She sleeps with her
## lids down until a dog comes near, then watches him from the windscreen,
## wags and pants. A sniff, a mark or a bark beside her sets off the horn, the
## lamps and the wipers she has for eyebrows. Reads the sim, never writes it.

const WAKES := 9.0  # m
const BARK := 6.0  # m
const HONK_TIME := 0.9  # s
const AGAIN := 1.4  # s between honks
const WORD_TIME := 1.6  # s
const WORD := "AWOOGA!"
const HEARD := 45.0  # m
const EYE := Vector3(0.36, 1.52, 1.12)  # from the middle of her foot
const EYE_R := 0.25
const PUPIL_R := 0.12
const LAMP := Vector3(0.76, 0.68, 1.84)
const TONGUE := Vector3(0.12, 0.62, 2.02)
const TAIL := Vector3(0.0, 1.45, -2.02)
const WIPER := Vector3(0.36, 1.83, 1.24)
const CALL_AT := Vector3(0.0, 2.95, 0.9)
const WHITE := Color("#f6f3ea")
const LID := Color("#a9a298")
const PINK := Color("#f0909f")
const LAMP_OFF := Color("#d9d3b8")
const LAMP_ON := Color("#fff0a8")
const INK := Color("#26282c")

var vans: Array[Van] = []
var _world: SimWorld


class Van:
	extends RefCounted
	var solid: Solid
	var root: Node3D
	var pupils: Array[Node3D] = []
	var lids: Array[Node3D] = []
	var wipers: Array[Node3D] = []
	var lamps: StandardMaterial3D
	var tongue: Node3D
	var tail: Node3D
	var shout: Label3D
	var horn: AudioStreamPlayer3D
	var awake := 0.0  # 0 asleep to 1
	var honked := -100.0  # s, when last
	var honks := 0
	var acts := 0  # what the dogs had done to her at the last look


static func has_one(world: SimWorld) -> bool:
	return world.solids.any(func(s: Solid) -> bool: return s.kind.id == Furgoneta.KIND)


func bind(world: SimWorld) -> void:
	_world = world
	for c in get_children():
		remove_child(c)
		c.queue_free()
	vans.clear()
	for s in world.solids:
		if s.kind.id == Furgoneta.KIND:
			vans.append(_van(s))
	draw(0.0)


## What moves on each van fades with its body when it stands in the way.
func fade_with(fader: OcclusionFader) -> void:
	for van in vans:
		var parts: Array[GeometryInstance3D] = []
		for m in van.root.find_children("*", "MeshInstance3D", true, false):
			parts.append(m as MeshInstance3D)
		fader.fade_with(van.solid.id, parts)


func draw(alpha: float) -> void:
	if _world == null:
		return
	var now := (_world.tick + alpha) * SimClock.DT
	for van in vans:
		_draw_van(van, now)


## Whether she has just been sniffed, marked or barked at.
func _set_off(van: Van) -> bool:
	var acts := 0
	if _world.business != null:
		var at := _world.business.spots.find(van.solid)
		for bits in _world.business.done:
			acts += (bits[at] & 1) + ((bits[at] >> 1) & 1) if at >= 0 else 0
	for dog in _world.dogs:
		var near := dog.position.distance_to(van.solid.center) < BARK
		if dog.barks and near and dog.breath > Barking.AGAIN * 0.8:
			acts += 100 + dog.woofs
	var more := acts > van.acts
	van.acts = acts
	return more


func _draw_van(van: Van, now: float) -> void:
	var near := INF
	var who := van.solid.center + Vector3.BACK * 50.0
	for dog in _world.dogs:
		var d := dog.position.distance_to(van.solid.center)
		if d < near:
			near = d
			who = dog.position
	var up := 1.0 if near < WAKES or now - van.honked < 4.0 else 0.0
	van.awake = move_toward(van.awake, up, 0.045)
	if _set_off(van) and now - van.honked > AGAIN:
		van.honked = now
		van.honks += 1
		if van.horn.is_inside_tree():
			van.horn.play()
	var since := now - van.honked
	var loud := since >= 0.0 and since < HONK_TIME
	for k in van.pupils.size():
		var side := -1.0 if k == 0 else 1.0
		var eye := EYE * Vector3(side, 1.0, 1.0)
		var look := van.root.to_local(who) - eye if is_inside_tree() else Vector3.BACK
		look = look.normalized()
		# never round the back of the ball
		look = Vector3(look.x * 0.8, clampf(look.y, -0.5, 0.3), maxf(look.z, 0.35)).normalized()
		van.pupils[k].position = eye + look * (EYE_R - PUPIL_R * 0.62)
		# lids: over the front asleep, up under the fringe awake
		var blink := 1.0 if fmod(now + 0.7, 4.3) < 0.13 else 0.0
		var shut := maxf(1.0 - van.awake, blink) * (0.0 if loud else 1.0)
		van.lids[k].rotation.x = lerpf(-1.0, 1.3, shut)
		van.pupils[k].visible = shut < 0.6
		var brow := side * (0.1 + 0.16 * van.awake)
		if loud:
			brow += sin(since * 40.0) * 0.4
		van.wipers[k].rotation.z = brow
	van.lamps.emission_energy_multiplier = 2.2 if loud and fmod(since, 0.3) < 0.19 else 0.0
	var pant := sin(now * TAU * 2.6) * van.awake
	van.tongue.scale = Vector3(1.0, 0.75 + 0.25 * van.awake + 0.1 * pant, 1.0)
	van.tongue.rotation.x = -0.12 + 0.08 * pant
	var keen := van.awake * clampf(1.4 - near / WAKES, 0.4, 1.3)
	van.tail.rotation.z = sin(now * (5.0 + 9.0 * keen)) * (0.05 + 0.55 * keen)
	van.shout.visible = since >= 0.0 and since < WORD_TIME
	var pop := ease(clampf(since / 0.18, 0.0, 1.0), 0.3)
	van.shout.scale = (
		Vector3.ONE * maxf(pop, 0.01) * (1.0 + (0.05 * sin(since * 38.0) if loud else 0.0))
	)
	van.shout.modulate.a = clampf((WORD_TIME - since) / 0.35, 0.0, 1.0)
	van.shout.outline_modulate.a = van.shout.modulate.a


func _van(s: Solid) -> Van:
	var van := Van.new()
	van.solid = s
	van.root = Node3D.new()
	van.root.name = s.id.validate_node_name()
	van.root.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center + Vector3.DOWN * s.half.y)
	add_child(van.root)
	var white := _paint(WHITE, 0.25)
	var ink := _paint(INK, 0.15)
	var lid := _paint(LID, 0.9)
	van.lamps = _paint(LAMP_OFF, 0.2)
	van.lamps.emission_enabled = true
	van.lamps.emission = LAMP_ON
	for side: float in [-1.0, 1.0]:
		var eye := EYE * Vector3(side, 1.0, 1.0)
		_ball(van.root, EYE_R, white, false).position = eye
		van.pupils.append(_ball(van.root, PUPIL_R, ink, false))
		var hood := _ball(van.root, EYE_R * 1.07, lid, true)
		hood.position = eye
		van.lids.append(hood)
		var lamp := _ball(van.root, 0.17, van.lamps, false)
		lamp.position = LAMP * Vector3(side, 1.0, 1.0)
		lamp.scale = Vector3(1.0, 1.0, 0.45)
		var wiper := Node3D.new()
		wiper.position = WIPER * Vector3(side, 1.0, 1.0)
		var blade := BoxMesh.new()
		blade.size = Vector3(0.44, 0.055, 0.04)
		_mesh(wiper, blade, ink)
		van.root.add_child(wiper)
		van.wipers.append(wiper)
	van.tongue = Node3D.new()
	van.tongue.position = TONGUE
	var lick := CapsuleMesh.new()
	lick.radius = 0.13
	lick.height = 0.52
	var tongue := _mesh(van.tongue, lick, _paint(PINK, 0.4))
	tongue.position = Vector3(0.0, -0.17, 0.0)
	tongue.scale = Vector3(1.0, 1.0, 0.3)
	van.root.add_child(van.tongue)
	van.tail = Node3D.new()
	van.tail.position = TAIL
	var coat := _paint(Furgoneta.COAT_LIT, 0.95)
	var lit := _paint(Furgoneta.CLEAN_DARK, 0.95)
	for k in 6:
		var a := TAU * k / 6.0
		var puff := _ball(van.tail, 0.13, lit if k % 2 > 0 else coat, false)
		puff.position = Vector3(cos(a) * 0.11, 0.3 + sin(a) * 0.11, -0.02)
	_ball(van.tail, 0.16, coat, false).position = Vector3(0.0, 0.3, -0.03)
	var stalk := CylinderMesh.new()
	stalk.top_radius = 0.05
	stalk.bottom_radius = 0.07
	stalk.height = 0.26
	_mesh(van.tail, stalk, coat).position = Vector3(0.0, 0.1, 0.0)
	van.root.add_child(van.tail)
	_add_call(van)
	return van


func _add_call(van: Van) -> void:
	van.shout = Label3D.new()
	van.shout.text = WORD
	van.shout.font_size = 72
	van.shout.pixel_size = 0.009
	van.shout.outline_size = 18
	van.shout.modulate = LAMP_ON
	van.shout.outline_modulate = INK
	van.shout.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	van.shout.position = CALL_AT
	van.root.add_child(van.shout)
	van.horn = AudioStreamPlayer3D.new()
	van.horn.stream = CoastSynth.awooga()
	van.horn.unit_size = 7.0
	van.horn.max_distance = HEARD
	van.horn.bus = AudioBuses.EFFECTS
	van.horn.position = CALL_AT * 0.4
	van.root.add_child(van.horn)


static func _paint(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


static func _mesh(to: Node3D, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.visibility_range_end = GreyboxBuilder.RANGE_LARGE
	to.add_child(mi)
	return mi


## A ball, or its front half for a lid.
static func _ball(to: Node3D, r: float, mat: Material, half: bool) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = r
	ball.height = r if half else r * 2.0
	ball.is_hemisphere = half
	ball.radial_segments = 18
	ball.rings = 6 if half else 9
	return _mesh(to, ball, mat)
