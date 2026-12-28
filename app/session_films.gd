class_name SessionFilms
extends Node
## A boss's two films in live play (docs/specs/bosses.md): it wakes before
## the first step, and it is settled a moment after it is. A fight taken up
## again at a part, or walked again with R, does not wake it twice.

const AFTER := 0.9  # s from the last boop to its film
const DIR := "res://data/cutscenes/%s_%s.json"
## A film staged here is written in the layout's own coordinates.
const WORLD := "world"
## The walk's option that names the walk whose first film has been seen.
const WOKE := "woke"

var _sess: Session
var _boss_view: Node3D
var _wait := AFTER


static func open(sess: Session, boss_view: Node3D) -> void:
	var out := SessionFilms.new()
	out._sess = sess
	out._boss_view = boss_view
	out.name = "Films"
	sess.add_child(out)
	if sess.world.boss is SweeperSim:
		out._wait = 0.0
		return  # a chase has no film of its own yet
	if sess.progress == null:
		return  # a drive, a shot or a replay
	if sess.world.boss.part() == 1 and sess.options.get(WOKE, "") != sess.mission_path:
		out._play("wakes")
	if sess.world.boss.settled():
		out._wait = 0.0


func _process(delta: float) -> void:
	if _wait <= 0.0 or _sess.progress == null or _sess.menus_freeze():
		return
	if not _sess.world.boss.settled():
		return
	_wait -= delta
	if _wait <= 0.0:
		_play("settled")


func _play(which: String) -> void:
	var id := _sess.mission_path.get_file().get_basename()
	SessionUi.play_film(_sess, DIR % [id, which], {})


## Where `film` plays in this walk, or null when it has a set of its own;
## says why when the walk has no such place.
static func stage_of(sess: Session, film: Cutscene) -> FilmStage:
	if film.stage == "":
		return null
	if film.stage != WORLD and not sess.layout.anchors.has(film.stage):
		printerr("cutscene: no anchor %s in this walk for %s" % [film.stage, film.id])
		return null
	var off: Array[Node3D] = [sess.view, sess.rope_view, sess.crowd_view, sess.pigeons]
	off.append(sess.dog_vfx)
	off.append(sess.place_labels)
	var mine := sess.get_node_or_null("Films") as SessionFilms
	if mine != null:
		off.append(mine._boss_view)
		if mine._boss_view is GatView:
			var cat: GatView = mine._boss_view
			off.append(cat.statue)
		elif mine._boss_view is DracView:
			var drac: DracView = mine._boss_view
			off.append(drac.statue)
	var at := Vector3.ZERO if film.stage == WORLD else sess.layout.anchor(film.stage)
	return FilmStage.of(at, sess.view.breed_name, off)
