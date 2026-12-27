extends TestCase
## Badalona (docs/specs/badalona.md): its walks load and its map audits clean,
## the firecrackers knock a phone unless its owner is kept out from under
## them, and the train runs by the clock alone.

const TIER := "full"  # plays the street and builds the town
const WALKS: Array[String] = ["walk", "back", "far", "port", "cremada"]
const FIRST := "res://data/missions/badalona_walk.json"
const PLAIN := "res://data/layouts/montjuic.json"


func _layout() -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/badalona.json", DataReader.new())


func _world() -> SimWorld:
	var w := SimWorld.new(3, 1, _layout())
	var got := MissionFiles.load_mission(FIRST, DataReader.new())
	var mission: Mission = got[0]
	w.start_mission(mission)
	return w


## Player 0 at `human`, her dog `behind` it on the way they came.
func _stand(w: SimWorld, human: Vector3, behind: float) -> void:
	w.humans[0].position = human
	w.dogs[0].position = human + Vector3.FORWARD * behind


func test_the_walks_load_and_the_map_audits_clean() -> void:
	for walk in WALKS:
		var r := DataReader.new()
		MissionFiles.load_mission("res://data/missions/badalona_%s.json" % walk, r)
		check_eq(r.errors, [] as Array[String], "badalona_%s loads" % walk)
	var lay := _layout()
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "layout audit")
	check_eq(LayoutAudit.routes(lay), [] as Array[String], "route audit")
	for part: String in ["WorksChimney", "Mouth_bad_station", "Piles_bad_pont", "OpenSea"]:
		check(built.find_child(part, true, false) != null, "%s is there" % part)
	var works := built.get_node("bad_works")
	for part: String in ["WorksChimney", "Name_bad_works_1"]:
		check(works.find_child(part, true, false) != null, "%s fades with the works" % part)
	built.free()


## Santtu, 2026-12-27: the pier belongs on the other side of town. Facing the
## sea, west is on the right.
func test_the_shore_is_in_its_real_order() -> void:
	var lay := _layout()
	var west := lay.anchor("place_mar").x
	for id: String in [
		"bad_bar_4", "bad_bar_1", "bad_works", "bad_pont", "bad_menjar", "bad_vermell", "bad_hotel"
	]:
		var x := lay.solid(id).center.x
		check(x < west, "%s is further west than what comes before it" % id)
		west = x
	var bridge := lay.solid("bad_vermell")
	var train := CoastTrain.new(CoastTrain.ends_of(lay))
	var roof := train.from.y + CoastLife.FOOT + CoastLife.CAR.y + 0.36
	check(bridge.bottom() - 0.38 > roof, "the train goes under the red bridge")


## Santtu, 2026-12-27: the line at street level, and the ways under it dug down.
func test_the_underpasses_go_down_under_the_line() -> void:
	var lay := _layout()
	var grid := SolidGrid.new(lay.solids)
	for k in 3:
		var deck := lay.solid("deck_%d/0" % k)
		check_near(deck.top(), lay.solid("bank_%d/0" % k).top(), 1e-6, "the line runs on over it")
		var which: String = ["p", "w", "e"][k]
		var under := lay.solid("bad_sota_%s" % which)
		check(deck.bottom() - under.top() > 2.4, "room for a tall human under it")
		for way: float in [-1.0, 1.0]:
			var at := Vector3(under.center.x, under.top(), under.center.z)
			for _step in 48:  # out by the steps, a quarter of a meter at a time
				at.z += way * 0.25
				at.y = Collide.floor_near(grid, at, -INF)
			check_near(at.y, 0.15, 1e-6, "and up to the street again")


## Santtu, 2026-12-27: "the train tracks are blocked". The underpasses' walls
## ran on across the line, higher than the rails.
func test_nothing_stands_on_the_tracks() -> void:
	var lay := _layout()
	var train := CoastTrain.new(CoastTrain.ends_of(lay))
	var over := {}
	for s in lay.solids:
		var across := absf(s.center.z - train.from.z) < s.half.z + CoastFurniture.TRACKS[1]
		var along := s.center.x + s.half.x > train.from.x and s.center.x - s.half.x < train.to.x
		var high := s.top() > train.from.y and s.bottom() < train.from.y + CoastLife.CAR.y
		if across and along and high and not s.kind.id in ["rail_bank", "rail_deck", "building"]:
			over[s.id] = true
	check_eq(over, {}, "the line is clear from end to end")


