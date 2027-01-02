class_name GrillCast
extends SceneCast
## The cook on the phone with his back to his sardines, tongs in hand, and what
## he makes of a dog (GrillScene).

const SARDINES := 7
const SILVER := Color("#9fb0ba")
const BACK := Color("#4a6070")
const CHAR := Color("#3a2f2a")
const HOLDS := Vector3(-0.27, 0.78, -0.1)  # the phone, when he looks up from it
const TONGS := Vector3(0.24, 0.98, -0.3)
const PAPER := Color("#fbf7ee")
const COOK := {"hair": 2, "hair_color": 1, "top": 1, "top_color": 6, "height": 2, "build": 3}
const TALK: Array[String] = ["Sí, sí...", "No, digues!", "Ara no puc...", "I tant!"]

var fish: Array[MeshInstance3D] = []
var _says: Speech
var _tongs: MeshInstance3D
var _sizzle: AudioStreamPlayer3D
var _munch: AudioStreamPlayer3D
var _was := -1
var _wins := 0


func draw(dt: float) -> void:
	var s: GrillScene = world.scenes.all["grill"]
	var cook := people[0]
	_hush(_says, dt)
	if s.phase != _was:
		_begin(s)
	# his head comes round first, then all of him
	var back := 0.0
	match s.phase:
		GrillScene.Phase.BUSY:
			back = smoothstep(0.0, 0.5, s.t)
		GrillScene.Phase.TURN:
			back = 1.0 - smoothstep(0.25, GrillScene.TURN, s.t)
	cook.rotation.y = PI * back
	var calls := s.phase == GrillScene.Phase.BUSY
	cook.mood = HumanBody.Mood.CALL if calls else HumanBody.Mood.STOP
	cook.other_hand = Vector3.INF if calls else HOLDS
	cook.expression = "pleased"
	cook.look_at_point = Vector3.INF
	cook.leash_hand = TONGS + Vector3(0.0, sin(s.t * 3.0) * 0.02, 0.0)
	match s.phase:
		GrillScene.Phase.LOOK:
			cook.expression = "hm"
			cook.look_at_point = Vector3(sin(s.t * 2.6) * 1.6, 0.5, -1.4)  # coord-ok: a glance
		GrillScene.Phase.SHOO:
			cook.expression = "cross"
			_watch(cook)
			cook.leash_hand = Vector3(0.3, 1.45 + sin(s.t * 14.0) * 0.09, -0.28)
		GrillScene.Phase.COUNT:
			cook.expression = "doubt"
			cook.look_at_point = Vector3(sin(s.t * 4.0) * 0.4, 0.8, -1.05)  # coord-ok: a glance
			cook.leash_hand = Vector3(0.1 + sin(s.t * 4.0) * 0.16, 1.02, -0.45)
	cook.tick(dt)
	_tongs.transform = cook.transform * Transform3D(Basis(Vector3.RIGHT, -0.5), cook.leash_hand)
	_lay(s)


## The fish she is at comes off the grate by its tail, and is gone.
func _lay(s: GrillScene) -> void:
	var share := 0.0
	for had in s.taking:
		share = maxf(share, had / GrillScene.TAKE)
	var gone := s.wins % SARDINES
	for k in fish.size():
		fish[k].visible = k >= gone
		var off := share if k == gone else 0.0
		fish[k].position = _place(s.at, k) + Vector3(0.0, 0.1, -0.16) * off
		fish[k].rotation.x = 0.5 * off


func _begin(s: GrillScene) -> void:
	_was = s.phase
	match s.phase:
		GrillScene.Phase.BUSY:
			_say(_says, TALK[_rng.randi() % TALK.size()])
			_says.kind = Speech.Kind.SAY
		GrillScene.Phase.SHOO:
			_says.kind = Speech.Kind.SHOUT
			_say(_says, "Ei, tu!")
		GrillScene.Phase.COUNT:
			_says.kind = Speech.Kind.THINK
			_say(_says, "Sis... i no eren set?")
			_said = GrillScene.COUNT - 1.0
	if s.wins > _wins:
		_wins = s.wins
		_play(_munch)


func _build() -> void:
	var s := world.scenes.all["grill"]
	var cook := _person(s.places["cook"], 0.0, COOK, true)
	_hat(cook.face)
	_says = Speech.open(self, Speech.Kind.SAY, "", s.places["cook"] + Vector3.UP * 1.75)
	var t := ToyMesh.new()
	_sardine(t)
	var one := t.mesh()
	for k in SARDINES:
		var mi := MeshInstance3D.new()
		mi.mesh = one
		mi.position = _place(s.at, k)
		add_child(mi)
		fish.append(mi)
	var bits := ToyMesh.new()
	var steel := ToyMesh.paint(cache, "steel", SceneThings.STEEL, 0.3, 0.7)
	for x: float in [-0.012, 0.012]:
		var arm := PackedVector3Array([Vector3.ZERO, Vector3(x * 2.0, 0.0, -0.3)])
		bits.tube(steel, arm, 0.009, 6)
	_tongs = _thing(bits)
	_sizzle = _sound(SoundSynth.rain_loop(), s.at + Vector3.UP * SceneThings.GRATE, -14.0)
	_sizzle.autoplay = true
	_sizzle.max_distance = 9.0
	_munch = _sound(SoundSynth.munch(), s.at, 2.0)


## A tall paper hat, and nobody asks who he is.
func _hat(head: Node3D) -> void:
	var t := ToyMesh.new()
	var paper := ToyMesh.paint(cache, "paper", PAPER, 0.9)
	var top := Vector3(0.0, 0.43, 0.03)  # coord-ok: a model
	t.cylinder(paper, 0.15, 0.135, 0.2, top, 18)
	for k in 6:
		var a := TAU * k / 6.0
		var puff := top + Vector3(cos(a) * 0.08, 0.13, sin(a) * 0.08)
		t.ball(paper, 0.09, puff, Vector3(1.0, 0.8, 1.0), 10)  # coord-ok: a shape
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	mi.rotation.x = -0.12
	head.add_child(mi)


static func _place(at: Vector3, k: int) -> Vector3:
	return at + Vector3(-0.4 + 0.13 * k, SceneThings.GRATE + 0.02, 0.01 * (k % 3) - 0.01)


## One sardine on its side, its head to +z.
func _sardine(t: ToyMesh) -> void:
	var silver := ToyMesh.paint(cache, "silver", SILVER, 0.25, 0.5)
	var dark := ToyMesh.paint(cache, "back", BACK, 0.35, 0.3)
	var burnt := ToyMesh.paint(cache, "char", CHAR, 0.9)
	t.ball(silver, 0.15, Vector3.ZERO, Vector3(0.28, 0.2, 1.0), 12)  # coord-ok: a shape
	t.ball(dark, 0.14, Vector3(-0.012, 0.008, 0.0), Vector3(0.2, 0.2, 1.0), 12)  # coord-ok: a shape
	t.ball(burnt, 0.008, Vector3(0.012, 0.03, 0.11), Vector3.ONE, 6)
	for z: float in [-0.05, 0.0, 0.05]:
		t.box(burnt, Vector3(0.07, 0.005, 0.008), Vector3(0.0, 0.029, z))  # coord-ok: a size
	for x: float in [-1.0, 1.0]:
		var fin := Basis(Vector3.UP, x * 0.5)
		t.box(dark, Vector3(0.03, 0.01, 0.08), Vector3(x * 0.018, 0.0, -0.17), fin)  # coord-ok: a size
