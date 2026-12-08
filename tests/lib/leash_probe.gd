class_name LeashProbe
extends RefCounted
## Measures how a leash behaves, tick by tick, for one pair in any scripted
## world (docs/specs/leash.md, Measuring it): what the leash does to the dog
## against her will, what it winds on, what it costs her in reach, and how
## the whirl and the tug go. `sample` after every world step; `summary` for
## the numbers a scenario asserts on; `trace` for the CSV a person reads.

## m round the human's axis the leash is followed from the hand: the body
## (RopeSim.HUMAN_BODY_RADIUS 0.28) and a little.
const WRAP_REACH := 0.45
## Turns of leash round a person's body that read as a tangle.
const TANGLE := 0.3
## Input at least this long counts as the dog going somewhere.
const INTENT := 0.5
## m from the post's axis a flung human stands once clear of it.
const CLEAR_OF_POST := 1.0
## Tension (m/s^2) at which the leash is pulling, not lying slack.
const TAUT := 2.0
## Reach lost below this (m) is the leash's own sag, not a wrap.
const REACH_SLACK := 0.25
## The leash's promises as limits on the summary (docs/specs/leash.md): the
## matrix test and every replay case hold them.
## s a run may show the leash around its own human: a tick or so while the
## hand catches up with a dog cutting behind.
const OWN_WRAP_TIME := 0.1
## m a run may pull the dog backwards against her input outside a yank.
const PULL_BACK := 0.15
## Turns around anyone else's body: under one, so it always slides off.
const OTHER_WRAP := 1.0
## s after a fling until the human is clear of leash, coil and post.
const UNTANGLE := 0.5
const TRACE_HEAD := (
	"tick,dog_x,dog_z,move_x,move_z,drag,held,back,human_x,human_z,human_drag,"
	+ "tension,length,stretch,reach_lost,contacts,coil,own_wrap,other_wrap,whirl,tug"
)

var pair := 0
var ticks := 0
## Meters the leash moved the dog that her own legs did not.
var dog_dragged := 0.0
## Of that, meters short of where she was asking to go: held back. A dog
## pulling her human along is held back; that is the tug, not a fault.
var dog_held := 0.0
## Meters she actually went backwards while asking to go forwards: pulled
## back, outside a yank (the human's correction, which is meant to).
var dog_pulled_back := 0.0
## Meters a yank pulled her back.
var dog_yanked := 0.0
## Meters the leash moved the human beyond their walk.
var human_dragged := 0.0
## Seconds with the leash round the human holding it, and the most turns.
var own_wrap_time := 0.0
var own_wrap_max := 0.0
## The most turns the leash made round anyone else's body (dogs and humans).
var other_wrap_max := 0.0
var other_wrap_time := 0.0
## Rope the dog cannot use: the reel less the straight line, while taut.
var reach_lost_max := 0.0
var reach_lost_time := 0.0
var tension_max := 0.0
var tension_sum := 0.0
var hard_time := 0.0  # s at or over TugSim.PATIENCE_HARD
var stretch_max := 0.0
var coil_max := 0.0  # turns round touched obstacles
var contact_time := 0.0
var whirls := 0
var flings := 0
var fling_speed_max := 0.0
var yanks := 0
## Seconds from a fling's end until the human is clear of their own leash,
## the coil is off and they stand CLEAR_OF_POST from the post; the wait so
## far when a run ends before that.
var untangle_worst := 0.0
var trace := PackedStringArray()

var _dog_last := Vector3.ZERO
var _human_last := Vector3.ZERO
var _whirl_last := WhirlSim.State.IDLE
var _tug_last := TugSim.Conv.CALM
var _since_fling := -1.0
var _post := Vector2.ZERO
var _keep_trace := false


func _init(p_pair: int, keep_trace := false) -> void:
	pair = p_pair
	_keep_trace = keep_trace


func start(world: SimWorld) -> void:
	_dog_last = world.dogs[pair].position
	_human_last = world.humans[pair].position
	_whirl_last = world.whirls[pair].state
	_tug_last = world.tugs[pair].state


