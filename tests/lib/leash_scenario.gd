class_name LeashScenario
extends RefCounted
## Scripted leash play on the test street (docs/specs/leash.md, Measuring
## it): each scenario sets up one or two pairs and steers the dogs tick by
## tick from the world's state, the way a player would, while a LeashProbe
## per pair measures what the leash does. The matrix test asserts on the
## numbers; tools/leash_lab.gd prints them and writes the traces.

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15
const LAP_RADIUS := 1.0  # m round a post
const ORBIT := 1.6  # m round a person
const HEEL := Vector3(-1.2, 0.0, 0.8)  # m from the human, behind and to the right
## Every scenario, in report order.
const ALL: Array[String] = [
	"heel",
	"circle_human",
	"circle_human_still",
	"lamp_pass",
	"whirl_ccw",
	"whirl_cw",
	"whirl_then_play",
	"whirl_twice",
	"bollard_weave",
	"snub_lamp",
	"pair_cross",
]

var name := ""
var seconds := 10.0
var world: SimWorld
var probes: Array[LeashProbe] = []
var _layout: Layout
var _phase := 0
var _swept := 0.0
var _last := 0.0
var _clock := 0.0
var _center := Vector3.ZERO


func _init(p_name: String, keep_trace := false) -> void:
	name = p_name
	_layout = LayoutFiles.load_layout(STREET, DataReader.new())
	var pairs := 2 if name == "pair_cross" else 1
	world = SimWorld.new(7, pairs, _layout)
	for i in pairs:
		probes.append(LeashProbe.new(i, keep_trace))
	_setup()
	for p in probes:
		p.start(world)


func run() -> void:
	for _t in roundi(seconds * SimClock.HZ):
		var inputs := _inputs()
		world.step(inputs)
		_clock += SimClock.DT
		for i in probes.size():
			probes[i].sample(world, inputs[i])


func _setup() -> void:
	var walk := _walk_east()
	match name:
		"heel":
			seconds = 12.0
			_place(0, _anchor("spawn_human"), walk, _anchor("spawn_human") + HEEL)
		"circle_human":
			seconds = 12.0
			_place(0, _anchor("spawn_human"), walk, _anchor("spawn_human") + Vector3(0, 0, ORBIT))
		"circle_human_still":
			seconds = 10.0
			var at := _anchor("spawn_human")
			_place(0, at, [] as Array[Vector3], at + Vector3(0, 0, ORBIT))
		"lamp_pass", "snub_lamp":
			seconds = 10.0
			_center = _post("lamp_s1")
			var from := _center + Vector3(-3.0, 0.0, 1.0)
			var to: Array[Vector3] = [_center + Vector3(20.0, 0.0, 1.0)]
			_place(0, from, to, _center + Vector3(0, 0, LAP_RADIUS))
		"whirl_ccw", "whirl_cw", "whirl_then_play", "whirl_twice":
			seconds = 16.0 if name == "whirl_twice" else 10.0
			_center = _post("lamp_s1")
			var at := _center + Vector3(-3.0, 0.0, 1.0)
			_place(0, at, [] as Array[Vector3], _center + Vector3(0, 0, LAP_RADIUS))
		"bollard_weave":
			seconds = 14.0
			_place(0, _anchor("spawn_human"), walk, _anchor("spawn_human") + HEEL)
		"pair_cross":
			seconds = 12.0
			_place(0, _anchor("spawn_human"), walk, _anchor("spawn_human") + HEEL)
			var other := _anchor("spawn_human") + Vector3(2.5, 0.0, 0.0)
			var walk1: Array[Vector3] = []
			for p in walk:
				walk1.append(p + Vector3(2.5, 0.0, 0.0))
			_place(1, other, walk1, other + Vector3(0.0, 0.0, -ORBIT))
		_:
			push_error("no leash scenario %s" % name)
	_last = _angle(world.dogs[0].position, _center)


func _inputs() -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	for i in world.dogs.size():
		out.append(InputFrame.make(Vector2.ZERO))
	var dog := world.dogs[0]
	var human := world.humans[0]
	match name:
		"heel", "pair_cross":
			out[0] = InputFrame.make(_toward(dog, human.position + HEEL))
			if name == "pair_cross":
				out[0] = _pair_cross(out[0])
		"circle_human", "circle_human_still":
			if _clock < 7.0:
				out[0] = InputFrame.make(_lap(dog, human.position, ORBIT, 1.0))
			else:
				out[0] = InputFrame.make(_toward(dog, human.position + HEEL))
		"lamp_pass":
			if _laps(dog) < 1.5:
				out[0] = InputFrame.make(_lap(dog, _center, LAP_RADIUS, 1.0))
			else:
				out[0] = InputFrame.make(_toward(dog, human.position + HEEL))
		"snub_lamp":
			if _laps(dog) < 1.0:
				out[0] = InputFrame.make(_lap(dog, _center, LAP_RADIUS, 1.0))
			else:
				out[0] = InputFrame.make(Vector2.ZERO, InputFrame.Act.PLANT)
		"whirl_ccw", "whirl_cw":
			out[0] = InputFrame.make(_whirl_input(dog, 1.0 if name == "whirl_ccw" else -1.0))
		"whirl_then_play":
			if _phase < 2:
				out[0] = InputFrame.make(_whirl_input(dog, 1.0))
				if world.whirls[0].state == WhirlSim.State.COOLDOWN:
					_phase = 2
			else:
				out[0] = InputFrame.make(_lap(dog, human.position, ORBIT, -1.0))
		"whirl_twice":
			out[0] = InputFrame.make(_twice(dog))
		"bollard_weave":
			out[0] = InputFrame.make(_weave(dog, human))
	return out


