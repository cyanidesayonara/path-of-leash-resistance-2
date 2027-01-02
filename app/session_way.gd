class_name SessionWay
extends Node
## Where you are and where to go (docs/specs/hud-wayfinding.md): tells the banner the
## street and the small map where everybody is, and finds the way to the next thing to
## do. The way is found again only when the dog has left it or its end has moved.

const SPAN := 60.0  # m across the map
const TWO := 1.5  # of the gap between two dogs: both stay on it
const OFF := 4.0  # m from the way before another is looked for
const MOVED := 3.0  # m, the same for what it leads to
const AGAIN := 0.5  # s between two looks for one
const STAY := 12.0  # m nearer another goal must be to take over
const THERE := 2.5  # m

var map: StreetMap
var small := MiniMap.new()
var goal := -1  # the one it leads to; -1 for none, or the walk's end
var way := PackedVector2Array()
var _end := Vector3.INF
var _wait := 0.0
var _place := ""
var _sess: Session


func _init(sess: Session) -> void:
	_sess = sess


static func mount(sess: Session) -> void:
	sess.place_banner = PlaceBanner.new()
	sess.add_child(sess.place_banner)
	sess.add_child(SessionWay.new(sess))


func _ready() -> void:
	map = StreetMap.of(_sess.layout)
	small.set_plan(map.picture, map.bounds, StreetMap.BACK)
	add_child(small)


func _process(dt: float) -> void:
	var w := _sess.world
	if w == null or w.dogs.is_empty() or _sess.camera == null:
		small.visible = false
		return
	var dog := w.dogs[0].position
	_place = map.label_at(dog, _place)
	if _sess.place_banner != null:
		_sess.place_banner.set_place(_place)
	small.visible = is_shown()
	if not small.visible:
		return
	_wait -= dt
	_lead(w, dog)
	_draw(w)


func is_shown() -> bool:
	var s := _sess
	if map.places.is_empty() or (s.settings != null and not s.settings.small_map):
		return false
	if s.title_screen != null and s.title_screen.visible:
		return false
	var away := s.photo_mode.active or s.flythrough.active or s.camera.overview.share() > 0.0
	return not away


## What is left to do and where, by goal.
static func to_do(w: SimWorld) -> Dictionary[int, Vector3]:
	var out: Dictionary[int, Vector3] = {}
	if w.mission == null or w.mission.state != MissionSim.State.PLAYING:
		return out
	for i in w.mission.mission.goals.size():
		if w.mission.done[i] == 0:
			var at := Scents.whereabouts(w.mission.mission.goals[i], w)
			if at.is_finite():
				out[i] = at
	return out


## The goal to lead to from `from`: a lesson's turn, else the nearest, and `was` unless
## another is much nearer.
static func next(w: SimWorld, all: Dictionary[int, Vector3], from: Vector3, was: int) -> int:
	if (
		w.mission != null
		and w.mission.mission.goals.any(func(g: MissionGoal) -> bool: return g.hint != "")
	):
		var now := w.mission.lesson()
		return now if all.has(now) else -1
	var best := was if all.has(was) else -1
	var gap := from.distance_to(all[best]) - STAY if best >= 0 else INF
	for i in all:
		var far := from.distance_to(all[i])
		if far < gap:
			gap = far
			best = i
	return best


func _lead(w: SimWorld, dog: Vector3) -> void:
	var all := to_do(w)
	goal = next(w, all, dog, goal)
	var end := all[goal] if goal >= 0 else Vector3.INF
	if all.is_empty() and w.mission != null and w.mission.state == MissionSim.State.PLAYING:
		if not w.humans.is_empty() and not w.humans[0].route.is_empty():
			end = w.humans[0].route[-1]  # nothing left but to walk on
	small.marks.others.clear()
	for i in all:
		if i != goal:
			small.marks.others.append(Vector2(all[i].x, all[i].z))
	if not end.is_finite():
		way.clear()
		_end = end
		return
	var left := StreetMap.left_of(way, Vector2(dog.x, dog.z), OFF)
	if left.size() > 1 and _end.is_finite() and _end.distance_to(end) < MOVED:
		way = left
	elif _wait <= 0.0:
		_wait = AGAIN
		_end = end
		way = map.way(dog, end)


func _draw(w: SimWorld) -> void:
	var m := small.marks
	m.dogs.clear()
	m.humans.clear()
	var mid := Vector2.ZERO
	for d in w.dogs:
		var at := Vector2(d.position.x, d.position.z)
		m.dogs.append(Transform2D(Vector2(d.facing.x, d.facing.z), Vector2.ZERO, at))
		mid += at / w.dogs.size()
	for h in w.humans:
		m.humans.append(Vector2(h.position.x, h.position.z))
	var span := SPAN
	for d in m.dogs:
		span = maxf(span, d.origin.distance_to(mid) * 2.0 * TWO)
	m.way = way
	m.goal = Vector2(_end.x, _end.z) if _end.is_finite() else Vector2.INF
	var ahead := -_sess.camera.global_basis.z
	var flat := Vector2(ahead.x, ahead.z)
	small.turn(mid, flat.normalized() if flat.length() > 0.01 else Vector2(0.0, -1.0), span)
	var far := StreetMap.long(way) if _end.is_finite() else -1.0
	small.set_far(far if far > THERE else -1.0)