## Call once after each world step with the input the dog had for it.
func sample(world: SimWorld, intent: InputFrame) -> void:
	var dt := SimClock.DT
	var dog := world.dogs[pair]
	var human := world.humans[pair]
	var rope := world.ropes[pair]
	var tug := world.tugs[pair]
	var whirl := world.whirls[pair]
	ticks += 1
	# The dog's step moves her by her velocity; anything past it is the leash
	# (and a wall, which is small and pushes her out, never along).
	var moved := _flat(dog.position - _dog_last)
	var own := Vector2(dog.velocity.x, dog.velocity.z) * dt
	var drag := Vector2.ZERO if dog.planted else moved - own
	var against := 0.0
	var back := 0.0
	if intent.move.length() >= INTENT and not dog.planted:
		var want := intent.move.normalized()
		against = maxf(0.0, -drag.dot(want))
		# Only the part of going backwards the leash accounts for: a dog
		# turning round carries on backwards a third of a meter by herself.
		back = minf(maxf(0.0, -moved.dot(want)), against)
	dog_dragged += drag.length()
	dog_held += against
	if tug.state == TugSim.Conv.YANK:
		dog_yanked += back
	else:
		dog_pulled_back += back
	var walked := _flat(human.position - _human_last)
	var walk := 0.0 if human.paused or human.arrived else HumanSim.WALK_SPEED * dt
	var h_drag := maxf(0.0, walked.length() - walk)
	human_dragged += h_drag
	_dog_last = dog.position
	_human_last = human.position
	var own_wrap := absf(body_wrap(rope, human))
	own_wrap_max = maxf(own_wrap_max, own_wrap)
	if own_wrap >= TANGLE:
		own_wrap_time += dt
	var other := _other_wrap(world)
	other_wrap_max = maxf(other_wrap_max, other)
	if other >= TANGLE:
		other_wrap_time += dt
	var lost := 0.0
	if tug.tension >= TAUT:
		lost = maxf(0.0, rope.rest - dog.collar().distance_to(human.hand()) - REACH_SLACK)
	reach_lost_max = maxf(reach_lost_max, lost)
	if lost > 0.0:
		reach_lost_time += dt
	tension_max = maxf(tension_max, tug.tension)
	tension_sum += tug.tension
	if tug.tension >= TugSim.PATIENCE_HARD:
		hard_time += dt
	stretch_max = maxf(stretch_max, rope.stretch)
	coil_max = maxf(coil_max, absf(rope.static_winding))
	if rope.contacts > 0:
		contact_time += dt
	var from_post := _flat(human.position).distance_to(_post)
	_events(whirl, tug, rope, own_wrap, from_post, dt)
	if not _keep_trace:
		return
	var nums: Array[float] = [
		dog.position.x,
		dog.position.z,
		intent.move.x,
		intent.move.y,
		drag.length(),
		against,
		back,
		human.position.x,
		human.position.z,
		h_drag,
		tug.tension,
		rope.length,
		rope.stretch,
		lost,
		rope.contacts,
		rope.static_winding,
		own_wrap,
		other,
	]
	var row := PackedStringArray([str(world.tick)])
	for v in nums:
		row.append("%.4f" % v)
	var whirl_name: String = WhirlSim.State.keys()[whirl.state]
	var tug_name: String = TugSim.Conv.keys()[tug.state]
	row.append(whirl_name)
	row.append(tug_name)
	trace.append(",".join(row))


func seconds() -> float:
	return ticks * SimClock.DT


