class_name CremadaView
extends Node3D
## Badalona's night of the Cremada as CremadaSim has it (docs/specs/cremada.md):
## devils in red with horns and a fork that showers sparks, a ring on the
## ground where they will fall, and the Dimoni burning under fireworks. Reads
## the sim and never writes it.

const LOOK := {
	"top_color": 2, "pants": 0, "shoes": 4, "hair": 7, "hair_color": 0, "glasses": 0, "cans": 0
}
const FACES: Array[Dictionary] = [
	{"skin": 1, "face": 1}, {"skin": 0, "face": 0}, {"skin": 2, "face": 0}
]
const RED := Color("#a8231c")
const BLACK := Color("#191314")
const HORN := Color("#e9dcb4")
const SPARK := Color("#ffd98a")
const WARM := Color("#ffa24a")
const HAND := Vector3(0.3, 1.12, -0.16)
const HIGH := Vector3(0.22, 1.5, -0.14)
const SIT_HAND := Vector3(0.36, 0.22, -0.1)
const STAFF := 1.25  # m from the hand to the fork's head
const SPARKS := 170  # to a shower
const OUT := 2.4  # m/s
const FALL := 9.8
const HOP := 0.1  # m
const SKY := Vector3(26.0, 5.0, 14.0)  # m the rockets open in
const SHELLS_MORE := 9  # as he falls in

var devils: Array[HumanBody] = []
var forks: Array[Node3D] = []
var fire: DimoniFire
var rockets := Fireworks.new()
var drones := DroneShow.new()
var _world: SimWorld
var _sparks: MultiMesh
var _rings: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _was := PackedByteArray()
var _fire_was := CremadaSim.Fire.WAITS
var _went := PackedFloat64Array()
var _time := 0.0


