class_name Surprises
extends Node3D
## A surprise every quarter of a minute or so (docs/specs/street-life.md,
## Surprises): swifts come screaming down the street, a football rolls out of
## nowhere, somebody blows soap bubbles or throws a paper plane off a balcony,
## a sheet comes off its line. One at a time, never the same twice running, and
## none in the rain. Reads the world, never writes it.

const GAP := Vector2(11.0, 19.0)  # s between one and the next
const AGAIN := 2.0  # s, when there was no room for it
const HEARD := 30.0  # m
const TURNS := 1.2  # 1/s, how fast it learns which way the dog goes
const VOICES := 3
const AHEAD := 6.0  # m, where a balcony is best
const PICK := 4  # one of the nearest so many
const SOON := 3.0  # s between two, when one kind is asked for
const LONGEST := 0.05  # s, a step

var acts: Array[Surprise] = []
var now: Surprise = null
var wait := 8.0
var only := ""  # the kind asked for (--surprise), "" for all of them

var _bag: Array[Surprise] = []
var _last: Surprise = null
var _rng := RandomNumberGenerator.new()
var _way := Vector3.ZERO
var _was := Vector3.INF
var _players: Array[AudioStreamPlayer3D] = []
var _voice := 0


func bind(layout: Layout) -> void:
	_rng.seed = absi(layout.style.hash()) + 11
	for a in acts:
		remove_child(a)
		a.free()
	acts.clear()
	_add("ball", SurpriseBall.new())
	_add("bubbles", SurpriseBubbles.new())
	_add("plane", SurprisePlane.new())
	_add("sheet", SurpriseSheet.new())
	if layout.season == "":  # swifts are in Africa from August to April
		_add("swifts", SurpriseSwifts.new())
	var grid := SolidGrid.new(layout.solids)
	for a in acts:
		a.grid = grid
		a.rng = _rng
		a.heard = _play
		a.visible = false
	_bag.clear()
	now = null
	_last = null
	_was = Vector3.INF
	while _players.size() < VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = AudioBuses.EFFECTS
		p.max_distance = HEARD
		p.unit_size = 7.0
		add_child(p)
		_players.append(p)


## `balconies` are where the neighbors come out (Neighbors).
func update(
	dt: float, dogs: Array[DogSim], balconies: Array[Transform3D], raining := false
) -> void:
	if dogs.is_empty() or dt <= 0.0:
		return
	_learn(dogs[0].position, dt)
	if now != null:
		skip(dt, dogs)
		if now == null:
			wait = _rng.randf_range(GAP.x, GAP.y) if only == "" else SOON
		return
	wait -= dt
	if wait > 0.0 or raining:
		return
	if _bag.is_empty():
		_fill_bag()
	var next: Surprise = _bag.pop_back() if only == "" else named(only)
	if next == null:
		return
	if not begin(next, dogs[0].position, balconies):
		wait = AGAIN


func begin(a: Surprise, dog: Vector3, balconies: Array[Transform3D]) -> bool:
	var from := Transform3D(Basis.IDENTITY, dog)
	if a.from_balcony():
		var seen: Array[Transform3D] = []
		var eye := get_viewport().get_camera_3d() if is_inside_tree() else null
		for b in balconies:
			if Neighbors.can_be_seen(b, dog, eye):
				seen.append(b)
		if seen.is_empty():
			return false
		var before := dog + _way * AHEAD
		seen.sort_custom(
			func(p: Transform3D, q: Transform3D) -> bool:
				return p.origin.distance_squared_to(before) < q.origin.distance_squared_to(before)
		)
		from = seen[_rng.randi() % mini(PICK, seen.size())]
	if not a.start(dog, _way.normalized() if _way.length() > 0.2 else Vector3.FORWARD, from):
		return false
	if now != null:
		now.visible = false
	now = a
	_last = a
	a.visible = true
	return true


## The one that is on, `time` s further; long times in short steps, or things miss
## each other.
func skip(time: float, dogs: Array[DogSim]) -> void:
	while now != null and time > 0.0:
		if not now.step(minf(time, LONGEST), dogs):
			now.visible = false
			now = null
		time -= LONGEST


func named(kind: String) -> Surprise:
	for a in acts:
		if a.name == kind:
			return a
	return null


func _add(kind: String, a: Surprise) -> void:
	a.name = kind
	acts.append(a)
	add_child(a)


func _fill_bag() -> void:
	_bag = acts.duplicate()
	for i in range(_bag.size() - 1, 0, -1):
		var j := _rng.randi() % (i + 1)
		var kept := _bag[i]
		_bag[i] = _bag[j]
		_bag[j] = kept
	if _bag[-1] == _last:
		_bag.reverse()


## Which way she is going, a moment averaged; the camera's when she stands.
func _learn(at: Vector3, dt: float) -> void:
	if _was.is_finite():
		var gone := (at - _was) / dt
		gone.y = 0.0
		if gone.length() < 0.3 and is_inside_tree() and get_viewport().get_camera_3d() != null:
			gone = -get_viewport().get_camera_3d().global_basis.z
			gone.y = 0.0
		_way = _way.lerp(gone.limit_length(1.0), minf(1.0, dt * TURNS))
	_was = at


func _play(sound: String, at: Vector3) -> void:
	if not is_inside_tree() or _players.is_empty():
		return
	_voice = (_voice + 1) % _players.size()
	var p := _players[_voice]
	p.stream = StreetSynth.of(sound)
	p.position = at
	p.pitch_scale = _rng.randf_range(0.94, 1.08)
	p.play()
