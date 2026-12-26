extends TestCase
## Santa Coloma (docs/specs/santa-coloma.md): its walks load and its map
## audits clean, everybody and the leash climb its stairs, and the domino
## slam knocks a phone unless its owner is kept away from the table.

const TIER := "full"  # plays the stairs and builds the town
const WALKS: Array[String] = ["walk", "back", "far"]
const FIRST := "res://data/missions/santa_coloma_walk.json"
const PLAIN := "res://data/layouts/montjuic.json"
const TABLE := "domino_placa"
const ROOM := 2.0  # m round a table's middle


func _layout() -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/santa_coloma.json", DataReader.new())


func _world() -> SimWorld:
	var w := SimWorld.new(3, 1, _layout())
	var got := MissionFiles.load_mission(FIRST, DataReader.new())
	var mission: Mission = got[0]
	w.start_mission(mission)
	return w


func _foot(s: Solid) -> Vector3:
	return Vector3(s.center.x, s.bottom(), s.center.z)


## At heel, in nobody's way.
func _heel(w: SimWorld) -> InputFrame:
	var to := w.humans[0].position - w.dogs[0].position
	var near := Vector2(to.x, to.z).length() < 1.5
	return InputFrame.make(Vector2.ZERO if near else Vector2(to.x, to.z).normalized(), 0)


func test_the_walks_load_and_the_map_audits_clean() -> void:
	for walk in WALKS:
		var r := DataReader.new()
		MissionFiles.load_mission("res://data/missions/santa_coloma_%s.json" % walk, r)
		check_eq(r.errors, [] as Array[String], "santa_coloma_%s loads" % walk)
	var lay := _layout()
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "layout audit")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "route audit")
	built.free()


func test_every_corner_of_every_walk_stands_on_its_ground() -> void:
	var lay := _layout()
	for id: String in lay.anchors:
		var at := lay.anchors[id]
		if id.begins_with("cam_"):
			continue
		var floor_at := Collide.floor_y(lay.solids, at + Vector3.UP * 0.1, -9.0)
		check_near(floor_at, at.y, 0.01, "%s is on the ground" % id)


func test_everybody_climbs_the_hill_leash_and_all() -> void:
	var w := _world()
	var bottom := w.humans[0].position.y
	var most := 0.0
	var deep := 0.0
	for t in SimClock.HZ * 220:
		var was := w.humans[0].position.y
		var held := BotTraffic.hold_back(w)
		var frames: Array[InputFrame] = [_heel(w) if held == null else held]
		w.step(frames)
		most = maxf(most, absf(w.humans[0].position.y - was))
		if t % 6 == 0:
			for at: Vector3 in [w.humans[0].position, w.dogs[0].position]:
				deep = maxf(deep, Collide.buried(w.solids, at))
		for p in w.ropes[0].points:
			check(is_finite(p.y), "the leash holds together")
		if w.humans[0].position.y - bottom > 9.5:
			break
	check(w.humans[0].position.y - bottom > 9.5, "they are at the lookout")
	check(w.dogs[0].position.y - bottom > 7.0, "and she is with them")
	check(most <= Collide.STEP_UP, "one step at a time, not %.2f m" % most)
	check(deep <= 0.001, "nobody's feet go into a step, not %.2f m" % deep)


## Santtu, 2026-12-25, of a picture of the stair up to the lookout: "They're
## swallowed by the stairs." The picture's script had put them in it.
func test_a_spot_inside_a_stair_is_known_for_one() -> void:
	var lay := _layout()
	var spot := Vector3(74.0, 17.11, 33.24)  # coord-ok
	var deep := Collide.buried(lay.solids, spot)
	check(deep > Collide.STEP_UP, "too deep to step out of: %.2f m" % deep)
	var up := spot + Vector3.UP * deep
	check_near(Collide.buried(lay.solids, up), 0.0, 1e-4, "on top of it, it stands")
	check_near(Collide.floor_y(lay.solids, up, -9.0), up.y, 1e-4, "on the step itself")


func test_nobody_falls_off_a_terrace() -> void:
	var lay := _layout()
	var from: Dictionary[String, Vector3] = {
		"the garden": Vector3.BACK * 48.5 + Vector3.RIGHT * 55.0,
		"the lookout": Vector3.BACK * 34.5 + Vector3.RIGHT * 55.0,
	}
	for place in from:
		var p := from[place]
		p.y = Collide.floor_y(lay.solids, p + Vector3.UP * 20.0, 0.0)
		var top := p.y
		for _t in 200:
			p += Vector3.BACK * 0.05
			p = Collide.push_out(lay.solids, p, DogSim.RADIUS, DogSim.HEIGHT)
			p.y = Collide.floor_y(lay.solids, p, p.y)
		check_near(p.y, top, 0.01, "its wall keeps a dog on %s" % place)


