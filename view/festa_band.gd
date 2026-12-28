class_name FestaBand
extends Node3D
## The band that goes with the giants of the Festa (docs/specs/
## festa-de-gracia.md): two pipers and a drummer in white, with a sash and a
## kerchief, playing what FestaAudio sounds. GegantSim says where they are.

const DRUM := GegantSim.BAND - 1  # the last of them has it
const LOOKS: Array[Dictionary] = [
	{"hair": 3, "hair_color": 1, "face": 0, "skin": 0, "shoes": 4},
	{"hair": 4, "hair_color": 3, "face": 1, "skin": 1, "shoes": 4},
	{"hair": 2, "hair_color": 5, "face": 0, "skin": 2, "shoes": 4},
]
const WHITES := {"hoodie": 6, "trousers": 3, "glasses": 0, "cans": 0}
const MOUTH := Vector3(0.0, 0.085, -0.15)  # on the face
const BELL := Vector3(0.0, -0.13, -0.5)  # where a pipe ends, on the face
const SKIN_AT := Vector3(0.0, 0.05, -0.33)  # the drum's top, from the chest
const DRUM_SIZE := Vector2(0.17, 0.24)  # m, round and deep
const BEAT := FestaSynth.EIGHTH * 3.0  # s
const TURN := 6.0  # 1/s
const BOB := 0.03  # m
const WHITE := Color("#e6e0d6")  # as the shirt
const PLUM := Color("#8d2f63")
const REED := Color("#5a2f1a")
const BRASS := Color("#d8a93a")

var players: Array[HumanBody] = []
var _prev: Array[Vector3] = []
var _drawn: Array[Vector3] = []
var _time := 0.0


func bind(g: GegantSim) -> void:
	for i in g.band.size():
		var one := HumanBody.new()
		add_child(one)
		var look := LOOKS[i % LOOKS.size()].duplicate()
		look.merge(WHITES)
		one.build(look)
		trousers(one, WHITE)
		one.empty_hands()
		_kerchief(one)
		if i == DRUM:
			_drum(one)
		else:
			_pipe(one)
		one.position = g.band[i]
		one.rotation.y = g.yaw + PI
		players.append(one)
	before_step(g)
	_drawn.assign(g.band)


func before_step(g: GegantSim) -> void:
	_prev.assign(g.band)


func draw(g: GegantSim, alpha: float, dt: float) -> void:
	var spinning := g.state == GegantSim.State.TWIRL
	_time += dt * (FestaAudio.SPIN if spinning else 1.0)
	var middle := (g.pos + g.partner) * 0.5
	for i in players.size():
		var one := players[i]
		var at := _prev[i].lerp(g.band[i], alpha)
		var went := at - _drawn[i]
		went.y = 0.0
		_drawn[i] = at
		var walking := g.state != GegantSim.State.TWIRL and went.length() > 0.001
		# on their way with the giants, and round to watch them spin
		var ahead := went if walking else middle - at
		if spinning or walking:
			var way := atan2(-ahead.x, -ahead.z)
			one.rotation.y = lerp_angle(one.rotation.y, way, 1.0 - exp(-TURN * dt))
		var beat := _time / BEAT + 0.5 * (i % 2)
		one.position = at + Vector3.UP * BOB * absf(sin(beat * PI)) * float(spinning)
		one.mood = HumanBody.Mood.WALK if walking else HumanBody.Mood.STOP
		one.speed = GegantSim.WALK_SPEED if walking else 0.0
		one.eyes_up = true
		one.expression = "grin" if i == DRUM else "soft"
		_play(one, i, beat)
		one.tick(dt, went.length())


## Hands on the pipe, fingers moving, or one drumstick after the other.
func _play(one: HumanBody, i: int, beat: float) -> void:
	if i == DRUM:
		var top := one.torso.transform * one.chest.transform * SKIN_AT
		var left := absf(sin(beat * PI))
		var right := absf(cos(beat * PI))
		one.other_hand = top + Vector3(-0.12, 0.08 + 0.13 * left, 0.12)
		one.leash_hand = top + Vector3(0.12, 0.08 + 0.13 * right, 0.12)
		return
	var head := one.torso.transform * one.chest.transform * one.face.transform
	var lift := 0.012 * sin(beat * TAU)
	one.other_hand = head * MOUTH.lerp(BELL, 0.4) + Vector3(-0.03, lift, 0.02)
	one.leash_hand = head * MOUTH.lerp(BELL, 0.68) + Vector3(0.03, -lift, 0.02)


