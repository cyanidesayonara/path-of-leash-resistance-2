class_name LooseDogs
extends Node3D
## Two dogs off their leashes on the dogs' beach (docs/specs/badalona.md), and two on
## the green by the red bridge: one
## runs, the other is after it, over the sand and into the sea and out again, and
## then it is the other's turn. They run round whoever is in the way. Drawing only.

## Each place with two: its corners are the anchors NAME_a and NAME_b.
const PLACES: Array[String] = ["dogs_play", "green_play"]
const PAIR: Array[String] = ["corgi", "podenco", "mutt"]  # two nobody here is playing as
const DRAWN := 70.0  # m
const RUN := 4.6  # m/s
const WET := 0.55  # of it, swimming
const PULL := 9.0  # m/s^2
const ROOM := 1.7  # m they keep from everybody
const TURNS := 11.0  # s before the other one is chased
const REST := 2.6  # s they stand about between two chases

var _place := PLACES[0]
var _sea: SwimSea
var _ground := 0.0
var _bodies: Array[DogBody] = []
var _at := PackedVector3Array()
var _speed := PackedVector3Array()
var _area := Rect2()
var _walls: Array[Solid] = []
var _time := 0.0


func _init(p_place := PLACES[0]) -> void:
	_place = p_place


func bind(world: SimWorld, layout: Layout, taken: Array[String]) -> void:
	_sea = world.solid_grid.sea
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_bodies.clear()
	_walls.clear()
	var here := layout.anchors
	visible = here.has(_place + "_a") and here.has(_place + "_b")
	if not visible:
		return
	var a: Vector3 = here[_place + "_a"]
	_ground = a.y
	var b: Vector3 = here[_place + "_b"]
	_area = Rect2(a.x, a.z, b.x - a.x, b.z - a.z)
	for s in world.solids:
		var on := Vector2(s.center.x, s.center.z)
		if s.kind.shape != KindRecord.Shape.GROUND and _area.grow(1.0).has_point(on):
			_walls.append(s)
	_at = PackedVector3Array([_goal(0.0), _goal(0.0) + Vector3(2.0, 0.0, 1.0)])
	_speed = PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	for id in PAIR:
		if _bodies.size() == 2 or id in taken:
			continue
		var body := DogBody.new()
		add_child(body)
		body.build(id)
		_bodies.append(body)


func draw(dt: float, others: PackedVector3Array) -> void:
	if not visible or _bodies.size() < 2 or others.is_empty():
		return
	var near := Vector2(others[0].x, others[0].z).distance_to(_area.get_center()) < DRAWN
	for body in _bodies:
		body.visible = near
	if not near:
		return
	_time += dt
	var turn := floori(_time / TURNS)
	var resting := fmod(_time, TURNS) > TURNS - REST
	for i in 2:
		var first := i == turn % 2
		var aim := _goal(_time) if first else _at[1 - i] - _speed[1 - i].normalized() * 0.9
		_go(i, aim, resting, others, dt)
		_show(i, resting, dt)


## Where the one in front is heading, round and across the beach, no faster than
## it can run: else it cuts every corner and never gets wet.
func _goal(t: float) -> Vector3:
	var x := 0.5 + 0.46 * sin(t * 0.27)
	var z := 0.45 + 0.45 * sin(t * 0.33 + 0.8)
	return Vector3(_area.position.x + _area.size.x * x, 0.0, _area.position.y + _area.size.y * z)


func _go(i: int, aim: Vector3, resting: bool, others: PackedVector3Array, dt: float) -> void:
	var p := _at[i]
	var to := (aim - p) * Vector3(1.0, 0.0, 1.0)
	var fast := RUN * lerpf(1.0, WET, _bodies[i].water)
	var want := Vector3.ZERO if resting else to.limit_length(1.0) * fast
	for o in others:
		want += _away(p, o, ROOM) * fast * 1.6
	want += _away(p, _at[1 - i], 0.7) * fast
	_speed[i] = _speed[i].move_toward(want.limit_length(fast * 1.2), PULL * dt)
	p += _speed[i] * dt
	p = Collide.push_out(_walls, p, DogSim.RADIUS, DogSim.HEIGHT)
	p.x = clampf(p.x, _area.position.x, _area.end.x)
	p.z = clampf(p.z, _area.position.y, _area.end.y)
	p.y = _ground
	if _sea != null:
		p.y = _sea.stand(p, SwimSea.DOG_DRAUGHT)
		_bodies[i].water = _sea.depth(p, SwimSea.DOG_DRAUGHT)
	_at[i] = p


func _show(i: int, resting: bool, dt: float) -> void:
	var body := _bodies[i]
	var going := _speed[i].length()
	body.position = _at[i]
	if going > 0.3:
		var to := atan2(-_speed[i].x, -_speed[i].z)
		body.rotation.y += angle_difference(body.rotation.y, to) * (1.0 - exp(-9.0 * dt))
	body.speed = going
	body.alert = resting
	body.tick(dt)


static func _away(p: Vector3, o: Vector3, room: float) -> Vector3:
	var off := (p - o) * Vector3(1.0, 0.0, 1.0)
	var d := off.length()
	return off / maxf(d, 0.01) * (1.0 - d / room) if d < room else Vector3.ZERO
