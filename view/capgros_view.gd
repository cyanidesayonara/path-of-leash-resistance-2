class_name CapgrosView
extends Node3D
## The big-heads of the Festa Major, as CapgrosSim has them (docs/specs/
## festa-de-gracia.md): they hop as they go, raise the broom at a dog, and
## when a leash sits one down the head goes on round. Reads the sim only.

const LOOKS: Array[Dictionary] = [
	{"hoodie": 6, "trousers": 0, "skin": 0, "shoes": 4},
	{"hoodie": 1, "trousers": 1, "skin": 2, "shoes": 4},
	{"hoodie": 3, "trousers": 2, "skin": 1, "shoes": 4},
]
const NECK := Vector3(0.0, 0.07, 0.0)  # of the big head, on their own
const HOP := 0.11  # m
const HOPS := 1.5  # m along the ground a hop
const TURN := 9.0  # 1/s
const ROUND := PI * 0.94  # rad, how far a head goes round
const SPIN := 13.0  # 1/s, a head's spring
const DAMP := 3.2  # 1/s
const HOLD := Vector3(0.32, 0.98, -0.2)  # the broom's hand
const RAISED := Vector3(0.3, 1.32, -0.24)
const OTHER := Vector3(-0.36, 1.05, -0.12)
const STRAW := Color("#d9b45c")
const WOOD := Color("#8a5a34")

var players: Array[HumanBody] = []
var heads: Array[CapgrosHead] = []
var _prev: Array[Vector3] = []
var _drawn: Array[Vector3] = []
var _went := PackedFloat64Array()
var _head_turn := PackedFloat64Array()
var _head_rate := PackedFloat64Array()
var _raise := PackedFloat64Array()
var _was := PackedByteArray()
var _voices: Array[AudioStreamPlayer3D] = []
var _time := 0.0


func bind(c: CapgrosSim) -> void:
	for i in CapgrosSim.COUNT:
		var one := HumanBody.new()
		add_child(one)
		one.build(LOOKS[i].merged({"hair": 7, "hair_color": 0, "face": 0, "glasses": 0, "cans": 0}))
		one.empty_hands()
		FestaBand._kerchief(one)
		for part in one.face.get_children():
			if part is Node3D:
				(part as Node3D).visible = false
		var head := CapgrosHead.new(i as CapgrosHead.Who)
		head.position = NECK
		one.face.add_child(head)
		var grip: Node3D = one.arms[1][2]
		grip.add_child(_broom())
		one.position = c.at[i]
		var voice := AudioStreamPlayer3D.new()
		voice.bus = AudioBuses.EFFECTS
		voice.unit_size = 5.0
		voice.max_distance = 28.0
		one.add_child(voice)
		players.append(one)
		heads.append(head)
		_voices.append(voice)
	for list: PackedFloat64Array in [_went, _head_turn, _head_rate, _raise]:
		list.resize(CapgrosSim.COUNT)
	_was = c.state.duplicate()
	before_step(c)
	_drawn.assign(c.at)


func before_step(c: CapgrosSim) -> void:
	_prev.assign(c.at)


func draw(c: CapgrosSim, alpha: float, dt: float) -> void:
	_time += dt
	for i in players.size():
		var one := players[i]
		var at := _prev[i].lerp(c.at[i], alpha)
		var went := at - _drawn[i]
		went.y = 0.0
		_drawn[i] = at
		_went[i] += went.length()
		var sits := c.state[i] == CapgrosSim.State.SIT
		if c.state[i] != _was[i]:
			_hear(i, c.state[i], _was[i])
			_was[i] = c.state[i]
		if went.length() > 0.002 and not sits:
			var way := atan2(-went.x, -went.z)
			one.rotation.y = lerp_angle(one.rotation.y, way, 1.0 - exp(-TURN * dt))
		var up := 0.0 if sits else HOP * absf(sin(_went[i] / HOPS * PI))
		one.position = at + Vector3.UP * up
		one.mood = HumanBody.Mood.FALLEN if sits else HumanBody.Mood.WALK
		one.speed = 0.0 if sits or dt <= 0.0 else minf(went.length() / dt, CapgrosSim.CHASE_SPEED)
		one.eyes_up = true
		_hands(one, i, c.state[i], dt)
		_head(i, sits, dt)
		one.tick(dt, went.length())


## The broom goes up at a dog, and swings there.
func _hands(one: HumanBody, i: int, state: int, dt: float) -> void:
	var want := 1.0 if state == CapgrosSim.State.CHASE else 0.0
	_raise[i] = lerpf(_raise[i], want, 1.0 - exp(-8.0 * dt))
	var swing := sin(_time * 11.0 + i) * 0.14 * _raise[i]
	if state == CapgrosSim.State.SIT:
		one.leash_hand = Vector3(0.36, 0.22, -0.1)
		one.other_hand = Vector3(-0.36, 0.2, -0.05)
		return
	one.leash_hand = HOLD.lerp(RAISED, _raise[i]) + Vector3(0.0, swing, -swing)
	var bounce := 0.12 * sin(_went[i] / HOPS * TAU)
	one.other_hand = OTHER + Vector3(0.0, bounce, bounce * 0.6)


## The neck is a rolled towel: the head goes round by itself, and stays there
## until its owner is up and turns it back.
func _head(i: int, sits: bool, dt: float) -> void:
	var want := ROUND if sits else 0.0
	var left := minf(dt, 0.1)
	while left > 0.0:  # small steps: a slow frame may not fling it off
		var h := minf(left, 0.01)
		left -= h
		_head_rate[i] += (SPIN * SPIN * (want - _head_turn[i]) - 2.0 * DAMP * _head_rate[i]) * h
		_head_turn[i] += _head_rate[i] * h
	heads[i].rotation.y = _head_turn[i]


func _hear(i: int, now: int, was: int) -> void:
	var sound := ""
	if now == CapgrosSim.State.SIT:
		sound = "bonk"
	elif now == CapgrosSim.State.CHASE:
		sound = "rattle"
	elif was == CapgrosSim.State.CHASE:
		sound = "flump"
	if sound == "" or not _voices[i].is_inside_tree():
		return
	_voices[i].stream = StreetSynth.of(sound)
	_voices[i].play()


## A stick with straw tied to its end, held as a wand.
static func _broom() -> Node3D:
	var out := Node3D.new()
	var wood := SkinMesh.flat(WOOD, 0.7)
	var straw := SkinMesh.flat(STRAW, 0.95)
	var end := Vector3(0.0, 0.42, -0.42)
	Carved.limb(out, Vector3(0.0, -0.18, 0.18), end, 0.014, 0.014, wood)
	Carved.limb(
		out, end, end + Vector3(0.0, 0.05, -0.05), 0.03, 0.045, SkinMesh.flat(CapgrosHead.RED, 0.8)
	)
	for i in 9:
		var a := TAU * i / 8.0
		var wide := 0.0 if i == 8 else 0.075
		var off := Vector3(cos(a) * wide, sin(a) * wide * 0.7, sin(a) * wide * 0.7)
		Carved.limb(out, end + off * 0.35, end + Vector3(0.0, 0.2, -0.2) + off, 0.022, 0.014, straw)
	Carved.weld(out)
	return out
