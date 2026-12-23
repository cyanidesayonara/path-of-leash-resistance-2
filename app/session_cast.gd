class_name SessionCast
extends Node3D
## The dogs waiting to be met in a walk's barri (docs/specs/meeting-dogs.md):
## seats them, notices a meeting, saves it and says so. A dog who is on the
## leash is not also waiting. Runs on the sim's ticks, so it stands still
## when the walk does.

const NODE := "Cast"
const CARD_TIME := 5.0  # s, two lines to read on the move

var waiting: Array[WaitingDog] = []
var _meetings: Array[Meeting] = []
var _rows: Array[Dictionary] = []
var _sess: Session
var _tick := 0


static func of(sess: Session) -> SessionCast:
	return sess.get_node_or_null(NODE) as SessionCast


static func start(sess: Session, layout_path: String) -> SessionCast:
	var r := DataReader.new()
	var out := SessionCast.new()
	out.name = NODE
	out._sess = sess
	out._tick = sess.world.tick
	for d in CastFiles.on_layout(layout_path, r):
		var at: Vector2 = d["at"]
		var foot := Vector3(at.x, 0.0, at.y)
		foot.y = Collide.floor_y(sess.layout.solids, foot + Vector3.UP, sess.layout.ground_y)
		var dog := WaitingDog.new()
		out.add_child(dog)
		dog.seat(str(d["id"]), foot, out._street(foot), sess.layout.solids)
		out.waiting.append(dog)
		out._rows.append(d)
		out._meetings.append(Meeting.new(foot))
	if not r.errors.is_empty():
		printerr("cast: ", r.errors[0])
	sess.add_child(out)
	out._look_round()
	return out


## How many of the dogs of `station`'s barri are still to be met.
static func unmet_at(station: String, saved: SaveProgress) -> int:
	var n := 0
	for d in CastFiles.all(DataReader.new()):
		if d["station"] == station and not saved.has_met(str(d["id"])):
			n += 1
	return n


## How many have been met on this walk.
func met_count() -> int:
	return _meetings.filter(func(m: Meeting) -> bool: return m.done).size()


## The nearest point of any walk's route: she watches who goes by.
func _street(from: Vector3) -> Vector3:
	var best := from + Vector3.BACK
	var gap := INF
	for prefix in _sess.layout.route_names():
		if prefix.begins_with("crowd") or prefix.begins_with("hazard"):
			continue
		var pts := _sess.layout.route(prefix)
		for i in pts.size() - 1:
			var p := Geometry3D.get_closest_point_to_segment(from, pts[i], pts[i + 1])
			if p.distance_to(from) < gap:
				gap = p.distance_to(from)
				best = p
	return best


func _process(_delta: float) -> void:
	if _sess.world == null or _sess.world.tick == _tick:
		return
	var dt := (_sess.world.tick - _tick) * SimClock.DT
	_tick = _sess.world.tick
	advance(maxf(dt, 0.0))


func advance(dt: float) -> void:
	_look_round()
	var dogs := PackedVector3Array()
	for d in _sess.world.dogs:
		dogs.append(d.position)
	for i in waiting.size():
		if waiting[i].visible and _meetings[i].step(_sess.world, dt):
			_met(i)
		waiting[i].update(dt, dogs)


## Who is on a leash is not waiting, and an unmet dog has a smell.
func _look_round() -> void:
	var strangers := PackedVector3Array()
	for dog in waiting:
		dog.visible = not _sess.view.breed_names.has(dog.breed)
		if dog.visible and _sess.progress != null and not _sess.progress.has_met(dog.breed):
			strangers.append(dog.position)
	_sess.view.scents.strangers = strangers


func _met(i: int) -> void:
	waiting[i].dance()
	var id := waiting[i].breed
	if _sess.progress == null or not _sess.progress.record_met(id, _sess.save_path):
		return
	if _sess.llista_run != null:
		var b := DogBreeds.breed(id)
		var title := "%s, %s" % [b["name"], Words.t(str(b["breed"])).to_lower()]
		var hello: String = _rows[i]["hello"]
		_sess.llista_run.toast.show_card(
			"YOU HAVE MET",
			title,
			"%s\n%s" % [Words.t(hello), Words.t("B: change who is on the leash")],
			CARD_TIME
		)