## Bars drawn as one long wall were the first thing he saw there.
func test_the_bars_stand_apart() -> void:
	var lay := _layout()
	for k in 3:
		var a := lay.solid("bad_bar_%d" % (k + 1))
		var b := lay.solid("bad_bar_%d" % (k + 2))
		check(b.center.x - b.half.x - a.center.x - a.half.x > 3.0, "room after bar %d" % (k + 1))


## Santtu, 2026-12-27: "it's raised, there's an incline".
func test_the_pier_is_up_a_ramp() -> void:
	var lay := _layout()
	var deck := lay.solid("bad_pont")
	check(deck.top() > lay.ground_y + 1.5, "high over the promenade")
	var step := PontPetroli.GRADE * 0.5
	var last := lay.solid(PontPetroli.RAMP + "_1").top() - step
	var n := 0
	for s in lay.solids:
		if PontPetroli.is_ramp(s.id):
			n += 1
			check_near(s.top() - last, step, 0.001, "slab %d" % n)
			last = s.top()
	check(n > 20, "the ramp is there")
	check_near(last, deck.top(), 0.001, "it meets the deck")
	var grid := SolidGrid.new(lay.solids)
	for k in 400:  # its joints too, where two slabs miss each other by a rounding
		var at := Vector3(deck.center.x, 3.0, 123.0 + k * 0.05)
		check(Collide.floor_near(grid, at, 0.0) > 0.0, "a floor at %.2f" % at.z)
	var nav := BotNav.new(lay, grid)
	var foot := lay.route("route")[6]
	check(not nav.path(foot, lay.route("route")[-1]).is_empty(), "and a dog finds the way up")
	var mono := lay.solid("mono")
	check_near(mono.bottom(), deck.top(), 0.001, "the monkey sits up on it")


func test_the_underpasses_are_painted_down_to_the_steps() -> void:
	var lay := _layout()
	var built := GreyboxBuilder.build(lay)
	var art := built.find_children("Mural_*", "MeshInstance3D", true, false)
	check_eq(art.size(), 6, "both walls of all three")
	for one: MeshInstance3D in art:
		check(one.get_aabb().size.z > 17.0, "%s runs the flights' length too" % one.name)
	var lamps := built.find_child("Lamps_bad_sota_w", true, false)
	check_eq(str(lamps.get_parent().name), "deck_1/0".validate_node_name(), "they fade with it")
	built.free()


func test_the_string_waits_for_somebody() -> void:
	var w := _world()
	var string := w.traca
	var far := string.from.lerp(string.to, 0.5) + Vector3.BACK * 30.0
	for _t in SimClock.HZ * 5:
		w.humans[0].position = Vector3(far.x, w.humans[0].position.y, far.z)
		string.step(w, SimClock.DT)
	check_eq(string.state, TracaSim.State.HUNG, "nobody near, nothing lit")
	check(string.gap(string.from) < 1e-4, "the street under its end is under it")


func test_the_bangs_knock_whoever_is_under_them_once() -> void:
	var w := _world()
	var string := w.traca
	var under := string.from.lerp(string.to, 0.5)
	under.y = w.humans[0].position.y
	var bang := (TracaSim.FUSE_TIME + TracaSim.POP_TIME + 0.5) * SimClock.HZ
	for _t in int(bang):
		w.humans[0].position = under
		string.step(w, SimClock.DT)
	check_eq(string.state, TracaSim.State.SPENT, "it has gone off")
	check_eq(string.knocks[0], 1, "one knock, however long they stand there")
	check_eq(string.saves, 0, "which is no save")
	for _t in int(TracaSim.REST * 2.0) * SimClock.HZ:
		w.humans[0].position = under
		string.step(w, SimClock.DT)
	check_eq(string.state, TracaSim.State.SPENT, "nobody hangs another over their head")
	w.humans[0].position = under + Vector3.BACK * TracaSim.REHANG_CLEAR * 1.2
	string.step(w, SimClock.DT)
	check_eq(string.state, TracaSim.State.HUNG, "once they are gone, somebody does")