func test_left_alone_the_slam_catches_them_and_held_off_it_does_not() -> void:
	for held: bool in [false, true]:
		var w := _world()
		var sim := w.domino
		var lay := _layout()
		var i := DominoSim.tables_of(lay).find(_foot(lay.solid(TABLE)))
		check(i >= 0, "the square has its table")
		# near enough to be there before the first gag stops them
		w.humans[0].position = lay.anchors["route_3"] + Vector3.FORWARD * 2.5
		w.humans[0].next = 4
		w.dogs[0].position = w.humans[0].position + Vector3.BACK
		w.reset_leash(0)
		for _t in SimClock.HZ * 20:
			var act := BotTraffic.hold_back(w) if held else null
			var frames: Array[InputFrame] = [act if act != null else _heel(w)]
			w.step(frames)
			if sim.state[i] == DominoSim.State.SLAMMED:
				break
		check_eq(sim.state[i], DominoSim.State.SLAMMED, "down it came (held %s)" % held)
		check_eq(sim.knocks[0], 0 if held else 1, "knocks, held %s" % held)
		check_eq(w.mission.cracks[0], sim.knocks[0], "a crack for a knock")
		check_eq(sim.saves, 1 if held else 0, "saves, held %s" % held)


func test_a_table_plays_on_until_somebody_is_near_and_rests_after() -> void:
	var w := _world()
	var sim := w.domino
	var far := sim.tables[0] + Vector3.BACK * DominoSim.NOTICE * 1.5
	var near := sim.tables[0] + Vector3.BACK * (DominoSim.REACH + 0.4)
	w.humans[0].position = far
	sim.step(w, SimClock.DT)
	check_eq(sim.state[0], DominoSim.State.PLAYING, "nobody to show off to")
	check(sim.gap(0, near + Vector3.UP * 3.0) == INF, "nor anybody a level up")
	w.humans[0].position = near
	sim.step(w, SimClock.DT)
	check_eq(sim.state[0], DominoSim.State.RAISED, "up it goes")
	for _t in int(DominoSim.RAISE_TIME * SimClock.HZ) + 1:
		sim.step(w, SimClock.DT)
	check_eq(sim.saves, 1, "out of reach is a save")
	for _t in int(DominoSim.REST * 0.5) * SimClock.HZ:
		sim.step(w, SimClock.DT)
	check_eq(sim.state[0], DominoSim.State.SLAMMED, "they shuffle first")


func test_nothing_stands_where_the_players_sit() -> void:
	var lay := _layout()
	for t in DominoSim.tables_of(lay):
		for s in lay.solids:
			if s.kind.id == DominoSim.KIND or not s.kind.is_solid() or s.top() < t.y + 0.1:
				continue
			var room := Collide.push_out([s] as Array[Solid], t, ROOM, 1.3).distance_to(t)
			check_near(room, 0.0, 0.01, "%s is clear of the table at %s" % [s.id, t])


func test_a_goal_needs_what_it_asks_for() -> void:
	var lay := LayoutFiles.load_layout(PLAIN, DataReader.new())
	var r := DataReader.new()
	MissionGoal.from_dict({"id": "f", "kind": "domino", "label": "x"}, lay, "goal", r)
	check(not r.errors.is_empty(), "a map without a table cannot ask for a slam")


func test_the_view_follows_the_sim() -> void:
	var w := _world()
	var view := DominoView.new()
	view.bind(w)
	check_eq(view.tables.size(), w.domino.tables.size(), "a table each")
	var low := view.arms[0].position.y
	w.domino.state[0] = DominoSim.State.RAISED
	w.domino.state_t[0] = DominoSim.RAISE_TIME * 0.6
	view.draw(0.0)
	check(view.arms[0].position.y > low + 0.2, "his arm is up")
	view.free()


func test_a_step_is_drawn_climbed_not_jumped() -> void:
	var stair := StairEase.new()
	var dt := 1.0 / 60.0
	check_near(stair.ease_in(Vector3.ZERO, dt).y, 0.0, 1e-6, "on the flat, where it stands")
	var up := Vector3.UP * 0.16
	var first := stair.ease_in(up, dt).y
	check(first > 0.0 and first < 0.08, "a frame after the step, not half up it")
	for _k in 30:
		first = stair.ease_in(up, dt).y
	check_near(first, up.y, 0.002, "and up it in half a second")
	check_near(stair.ease_in(Vector3.UP * 9.0, dt).y, 9.0, 1e-6, "a teleport is no stair")
