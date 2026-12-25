class_name SessionHome
extends RefCounted
## The films at home (docs/specs/cutscenes.md, At home): what happens in the
## piso between walks. One at most on the way from the results card to the
## map, each once a save, never on a walk that already showed a stamp's.

const DIR := "res://data/cutscenes/%s.json"
const LOST := "cracked"
## Each film, and how many different walks must be finished before it.
const AFTER: Dictionary[String, int] = {"home": 1, "mug": 3, "nap": 6}
## Set on a session whose walk has played a film over its results.
const FILMED := "filmed"


## The film for somebody coming home with `p`, or "".
static func next(p: SaveProgress, lost: bool) -> String:
	if lost:
		return "" if p.films.has(LOST) else LOST
	var walked := p.finished_walks().size()
	for id in AFTER:
		if walked >= AFTER[id] and not p.films.has(id):
			return id
	return ""


## Leaves the results card for the map, by way of home when there is a film.
static func leave(sess: Session) -> void:
	var filmed := sess.has_meta(FILMED)
	if filmed:
		sess.remove_meta(FILMED)
	var m := sess.world.mission
	if not filmed and sess.progress != null and sess.driver == null and m != null:
		var id := next(sess.progress, m.state == MissionSim.State.FAILED)
		if id != "" and not is_instance_valid(sess.film):
			sess.progress.record_film(id, sess.save_path)
			SessionUi.play_film(sess, DIR % id, {})
			if is_instance_valid(sess.film):
				sess.film.finished.connect(func(_skipped: bool) -> void: _to_map(sess))
				return
	_to_map(sess)


static func _to_map(sess: Session) -> void:
	SessionUi.toggle_overlay(sess, "map")
