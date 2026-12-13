extends TestCase
## Dog business on the plaza (docs/specs/dog-business.md), with inputs
## only: a dog trots up to the centre lamp and sniffs it and marks it, and
## a human walking off drags her away mid-mark, which empties it.

const TIER := "full"  # run_tests.sh --fast skips this file

const PLAZA := "res://data/layouts/placa_del_sol.json"
## The dog starts this far east of the lamp; her human stands further off.
const DOG_START := Vector3(2.0, 0.0, 0.0)
const HUMAN_START := Vector3(3.5, 0.0, 0.0)
## How near the lamp's edge she stops walking (inside DogBusiness.REACH).
const STOP_GAP := 0.38  # m


func _world() -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "the plaza loads")
	return SimWorld.new(1, 1, lay)


static func _lamp(w: SimWorld) -> Solid:
	for s in w.solids:
		if s.id == "lamp_centre":
			return s
	return null


## Puts the dog at `dog` and the human at `human` walking to `going` (or
## standing, when it is empty), the leash laid straight between them.
static func _place(w: SimWorld, dog: Vector3, human: Vector3, going: Array[Vector3]) -> void:
	w.dogs[0].position = dog
	w.dogs[0].velocity = Vector3.ZERO
	w.humans[0].start(human, going)
	w.reset_leash(0)


func test_a_dog_trots_to_the_lamp_and_sniffs_and_marks_it() -> void:
	var w := _world()
	var lamp := _lamp(w)
	var ground := Vector3(lamp.center.x, w.dogs[0].position.y, lamp.center.z)
	_place(w, ground + DOG_START, ground + HUMAN_START, [] as Array[Vector3])
	var steps := 0
	while Collide.gap(lamp, w.dogs[0].position) > STOP_GAP and steps < 600:
		var to := lamp.center - w.dogs[0].position
		w.step([InputFrame.make(Vector2(to.x, to.z).normalized())])
		steps += 1
	check(steps < 600, "she reached the lamp")
	var ticks := 0
	while w.business.sniffs == 0 and ticks < 240:
		w.step([InputFrame.make(Vector2.ZERO, InputFrame.Act.SNIFF)])
		ticks += 1
	check_eq(w.business.sniffs, 1, "she sniffed it")
	var took := ticks / float(SimClock.HZ)
	check(
		absf(took - DogBusiness.SNIFF_TIME) < 0.2,
		"in about %.1f s (%.2f)" % [DogBusiness.SNIFF_TIME, took]
	)
	for _t in roundi(1.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO, InputFrame.Act.MARK)])
	check_eq(w.business.marks, 1, "she marked it")
	check(w.business.done_at(lamp, DogBusiness.Act.MARK), "the lamp is marked")
	check(w.business.bladder[0] < 1.0, "from her bladder")


func test_a_human_walking_off_drags_her_away_mid_mark() -> void:
	var w := _world()
	var lamp := _lamp(w)
	var ground := Vector3(lamp.center.x, w.dogs[0].position.y, lamp.center.z)
	var dog := ground + Vector3(lamp.radius() + DogSim.RADIUS + 0.02, 0.0, 0.0)
	# At the end of the reel, so the leash stretches taut within the mark.
	var human := dog + Vector3(RopeSim.REST, 0.0, 0.0)
	_place(w, dog, human, [human + Vector3(20.0, 0.0, 0.0)] as Array[Vector3])
	var most := 0.0
	for _t in roundi(3.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO, InputFrame.Act.MARK)])
		most = maxf(most, w.business.progress[0])
	check(most > 0.2, "the mark began (%.2f s)" % most)
	check_eq(w.business.marks, 0, "and never finished")
	var dragged := w.dogs[0].position.distance_to(dog)
	check(dragged > 1.0, "she was dragged %.1f m" % dragged)