## Every number, rounded for a report line.
func summary() -> Dictionary:
	var t := maxf(seconds(), SimClock.DT)
	return {
		"seconds": snappedf(seconds(), 0.01),
		"dog_dragged": snappedf(dog_dragged, 0.01),
		"dog_held": snappedf(dog_held, 0.01),
		"dog_pulled_back": snappedf(dog_pulled_back, 0.01),
		"dog_yanked": snappedf(dog_yanked, 0.01),
		"human_dragged": snappedf(human_dragged, 0.01),
		"own_wrap_max": snappedf(own_wrap_max, 0.01),
		"own_wrap_time": snappedf(own_wrap_time, 0.01),
		"other_wrap_max": snappedf(other_wrap_max, 0.01),
		"other_wrap_time": snappedf(other_wrap_time, 0.01),
		"reach_lost_max": snappedf(reach_lost_max, 0.01),
		"reach_lost_time": snappedf(reach_lost_time, 0.01),
		"tension_mean": snappedf(tension_sum / float(maxi(ticks, 1)), 0.01),
		"tension_max": snappedf(tension_max, 0.01),
		"hard_share": snappedf(hard_time / t, 0.01),
		"stretch_max": snappedf(stretch_max, 0.01),
		"coil_max": snappedf(coil_max, 0.01),
		"contact_share": snappedf(contact_time / t, 0.01),
		"whirls": whirls,
		"flings": flings,
		"fling_speed_max": snappedf(fling_speed_max, 0.01),
		"untangle_worst": snappedf(untangle_worst, 0.01),
		"yanks": yanks,
	}


func _events(
	whirl: WhirlSim, tug: TugSim, rope: RopeSim, own_wrap: float, from_post: float, dt: float
) -> void:
	var st := whirl.state
	if st != _whirl_last:
		if st == WhirlSim.State.WHIRLING:
			whirls += 1
		elif st == WhirlSim.State.FLUNG:
			flings += 1
			fling_speed_max = maxf(fling_speed_max, whirl.fling_vel.length())
		elif _whirl_last == WhirlSim.State.FLUNG:
			_since_fling = 0.0
			_post = whirl.pole_center
	_whirl_last = st
	if tug.state != _tug_last and tug.state == TugSim.Conv.YANK:
		yanks += 1
	_tug_last = tug.state
	if _since_fling >= 0.0:
		if own_wrap < TANGLE and absf(rope.static_winding) < 0.25 and from_post >= CLEAR_OF_POST:
			untangle_worst = maxf(untangle_worst, _since_fling)
			_since_fling = -1.0
		else:
			_since_fling += dt
			# Still tangled at the end of the run counts as the whole wait.
			untangle_worst = maxf(untangle_worst, _since_fling)


## The most turns this pair's leash makes round any body but its own human's
## (and its own dog's, which the collar leaves from).
func _other_wrap(world: SimWorld) -> float:
	var rope := world.ropes[pair]
	var most := 0.0
	for k in world.dogs.size():
		if k == pair:
			continue
		var d := world.dogs[k]
		most = maxf(most, _round(rope, d.position, RopeSim.DOG_BODY_RADIUS, 0.0))
	for k in world.humans.size():
		if k == pair:
			continue
		var h := world.humans[k]
		most = maxf(
			most, _round(rope, h.position, RopeSim.HUMAN_BODY_RADIUS, RopeObstacles.FEET_GAP)
		)
	return most


## The promises as expectations a ReplayCase reads ("metric op limit").
static func promises() -> Array[String]:
	return [
		"own_wrap_time <= %s" % OWN_WRAP_TIME,
		"dog_pulled_back <= %s" % PULL_BACK,
		"other_wrap_max < %s" % OTHER_WRAP,
		"untangle_worst <= %s" % UNTANGLE,
	]


## Turns the leash sweeps round its own human from the hand, above the feet
## (on the pavement it passes under the shoes, RopeObstacles.FEET_GAP), up to
## where it rests on a post (a coil round a post the human stands by is the
## post's).
static func body_wrap(rope: RopeSim, human: HumanSim) -> float:
	var feet := human.position.y + RopeSim.CLEARANCE + RopeObstacles.FEET_GAP
	var c := Vector2(human.position.x, human.position.z)
	return RopeWrap.from_end(rope.points, c, WRAP_REACH, feet, rope.touch)


static func _round(rope: RopeSim, at: Vector3, radius: float, gap: float) -> float:
	var reach := radius + RopeSim.CLEARANCE + 0.15
	var above := at.y + RopeSim.CLEARANCE + gap
	return absf(RopeWrap.about(rope.points, Vector2(at.x, at.z), reach, above))


static func _flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)
