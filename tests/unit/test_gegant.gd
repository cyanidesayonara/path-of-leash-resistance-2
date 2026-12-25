extends TestCase
## Festa de Gràcia: El Gegant and overhead garlands (backlog 35,
## docs/specs/festa-de-gracia.md).

const FESTA := "res://data/missions/festa_de_gracia.json"


func test_gegant_telegraphs_twirls_drops_rosette_and_bumps() -> void:
	var g := GegantSim.new([Vector3(50.0, 0.15, 270.0), Vector3(70.0, 0.15, 270.0)])
	g.timer = 0.2
	var dog := DogSim.new()
	dog.position = Vector3(50.0, 0.15, 285.0)
	var dogs: Array[DogSim] = [dog]
	var humans: Array[HumanSim] = []
	var ropes: Array[RopeSim] = []
	# Cross timer -> 0.8 s telegraph WARN.
	for _t in roundi(0.3 * SimClock.HZ):
		g.step(dogs, humans, ropes, SimClock.DT)
	check_eq(g.state, GegantSim.State.WARN, "telegraphs before twirling")
	# Past 0.8 s -> enters TWIRL and drops a rosette.
	for _t in roundi(0.8 * SimClock.HZ):
		g.step(dogs, humans, ropes, SimClock.DT)
	check_eq(g.state, GegantSim.State.TWIRL, "twirling after 0.8 s telegraph")
	check(g.rosette_active, "dropped a rosette when twirling")
	# Dog runs to rosette -> snatches it.
	dog.position = g.rosette_pos
	g.step(dogs, humans, ropes, SimClock.DT)
	check_eq(g.rosettes, 1, "snatched the rosette")
	check(not g.rosette_active, "rosette cleared after snatch")
	# Dog steps into twirling skirt -> bump counted once.
	dog.position = g.pos + Vector3(0.5, 0.0, 0.0)
	g.step(dogs, humans, ropes, SimClock.DT)
	g.step(dogs, humans, ropes, SimClock.DT)
	check_eq(g.bumps, 1, "twirl bump counted once with cooldown")


func test_festa_mission_loads_audits_and_has_garlands() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(FESTA, r)
	check_eq(r.errors, [] as Array[String], "festa_de_gracia loads")
	var m: Mission = got[0]
	var lay: Layout = got[1]
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "all routes clear")
	var garlands := 0
	for s in lay.solids:
		if s.kind.id == "garland":
			garlands += 1
	check(garlands >= 3, "overhead garlands placed (%d)" % garlands)
	var w := SimWorld.new(1, 1, lay)
	check(w.gegant != null, "gracia_loop has El Gegant")
	w.start_mission(m)
	var h0 := w.state_hash()
	w.gegant.rosettes += 1
	check(w.state_hash() != h0, "gegant is in state_hash")
	w.mission.step(w)
	check(w.mission.goals_done() >= 1, "rosette mission goal completed")
