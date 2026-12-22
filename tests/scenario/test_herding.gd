extends TestCase
## Bruna's herding (docs/specs/dog-traits.md): close by her human at a trot,
## she turns and hurries them, and in front she only leads.

const PLAZA := "res://data/layouts/gracia_loop.json"
const START := Vector3(62.0, 0.15, 279.0)


## Where her human went, against their straight walk, in 3 s.
class Walked:
	var on := 0.0
	var aside := 0.0
	var turned := 0.0  # rad, the most their facing left the route


func test_beside_them_she_turns_them() -> void:
	var bruna := _walk("gos", Vector3(0.0, 0.0, 1.0))
	check(bruna.aside < -1.2, "away from her side (%.2f m)" % bruna.aside)
	check(bruna.turned > 0.3, "and they face where they go (%.2f)" % bruna.turned)
	check(_walk("gos", Vector3(0.0, 0.0, -1.0)).aside > 1.2, "from the other side too")
	var millie := _walk("mutt", Vector3(0.0, 0.0, 1.0))
	check(absf(millie.aside) < 0.05, "Millie is only company (%.2f)" % millie.aside)


func test_behind_them_she_hurries_and_in_front_she_leads() -> void:
	var alone := _walk("gos", Vector3(0.0, 0.0, 6.0))
	check_near(alone.aside, 0.0, 0.05, "out of reach she does nothing")
	check(_walk("gos", Vector3(-1.0, 0.0, 0.0)).on > alone.on + 1.2, "hurried")
	for side: float in [-0.6, 0.0, 0.6]:
		var led := _walk("gos", Vector3(1.0, 0.0, side))
		check_near(led.on, alone.on, 0.05, "led from %.1f, no slower" % side)
		check_near(led.aside, 0.0, 0.05, "nor off their line")


## The bots' first walk stalled for twenty minutes: sliding along a wall they
## face into it, so a dog ahead of them down the street counted as beside.
func test_along_a_wall_ahead_is_where_they_go() -> void:
	var h := HumanSim.new()
	h.facing = Vector3(-0.88, 0.0, 0.47)
	h.position = Vector3(0.0, 0.0, 0.01)
	var give := Herding.onward(Vector3(0.0, 0.0, -0.9), h, Vector3.ZERO)
	check(give.length() < 1e-6, "she does not hold them up (%s)" % give)


func test_she_does_not_turn_them_into_a_lamppost() -> void:
	var w := _world("gos")
	var h := w.humans[0]
	var lamp := w.rope_obstacles.add_post(h.position + Vector3(1.0, 0.0, -0.75), 0.08, 4.0)
	h.nudge = Vector3(0.0, 0.0, -0.95)
	var was := h.position
	h.step(SimClock.DT, w.solid_grid)
	var walked := h.position
	Herding.step(w.dogs[0], h, w.autopilots[0], w, was, SimClock.DT)
	check_eq(h.position, walked, "toward it she lets them be")
	w.rope_obstacles.clear_post(lamp)
	Herding.step(w.dogs[0], h, w.autopilots[0], w, was, SimClock.DT)
	check(h.position.z < walked.z, "without it they give way")


func test_only_a_trot_herds() -> void:
	var h := HumanSim.new()
	var d := DogSim.new()
	DogKind.apply(d, "gos")
	d.position = Vector3(1.0, 0.0, 0.0)  # at their side: they face -z
	d.velocity = Vector3(0.0, 0.0, 3.0)
	check(Herding.press(d, h).x < -0.5, "at a trot they give way")
	d.velocity = Vector3(0.0, 0.0, DogSim.SPEED * DogSim.TURBO_MULT)
	check_eq(Herding.press(d, h), Vector3.ZERO, "a sprint past is not herding")
	d.velocity = Vector3.ZERO
	check_eq(Herding.press(d, h), Vector3.ZERO, "nor is standing there")
	d.velocity = Vector3(0.0, 0.0, 3.0)
	d.planted = true
	check_eq(Herding.press(d, h), Vector3.ZERO, "nor planting")


func test_nobody_herds_a_human_who_waits_or_is_down() -> void:
	var w := _world("gos")
	w.humans[0].nudge = Vector3.RIGHT
	w.humans[0].paused = true
	Herding.step(w.dogs[0], w.humans[0], w.autopilots[0], w, w.humans[0].position, SimClock.DT)
	check_eq(w.humans[0].nudge, Vector3.ZERO, "waiting")
	w.humans[0].paused = false
	w.humans[0].nudge = Vector3.RIGHT
	w.autopilots[0].trigger_fall(w.humans[0])
	Herding.step(w.dogs[0], w.humans[0], w.autopilots[0], w, w.humans[0].position, SimClock.DT)
	check_eq(w.humans[0].nudge, Vector3.ZERO, "down")


## `off` is where she keeps from them: x along their way, z beside it.
func _walk(kind: String, off: Vector3) -> Walked:
	var w := _world(kind)
	var h := w.humans[0]
	var out := Walked.new()
	for _t in 3 * SimClock.HZ:
		# held in her place by hand: this is about them, not her steering
		w.dogs[0].position = h.position + off
		w.dogs[0].velocity = Vector3(2.0, 0.0, 0.0)
		var before := h.position
		h.step(SimClock.DT, w.solid_grid)
		Herding.step(w.dogs[0], h, w.autopilots[0], w, before, SimClock.DT)
		check(before.distance_to(h.position) < 0.03, "no jumps")
		out.turned = maxf(out.turned, absf(atan2(h.facing.z, h.facing.x)))
	out.on = h.position.x - START.x
	out.aside = h.position.z - START.z
	return out


func _world(kind: String) -> SimWorld:
	var w := SimWorld.new(1, 1, LayoutFiles.load_layout(PLAZA, DataReader.new()))
	w.set_dog(0, kind)
	w.humans[0].start(START, [START + Vector3(20.0, 0.0, 0.0)])
	return w