## Laps the post 1.5 times, then pulls east: what arms a whirl.
func _whirl_input(dog: DogSim, dir: float) -> Vector2:
	if _phase == 0 and _laps(dog) < 1.5:
		return _lap(dog, _center, LAP_RADIUS, dir)
	_phase = maxi(_phase, 1)
	return Vector2(1.0, 0.0)


## A whirl, then back to the post for a second one once the cooldown ends.
func _twice(dog: DogSim) -> Vector2:
	var st := world.whirls[0].state
	match _phase:
		0:
			var v := _whirl_input(dog, 1.0)
			_phase = 0 if _laps(dog) < 1.5 else 1
			return v
		1:
			if st == WhirlSim.State.COOLDOWN:
				_phase = 2
			return Vector2(1.0, 0.0)
		2:
			if st == WhirlSim.State.IDLE:
				_phase = 3
				_swept = 0.0
				_last = _angle(dog.position, _center)
			return Vector2(1.0, 0.0)
		3:
			var flat := Vector2(dog.position.x - _center.x, dog.position.z - _center.z)
			if flat.length() > LAP_RADIUS + 0.4:
				_last = _angle(dog.position, _center)
				return _toward(dog, _center + Vector3(0, 0, LAP_RADIUS))
			if _laps(dog) < 1.5:
				return _lap(dog, _center, LAP_RADIUS, 1.0)
			_phase = 4
	return Vector2(1.0, 0.0)


## Weaves round the three bollards, then heels.
func _weave(dog: DogSim, human: HumanSim) -> Vector2:
	var marks: Array[Vector3] = []
	var off := 0.6
	for id: String in ["bollard_1", "bollard_2", "bollard_3"]:
		var b := _post(id)
		marks.append(b + Vector3(0.0, 0.0, off))
		off = -off
	if _phase < marks.size():
		var goal := marks[_phase]
		if _flat(dog.position - goal).length() < 0.3:
			_phase += 1
		return _toward(dog, goal)
	return _toward(dog, human.position + HEEL)


## Dog 0 runs two laps round the other pair's human, then heels.
func _pair_cross(heel: InputFrame) -> InputFrame:
	if _clock < 1.0 or _clock > 7.0:
		return heel
	var dog := world.dogs[0]
	return InputFrame.make(_lap(dog, world.humans[1].position, ORBIT * 0.8, 1.0))


func _laps(dog: DogSim) -> float:
	var now := _angle(dog.position, _center)
	_swept += wrapf(now - _last, -PI, PI)
	_last = now
	return absf(_swept) / TAU


func _place(i: int, human_at: Vector3, route: Array[Vector3], dog_at: Vector3) -> void:
	world.humans[i].start(human_at, route)
	world.dogs[i].position = dog_at
	world.ropes[i].reset(world.dogs[i].collar(), world.humans[i].hand())


func _walk_east() -> Array[Vector3]:
	var from := _anchor("spawn_human")
	return [from + Vector3(30.0, 0.0, 0.0)] as Array[Vector3]


func _anchor(id: String) -> Vector3:
	return _layout.anchor(id)


func _post(id: String) -> Vector3:
	var s := _layout.solid(id)
	return Vector3(s.center.x, SIDEWALK_Y, s.center.z)


static func _lap(dog: DogSim, c: Vector3, radius: float, dir: float) -> Vector2:
	var to := _flat(dog.position - c)
	if to.length() < 1e-3:
		return Vector2(1.0, 0.0)
	var tangent := Vector2(-to.y, to.x).normalized() * dir
	var radial := to.normalized() * (radius - to.length()) * 2.0
	return (tangent + radial).limit_length(1.0)


static func _toward(dog: DogSim, goal: Vector3) -> Vector2:
	var d := _flat(goal - dog.position)
	if d.length() < 0.15:
		return Vector2.ZERO
	return d.limit_length(1.0) if d.length() < 1.0 else d.normalized()


static func _angle(p: Vector3, c: Vector3) -> float:
	return atan2(p.z - c.z, p.x - c.x)


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
