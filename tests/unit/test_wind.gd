extends TestCase
## The wind (docs/specs/weather.md): the same gusts for the same seed, always
## with a warning, a slack leash carried downwind and into what stands there, a
## taut one left alone, and a still day no different from before.

const WINDY := "res://data/missions/badalona_far.json"
const STILL := "res://data/missions/badalona_walk.json"
const COLLAR := 0.35  # m
const HAND_Y := 0.9  # m
const LAMP := 1.1  # m downwind of the leash's line


## A leash held still, north to south, `apart` m long, blown east for one gust.
func _blow(apart: float, solids: Array[Solid] = [], strength := 1.0) -> RopeSim:
	var rope := RopeSim.new()
	var dog := Vector3(0.0, COLLAR, apart * 0.5)
	var hand := Vector3(0.0, HAND_Y, -apart * 0.5)
	rope.reset(dog, hand)
	var around := RopeObstacles.from_solids(solids)
	var wind := WindSim.new(WindSim.towards(90.0), SimRng.for_system(1, "wind"))
	for _t in 240:
		rope.step(dog, hand, around)
	wind.strength = strength
	for t in roundi(WindSim.BLOW_TIME * SimClock.HZ):
		wind.push(rope, t)
		rope.step(dog, hand, around)
	return rope


## m the leash's furthest point is east of its line.
func _belly(rope: RopeSim) -> float:
	var out := -INF
	for p in rope.points:
		out = maxf(out, p.x)
	return out


func test_a_slack_leash_bellies_downwind() -> void:
	var out := _belly(_blow(2.6))
	check(out > 1.0, "well over a metre downwind (%.2f m)" % out)


func test_a_taut_leash_has_nothing_to_give() -> void:
	var out := _belly(_blow(RopeSim.REST * 1.01))
	check(out < 0.35, "within a hand or two of its line (%.2f m)" % out)


func test_a_still_leash_does_not_belly() -> void:
	var out := _belly(_blow(2.6, [], 0.0))
	check(out < 0.1, "hangs where it was (%.2f m)" % out)


func test_a_gust_carries_the_leash_against_a_lamp() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout("res://data/layouts/badalona.json", r)
	var lamp: Solid = null
	for s in lay.solids:
		if s.kind.id == "lamppost":
			lamp = s
			break
	lamp.center = Vector3(LAMP, lamp.half.y, 0.0)
	var rope := _blow(2.6, [lamp])
	check(rope.contacts > 0, "it lies against the lamp")


func test_every_gust_is_warned_of_and_the_same_seed_blows_the_same() -> void:
	var worlds: Array[SimWorld] = []
	for _i in 2:
		var got := MissionFiles.load_mission(WINDY, DataReader.new())
		var lay: Layout = got[1]
		var m: Mission = got[0]
		var w := SimWorld.new(9, 1, lay)
		w.start_mission(m)
		worlds.append(w)
	check(worlds[0].wind != null, "that walk is windy")
	var warned := 0.0
	var least := INF
	for _t in 30 * SimClock.HZ:
		for w in worlds:
			w.step([InputFrame.make(Vector2.ZERO)])
		var wind := worlds[0].wind
		if wind.phase == WindSim.Phase.COMING:
			check_eq(wind.strength, 0.0, "a warning pushes nothing")
			warned += SimClock.DT
		elif wind.phase == WindSim.Phase.BLOWING and warned > 0.0:
			least = minf(least, warned)
			warned = 0.0
	check(worlds[0].wind.gusts >= 2, "two gusts in half a minute")
	check(least > 1.2, "over a second's warning (%.2f s)" % least)
	check_eq(worlds[0].state_hash(), worlds[1].state_hash(), "the same seed, the same gusts")


func test_a_still_day_has_no_wind() -> void:
	var got := MissionFiles.load_mission(STILL, DataReader.new())
	var lay: Layout = got[1]
	var m: Mission = got[0]
	var w := SimWorld.new(9, 1, lay)
	w.start_mission(m)
	check(w.wind == null, "none is made")