func bind(world: SimWorld, layout: Layout, city: Node3D) -> void:
	_world = world
	var sim := world.cremada
	for i in sim.at.size():
		_devil(i)
	_was = sim.state.duplicate()
	_went.resize(sim.at.size())
	var bit := BoxMesh.new()
	bit.size = Vector3(0.018, 0.018, 0.2)  # coord-ok: a size
	_sparks = MultiMesh.new()
	_sparks.transform_format = MultiMesh.TRANSFORM_3D
	_sparks.mesh = bit
	_sparks.instance_count = SPARKS * sim.at.size()
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _sparks
	mi.material_override = DimoniFire.glowing(SPARK, 5.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ground := layout.world_bounds
	var low := Vector3(ground.position.x, -2.0, ground.position.y)
	mi.custom_aabb = AABB(low, Vector3(ground.size.x, 8.0, ground.size.y))
	add_child(mi)
	fire = DimoniFire.new()
	add_child(fire)
	fire.bind(city, layout)
	add_child(rockets)
	var over := sim.dimoni + Vector3(-2.0, 16.0, -15.0)  # north of him, up the picture
	rockets.bind(AABB(over - SKY * 0.5, SKY))
	add_child(drones)
	drones.bind(sim.dimoni + CremadaSim.SKY)
	draw(0.0)


func _process(delta: float) -> void:
	draw(delta)


func draw(dt: float) -> void:
	_time += dt
	var sim := _world.cremada
	if sim == null:
		return
	for i in devils.size():
		_draw_devil(sim, i, dt)
	if sim.fire != _fire_was:
		_fire_was = sim.fire
		if sim.fire != CremadaSim.Fire.SHOW:
			rockets.send(SHELLS_MORE)
	fire.draw(sim.burnt(), sim.fire_t if sim.fire == CremadaSim.Fire.ASHES else 0.0, dt)
	rockets.draw(dt)
	drones.draw(sim.show_t(), dt)


func _draw_devil(sim: CremadaSim, i: int, dt: float) -> void:
	var one := devils[i]
	var state := sim.state[i]
	var shows := state == CremadaSim.Devil.SHOWER
	var sits := state == CremadaSim.Devil.SIT
	if state != _was[i]:
		_hear(i, state)
		_was[i] = state
	var before := Vector3(one.position.x, 0.0, one.position.z)
	var at := sim.at[i]
	var k := 1.0 - exp(-14.0 * dt) if dt > 0.0 else 1.0
	var here := before.lerp(Vector3(at.x, 0.0, at.z), k)
	var went := here - before
	_went[i] += went.length() + (dt * 1.6 if shows else 0.0)
	var up := 0.0 if sits else HOP * absf(sin(_went[i] / 0.7 * PI))
	one.position = Vector3(here.x, at.y + up, here.z)
	if shows:
		one.rotation.y += dt * 4.2
	elif went.length() > 0.002 and not sits:
		one.rotation.y = lerp_angle(one.rotation.y, atan2(-went.x, -went.z), 1.0 - exp(-7.0 * dt))
	one.mood = HumanBody.Mood.FALLEN if sits else HumanBody.Mood.WALK
	one.speed = 0.0 if sits or dt <= 0.0 else minf(went.length() / dt, 2.5)
	one.eyes_up = true
	one.expression = "soft" if sits else "grin"
	var raised := 1.0 if shows else (sim.share(i) if state == CremadaSim.Devil.RAISE else 0.0)
	var hand := SIT_HAND if sits else HAND.lerp(HIGH, smoothstep(0.0, 1.0, raised))
	one.leash_hand = hand
	one.other_hand = (
		Vector3(-0.42, 1.2 + 0.1 * sin(_went[i] * 5.0), -0.1)
		if not sits
		else Vector3(-0.36, 0.2, 0.0)
	)
	forks[i].position = hand
	forks[i].rotation = (
		Vector3(-1.25, 0.0, -0.3) if sits else Vector3(-0.32 * (1.0 - raised), 0.0, -0.2)
	)
	one.tick(dt, went.length())
	_draw_shower(sim, i)
	var warn := state == CremadaSim.Devil.RAISE
	_rings[i].visible = warn or shows
	_rings[i].position = Vector3(at.x, at.y + 0.025, at.z)
	var mat := _rings[i].material_override as StandardMaterial3D
	var beat := 0.5 + 0.5 * sin(_time * TAU * lerpf(1.5, 4.0, sim.share(i)))
	mat.albedo_color.a = 0.3 if shows else 0.1 + 0.2 * beat
	_lights[i].position = one.position + Vector3.UP * (HIGH.y + STAFF)
	var flicker := 0.8 + 0.2 * TracaView._hash(floorf(_time * 24.0) + i)
	_lights[i].light_energy = 3.4 * flicker if shows else (0.8 * raised * flicker)


## Sparks thrown out and round from the fork's head, down to the ground.
func _draw_shower(sim: CremadaSim, i: int) -> void:
	var on := sim.state[i] == CremadaSim.Devil.SHOWER
	var t := sim.state_t[i]
	var head := (
		forks[i].global_transform * (Vector3.UP * STAFF)
		if is_inside_tree()
		else (devils[i].position + Vector3.UP * (HIGH.y + STAFF))
	)
	var drop := head.y - sim.at[i].y
	for k in SPARKS:
		var n := i * SPARKS + k
		var life := 0.8 + 0.4 * TracaView._hash(k * 1.3)
		var turn := floorf(_time / life + TracaView._hash(k * 2.1))
		var age := fposmod(_time / life + TracaView._hash(k * 2.1), 1.0) * life
		if not on or age > t:
			_sparks.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ZERO), head))
			continue
		var a := TAU * TracaView._hash(k * 3.3 + turn * 7.1)
		var fast := OUT * (0.45 + 0.75 * TracaView._hash(k * 4.7 + turn))
		var v := Vector3(cos(a) * fast, 1.2 + 1.2 * TracaView._hash(k + turn * 3.0), sin(a) * fast)
		var at := head + v * age + Vector3.DOWN * FALL * 0.5 * age * age
		if at.y < head.y - drop:
			at.y = head.y - drop + 0.02
		var going := v + Vector3.DOWN * FALL * age
		var big := 1.0 - 0.6 * age / life
		_sparks.set_instance_transform(
			n,
			Transform3D(
				Basis.looking_at(going.normalized(), Vector3.RIGHT).scaled(Vector3.ONE * big), at
			)
		)


