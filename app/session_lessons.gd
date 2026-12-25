class_name SessionLessons
extends Node
## The first walk's teacher (docs/specs/first-walk.md): shows a trick once
## before asking for it, and again when it is taking a while. Reads the walk
## and never writes it, so its replay is the same without one.

const FIRST := 1.2  # s into the walk before the first showing
const AGAIN := 22.0  # s of trying before it is shown again
const SEEN := 9.0  # m from the pole

var ghost: DemoGhost
## The goal being shown, -1 for none.
var showing := -1
var _sess: Session
var _tick := 0
var _wait := FIRST


static func mount(sess: Session) -> void:
	if sess.world == null or sess.world.mission == null:
		return
	if not sess.world.mission.mission.lessons:
		return
	var l := SessionLessons.new()
	l._sess = sess
	l._tick = sess.world.tick
	sess.add_child(l)


func _process(delta: float) -> void:
	var world := _sess.world
	var ticks := world.tick - _tick
	_tick = world.tick
	if ticks <= 0:
		return
	var m := world.mission
	var now := m.lesson()
	if ghost != null:
		ghost.play(ticks, delta)
		if now != showing and ghost.demo.phase < DemoTrick.Phase.SWING:
			ghost.demo.phase = DemoTrick.Phase.OVER  # they have it already
		if ghost.gone():
			ghost.queue_free()
			ghost = null
			showing = -1
			_wait = AGAIN
	elif now >= 0 and _near(m.mission.goals[now].shown):
		_wait -= ticks * SimClock.DT
		if _wait <= 0.0:
			_show(now)
	if _sess.hud != null:
		_sess.hud.watching = showing >= 0


## Whether her dog is near enough to the pole to see it done.
func _near(pole: Solid) -> bool:
	return pole != null and _sess.world.dogs[0].position.distance_to(pole.center) < SEEN


func _show(goal: int) -> void:
	showing = goal
	var g := _sess.world.mission.mission.goals[goal]
	var demo := DemoTrick.new(_sess.layout, g.shown, _sess.world.humans[0].position)
	ghost = DemoGhost.new(demo, _sess.view.breed_name)
	add_child(ghost)
