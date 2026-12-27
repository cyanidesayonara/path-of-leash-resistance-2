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


func test_la_geganta_dances_beside_him_at_the_festa_only() -> void:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(FESTA, r)
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	check(not w.gegant.paired(), "alone on any other day")
	w.start_mission(m)
	var g := w.gegant
	check(g.paired(), "and with her at the Festa")
	var dogs: Array[DogSim] = []
	var humans: Array[HumanSim] = []
	var ropes: Array[RopeSim] = []
	var near := INF
	var hit := ""
	for _t in roundi(70.0 * SimClock.HZ):
		g.step(dogs, humans, ropes, SimClock.DT)
		near = minf(near, g.pos.distance_to(g.partner))
		for s in lay.solids:
			var gap := (g.partner - s.center).abs() - s.half
			if s.top() > g.partner.y + 0.3 and s.center.y - s.half.y < g.partner.y + 3.0:
				if maxf(gap.x, gap.z) < GegantSim.RADIUS:
					hit = s.id
	check(near > 2.0 * GegantSim.SKIRT_RADIUS, "their skirts never meet (%.2f m)" % near)
	check_eq(hit, "", "and she walks through nothing")
	var bodies: Array[Vector4] = []
	g.append_bodies(bodies)
	check_eq(bodies.size(), 2, "a leash goes round either of them")
	var dog := DogSim.new()
	dog.position = g.partner
	g.state = GegantSim.State.TWIRL
	g.timer = 1.0
	g.step([dog] as Array[DogSim], humans, ropes, SimClock.DT)
	check_eq(g.bumps, 1, "and her skirt bumps as his does")


func test_the_band_goes_with_the_giants() -> void:
	var at := 0
	for n in FestaSynth.TUNE:
		if n.x > 0:
			var under := n.x - FestaSynth.third_below(n.x)
			check(under == 3 or under == 4, "a third under %d" % n.x)
		at += n.y
	check_eq(at % FestaSynth.BAR, 0, "whole bars, so that it loops")
	var band := FestaSynth.grallers()
	check_eq(band.loop_mode, AudioStreamWAV.LOOP_FORWARD, "it plays on")
	check_near(band.get_length(), at * FestaSynth.EIGHTH, 0.01, "as long as it is written")
	var got := MissionFiles.load_mission(FESTA, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	check(FestaAudio.open(w) == null, "no band on an ordinary day")
	w.start_mission(m)
	var a := FestaAudio.open(w)
	var near := a.follow(w.gegant, w.gegant.pos, 0.1)
	var far := a.follow(w.gegant, w.gegant.pos + Vector3(80.0, 0.0, 0.0), 0.1)
	check(near > 0.5 and is_zero_approx(far), "our own music gives way only beside them")
	a.free()
