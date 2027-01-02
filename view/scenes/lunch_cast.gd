class_name LunchCast
extends SceneCast
## The fisherman asleep over his rod, his sandwich on its paper beside him, and
## the gull who has seen it (LunchScene).

const GULL := 0.27  # of La Gavina
const HIGH := 5.0  # m she comes down from
const SEAT := 0.44  # m
const MAN := {"hair_color": 5, "top": 3, "top_color": 0, "bottoms": 0, "height": 2, "build": 3}
const CRATE := Color("#3f7fa8")
const SLAT := Color("#5a9cc4")
const PAPER := Color("#f2ecdc")
const BREAD := Color("#c98d4a")
const CRUMB := Color("#f0d9a8")
const TOMATO := Color("#c8402e")
const ROD := Color("#2f3a40")

var gull: GullBody
var _food: MeshInstance3D
var _says: Speech
var _snores: Speech
var _squawk: AudioStreamPlayer3D
var _munch: AudioStreamPlayer3D
var _off := Vector3.ZERO
var _was := -1
var _ate := 0
var _t := 0.0


func draw(dt: float) -> void:
	var s: LunchScene = world.scenes.all["lunch"]
	_t += dt
	_hush(_says, dt)
	if s.phase != _was:
		_begin(s)
	_food.visible = s.phase != LunchScene.Phase.GONE
	var awake := s.phase == LunchScene.Phase.THANKS
	var man := people[0]
	man.expression = "grin" if awake else "asleep"
	man.look_at_point = Vector3.INF
	if awake:
		_watch(man)
	man.tick(dt)
	_snores.visible = not awake and fmod(_t, 4.4) < 1.8
	_fly(s, dt)


func _fly(s: LunchScene, dt: float) -> void:
	var leaving := s.phase in [LunchScene.Phase.OFF, LunchScene.Phase.GONE, LunchScene.Phase.THANKS]
	gull.visible = s.down() or (leaving and s.t < LunchScene.LANDING * 1.5)
	if not gull.visible:
		return
	var to := s.at - s.gull
	gull.rotation.y = atan2(-to.x, -to.z)
	gull.position = s.gull
	match s.phase:
		LunchScene.Phase.LAND:
			var up := 1.0 - s.t / LunchScene.LANDING
			gull.position += (s.from - s.at).normalized() * 3.0 * up + Vector3.UP * HIGH * up * up
			gull.act("fly" if up > 0.15 else "stand", dt)
		LunchScene.Phase.HOP:
			gull.position.y += absf(sin(s.t * 9.0)) * 0.09
			gull.act("stand", dt)
		LunchScene.Phase.PECK:
			gull.act("low", dt)
		_:
			gull.rotation.y = atan2(-_off.x, -_off.z)
			gull.position += _off * 3.4 * s.t + Vector3.UP * 2.6 * s.t * (1.0 + s.t)
			gull.act("beat", dt)


func _begin(s: LunchScene) -> void:
	_was = s.phase
	_off = (s.from - s.at).normalized()
	match s.phase:
		LunchScene.Phase.LAND, LunchScene.Phase.OFF:
			_play(_squawk)
		LunchScene.Phase.GONE:
			_play(_munch)
		LunchScene.Phase.THANKS:
			_play(_squawk)
			_say(_says, "Bon gos! Molt bé!")
	var had := 0
	for n in s.ate:
		had += n
	if had > _ate:
		_off = Vector3.UP
	_ate = had


func _build() -> void:
	var s: LunchScene = world.scenes.all["lunch"]
	var at := s.places["fisherman"]
	var turn := facing(at, at + Vector3.LEFT)  # to the water
	var man := _person(at + Vector3.UP * (SEAT - 0.54 + HumanBody.SIT_DROP), turn, MAN)
	man.seated = true
	man.leash_hand = Vector3(0.14, 0.62, -0.34)
	man.other_hand = Vector3(-0.12, 0.62, -0.3)
	var t := ToyMesh.new()
	var blue := ToyMesh.paint(cache, "crate", CRATE, 0.7)
	var slat := ToyMesh.paint(cache, "slat", SLAT, 0.7)
	t.box(blue, Vector3(0.44, SEAT, 0.44), Vector3.UP * SEAT * 0.5)
	for k in 3:
		t.box(slat, Vector3(0.47, 0.07, 0.47), Vector3.UP * (0.08 + 0.15 * k))
	_thing(t, at)
	var rod := ToyMesh.new()
	var black := ToyMesh.paint(cache, "rod", ROD, 0.4, 0.2)
	var hand := Vector3(-0.34, 0.66, -0.1)
	rod.tube(black, PackedVector3Array([hand, hand + Vector3(-1.9, 0.9, 0.0)]), 0.014, 6)
	_thing(rod, at)
	_food = _thing(_sandwich(), s.at)
	_says = Speech.open(self, Speech.Kind.SAY, "", at + Vector3.UP * 1.5)
	_snores = Speech.open(self, Speech.Kind.SOUND, "Zzz", at + Vector3.UP * 1.5)
	gull = GullBody.new()
	gull.scale = Vector3.ONE * GULL
	add_child(gull)
	_squawk = _sound(BossSynth.squawk(), s.at, -8.0)
	_squawk.pitch_scale = 1.5
	_munch = _sound(SoundSynth.munch(), s.at, 0.0)


## Bread with tomato, as long as his forearm, on the paper it came in.
func _sandwich() -> ToyMesh:
	var t := ToyMesh.new()
	var paper := ToyMesh.paint(cache, "paper", PAPER, 0.9)
	var bread := ToyMesh.paint(cache, "bread", BREAD, 0.8)
	var sheet := Vector3(0.62, 0.012, 0.4)  # coord-ok: a size
	t.box(paper, sheet, Vector3.UP * 0.008, Basis(Vector3.UP, 0.3))
	var long := Vector3(1.0, 0.34, 0.42)  # coord-ok: a shape
	t.ball(bread, 0.24, Vector3.UP * 0.06, long, 14)
	var crumb := ToyMesh.paint(cache, "crumb", CRUMB, 0.9)
	t.ball(crumb, 0.238, Vector3.UP * 0.085, long * Vector3(1.0, 0.4, 1.0), 14)
	var tomato := ToyMesh.paint(cache, "tomato", TOMATO, 0.5)
	t.ball(tomato, 0.242, Vector3.UP * 0.1, long * Vector3(1.0, 0.25, 1.05), 14)
	t.ball(bread, 0.24, Vector3.UP * 0.135, long * Vector3(1.0, 0.95, 1.0), 14)
	return t