## Trousers of `col`, for whom HumanLook has none.
static func trousers(one: HumanBody, col: Color) -> void:
	var cloth := HumanBody.paint(col, 0.85, 0.12)
	for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var was := mi.mesh.surface_get_material(i)
			if was != null and was.resource_name == "pants":
				mi.set_surface_override_material(i, cloth)


## A red kerchief round the neck and a sash at the waist.
static func _kerchief(one: HumanBody) -> void:
	var cloth := SkinMesh.flat(GegantFigure.RED, 0.9)
	var knot := _ring(0.085, 0.034, cloth)
	knot.position = Vector3(0.0, 0.31, -0.005)
	knot.rotation.x = -0.22
	one.chest.add_child(knot)
	Carved.ball(one.chest, Vector3(0.035, 0.05, 0.02), Vector3(0.0, 0.26, -0.13), cloth)
	var red := SkinMesh.flat(PLUM, 0.9)
	var sash := _ring(0.168, 0.036, red)
	sash.scale = Vector3(1.04, 2.6, 1.0)
	sash.position = Vector3(0.0, 0.075, -0.018)
	one.torso.add_child(sash)
	# its end hangs at the hip
	Carved.limb(one.torso, Vector3(0.165, 0.07, -0.03), Vector3(0.2, -0.16, -0.03), 0.03, 0.04, red)


static func _ring(wide: float, thick: float, mat: Material) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = wide - thick * 0.5
	torus.outer_radius = wide + thick * 0.5
	torus.rings = 20
	torus.ring_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	return mi


## A gralla: a short wooden pipe that widens to its bell, with brass rings.
static func _pipe(one: HumanBody) -> void:
	var wood := SkinMesh.flat(REED, 0.45)
	var brass := SkinMesh.flat(BRASS, 0.35)
	var out := Node3D.new()
	Carved.limb(out, MOUTH, MOUTH.lerp(BELL, 0.8), 0.011, 0.02, wood)
	Carved.limb(out, MOUTH.lerp(BELL, 0.8), BELL, 0.02, 0.042, wood)
	for at: float in [0.18, 0.8]:
		Carved.ball(out, Vector3.ONE * (0.017 + 0.011 * at), MOUTH.lerp(BELL, at), brass)
	Carved.weld(out)
	one.face.add_child(out)


## A drum on a strap, and a stick in each hand.
static func _drum(one: HumanBody) -> void:
	var drum := Node3D.new()
	var shell := CylinderMesh.new()
	shell.top_radius = DRUM_SIZE.x
	shell.bottom_radius = DRUM_SIZE.x
	shell.height = DRUM_SIZE.y
	shell.radial_segments = 20
	SkinMesh.part(drum, shell, SkinMesh.flat(PLUM, 0.6)).position.y = -0.5 * DRUM_SIZE.y
	var skin := shell.duplicate() as CylinderMesh
	skin.height = 0.012
	SkinMesh.part(drum, skin, SkinMesh.flat(GegantFigure.ERMINE, 0.8))
	for y: float in [-0.01, -DRUM_SIZE.y]:
		var hoop := _ring(DRUM_SIZE.x + 0.004, 0.022, SkinMesh.flat(BRASS, 0.4))
		hoop.position.y = y
		drum.add_child(hoop)
	drum.position = SKIN_AT
	drum.rotation.x = 0.18
	one.chest.add_child(drum)
	var cloth := SkinMesh.flat(GegantFigure.ERMINE.darkened(0.2), 0.9)
	for side: float in [-1.0, 1.0]:
		var hung := SKIN_AT + Vector3(side * DRUM_SIZE.x * 0.8, 0.0, 0.06)
		Carved.limb(one.chest, Vector3(side * 0.09, 0.29, -0.07), hung, 0.012, 0.012, cloth)
	var stick := SkinMesh.flat(Color("#d9b27a"), 0.6)
	for hand: Node3D in [one.phone, one.arms[1][2]]:
		Carved.limb(hand, Vector3(0.0, -0.05, 0.05), Vector3(0.0, -0.1, -0.24), 0.01, 0.014, stick)
