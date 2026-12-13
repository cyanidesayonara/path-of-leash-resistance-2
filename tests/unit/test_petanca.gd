extends TestCase
## Petanca and El Barri (backlog 33, docs/specs/el-barri.md): boule rolls
## toward the jack, dog boop kicks it away and counts, boop mission goal
## completes, and el_barri.json loads clean against gracia_loop.json.

const EL_BARRI := "res://data/missions/el_barri.json"


func test_petanca_rolls_and_dog_boops_it() -> void:
	var p := PetancaSim.new(Vector3(10.0, 0.15, 10.0), Vector3(22.0, 0.15, 10.0))
	p.pause = SimClock.DT
	var dog := DogSim.new()
	dog.position = Vector3(10.0, 0.15, 25.0)
	var dogs: Array[DogSim] = [dog]
	for _t in roundi(1.0 * SimClock.HZ):
		p.step(dogs, SimClock.DT)
	check(p.boule.x > 13.0, "boule rolled toward the jack (x=%.2f)" % p.boule.x)
	# Put the dog right beside the boule facing +z: she boops it off course.
	dog.position = p.boule + Vector3(0.0, 0.0, -0.3)
	dog.facing = Vector3(0.0, 0.0, 1.0)
	p.step(dogs, SimClock.DT)
	check_eq(p.boops, 1, "counted one boop")
	check(p.vel.z > 3.0, "boule kicked sideways (vz=%.2f)" % p.vel.z)
	# Immediate next tick does not double-count.
	p.step(dogs, SimClock.DT)
	check_eq(p.boops, 1, "boop cooldown prevents double count")


func test_el_barri_mission_loads_audits_and_tracks_boop_goal() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(EL_BARRI, r)
	check_eq(r.errors, [] as Array[String], "el_barri loads")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	check_eq(m.goals.size(), 6, "six goals in El Barri")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "all routes clear")
	var w := SimWorld.new(1, 1, lay)
	check(w.petanca != null, "gracia_loop has petanca court")
	w.start_mission(m)
	var h0 := w.state_hash()
	w.dogs[0].position = w.petanca.boule + Vector3(0.0, 0.0, -0.25)
	w.dogs[0].facing = Vector3(0.0, 0.0, 1.0)
	w.step([InputFrame.make(Vector2.ZERO)])
	check(w.state_hash() != h0, "petanca state is in state_hash")
	check_eq(w.petanca.boops, 1, "dog booped the boule in the mission")
	check(w.mission.goals_done() >= 1, "boop goal checked off")