func test_left_alone_they_walk_into_it_and_held_back_they_do_not() -> void:
	for held: bool in [false, true]:
		var w := _world()
		var string := w.traca
		var mid := string.from.lerp(string.to, 0.5)
		var start := Vector3(mid.x, w.humans[0].position.y, 50.0)
		_stand(w, start, -1.0)
		for _t in SimClock.HZ * 20:
			var act := BotTraffic.hold_back(w) if held else null
			if act == null:  # at heel, in nobody's way
				var to := w.humans[0].position - w.dogs[0].position
				var near := to.length() < 1.5
				act = InputFrame.make(Vector2.ZERO if near else Vector2(to.x, to.z).normalized(), 0)
			var frames: Array[InputFrame] = [act]
			w.step(frames)
			if string.state == TracaSim.State.SPENT:
				break
		check_eq(string.state, TracaSim.State.SPENT, "it went off (held %s)" % held)
		check_eq(string.knocks[0], 0 if held else 1, "knocks, held %s" % held)
		check_eq(w.mission.cracks[0], string.knocks[0], "a crack for a knock")
		check_eq(string.saves, 1 if held else 0, "saves, held %s" % held)


func test_the_train_runs_by_the_clock() -> void:
	var train := _world().train
	var lap := CoastTrain.PERIOD * SimClock.HZ
	check(not train.here(0.0), "not at the start")
	var under := _layout().anchors["under_train"]
	var over := 0
	for t in int(lap):
		over += 1 if train.over(under, t) else 0
	var takes := CoastTrain.LENGTH / CoastTrain.SPEED * SimClock.HZ
	check_near(float(over), takes, 2.0, "it takes its own length to go by")
	check(train.back(lap * 1.5) and not train.back(lap * 2.5), "there and back again")
	var out := train.point(train.car(0, lap * 0.4))
	var home := train.point(train.car(0, lap * 1.4))
	check_near(out.x + home.x, train.from.x + train.to.x, 1e-3, "the same trip mirrored")
	check(train.nose(lap - 1.0) > train.span + CoastTrain.LENGTH, "gone before the next")


func test_a_goal_needs_what_it_asks_for() -> void:
	var lay := LayoutFiles.load_layout(PLAIN, DataReader.new())
	for kind: String in ["traca", "train"]:
		var r := DataReader.new()
		var d := {"id": "f", "kind": kind, "label": "x", "anchor": "spawn_dog"}
		MissionGoal.from_dict(d, lay, "goal", r)
		check(not r.errors.is_empty(), "a map without one cannot ask for the %s" % kind)


func test_the_view_follows_the_sim() -> void:
	var w := _world()
	var life := CoastLife.new()
	life.bind(w)
	check_eq(life.cars.size(), CoastTrain.CARS, "its cars")
	check(life.bronze != null, "the bronze dog is on its plinth")
	check(not life.cars[0].visible, "no train yet")
	var idle: Array[InputFrame] = [InputFrame.make(Vector2.ZERO, 0)]
	while w.train.car(1, w.tick) < w.train.span * 0.5:
		w.step(idle)
	life.draw(0.0)
	check(life.cars[1].visible, "the train is over the bank")
	life.free()


## Badalona is not Barcelona: big concrete slabs by the sea, no red cycle lane,
## and the metropolitan bikes, not the city's.
func test_the_seafront_is_concrete_and_the_bikes_are_not_the_citys() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/badalona.json", DataReader.new())
	var style := GreyboxBuilder.load_style(lay)
	check_eq(style.bikes, "metro", "whose bikes")
	check_eq(style.ground, "panot_squares", "no flower tile")
	var root := GreyboxBuilder.build(lay)
	var sign_text: Label3D = root.get_node_or_null("bad_dock/Sign")
	check(sign_text != null and sign_text.text == "AmbiGos", "the terminal is lettered")
	root.free()
	for place: String in ["bad_passeig", "bad_rambla"]:
		check_eq(style.paving_of(place).kind, "concrete", place)
	for place: String in style.places:
		var paving := style.places[place]
		var all: Array[Paving] = [paving]
		for strip in paving.strips:
			all.append(strip.paving)
		for p in all:
			check(p.color.r < p.color.b * 1.7, "%s is not painted red" % place)