func _hear(i: int, now: int) -> void:
	var voice := _voices[i]
	if not voice.is_inside_tree():
		return
	if now == CremadaSim.Devil.RAISE:
		voice.play()
	elif now == CremadaSim.Devil.SIT or now == CremadaSim.Devil.DANCE:
		voice.stop()


func _devil(i: int) -> void:
	var one := HumanBody.new()
	add_child(one)
	one.build(LOOK.merged(FACES[i % FACES.size()]))
	one.empty_hands()
	FestaBand.trousers(one, RED)
	var red := SkinMesh.flat(RED, 0.85)
	var bone := SkinMesh.flat(HORN, 0.5)
	# the hood, with its horns
	Carved.ball(one.face, Vector3(0.155, 0.14, 0.15), Vector3(0.0, 0.2, 0.035), red)
	for side: float in [-1.0, 1.0]:
		var root := Vector3(side * 0.08, 0.29, 0.0)
		var bend := root + Vector3(side * 0.1, 0.08, 0.0)
		Carved.limb(one.face, root, bend, 0.046, 0.034, bone)
		Carved.limb(one.face, bend, bend + Vector3(side * 0.01, 0.15, -0.03), 0.034, 0.007, bone)
	# and a tail
	Carved.limb(one.torso, Vector3(0.0, 0.0, 0.13), Vector3(0.05, -0.22, 0.34), 0.022, 0.016, red)
	Carved.ball(
		one.torso, Vector3(0.05, 0.07, 0.03), Vector3(0.05, -0.24, 0.36), SkinMesh.flat(BLACK, 0.8)
	)
	var fork := _fork()
	one.add_child(fork)
	one.position = _world.cremada.at[i]
	devils.append(one)
	forks.append(fork)
	var disc := CylinderMesh.new()
	disc.top_radius = CremadaSim.REACH
	disc.bottom_radius = CremadaSim.REACH
	disc.height = 0.01
	disc.radial_segments = 40
	disc.rings = 1
	var glow := DimoniFire.glowing(WARM, 0.8)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	ring.mesh = disc
	ring.material_override = glow
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	_rings.append(ring)
	var light := OmniLight3D.new()
	light.light_color = WARM
	light.omni_range = 9.0
	add_child(light)
	_lights.append(light)
	var voice := AudioStreamPlayer3D.new()
	voice.stream = CoastSynth.fuse(CremadaSim.RAISE_TIME + CremadaSim.SHOWER_TIME)
	voice.bus = AudioBuses.EFFECTS
	voice.unit_size = 7.0
	voice.max_distance = 45.0
	one.add_child(voice)
	_voices.append(voice)


## A long staff with three prongs, a cracker on each.
static func _fork() -> Node3D:
	var out := Node3D.new()
	var iron := SkinMesh.flat(BLACK, 0.55)
	var red := SkinMesh.flat(RED, 0.8)
	Carved.limb(out, Vector3.DOWN * 0.55, Vector3.UP * (STAFF - 0.2), 0.018, 0.018, iron)
	Carved.limb(
		out, Vector3(-0.17, STAFF - 0.2, 0.0), Vector3(0.17, STAFF - 0.2, 0.0), 0.016, 0.016, iron
	)
	for x: float in [-0.17, 0.0, 0.17]:
		Carved.limb(out, Vector3(x, STAFF - 0.2, 0.0), Vector3(x, STAFF, 0.0), 0.016, 0.01, iron)
		Carved.limb(
			out, Vector3(x, STAFF - 0.13, 0.0), Vector3(x, STAFF - 0.01, 0.0), 0.034, 0.034, red
		)
	Carved.weld(out)
	return out
