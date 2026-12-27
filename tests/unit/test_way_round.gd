extends TestCase
## A human pulled round a building (docs/specs/human-autopilot.md): they go on
## to a point they can see, and otherwise keep to their route.

const BADALONA := "res://data/layouts/badalona.json"
const BRIDGE := 3  # route_3, under the railway


func _walk() -> Array:
	var lay := LayoutFiles.load_layout(BADALONA, DataReader.new())
	var human := HumanSim.new()
	human.start(lay.anchors["spawn_human"], lay.route("route"))
	return [WayRound.new(SolidGrid.new(lay.solids)), human]


func test_a_wall_hides_the_next_point_so_they_take_one_they_see() -> void:
	var got := _walk()
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	# back to front: from the pier's foot home, through the bridge
	human.route.reverse()
	var foot := human.route.size() - 1 - (BRIDGE + 2)
	human.next = foot
	human.position = human.route[-1 - (BRIDGE - 1)] + Vector3.RIGHT * 14.0
	check(not eyes.clear(human.position, human.route[foot]), "the bank is in the way")
	eyes.step(human, 1)
	check_eq(human.next, foot, "they only look now and then")
	var stood := human.position
	for k in WayRound.STUCK * 3:  # tugged about, they are getting somewhere
		human.position = stood + Vector3.RIGHT * WayRound.GOT * 1.2 * (k % 2)
		eyes.step(human, WayRound.EVERY * (k + 1))
	check_eq(human.next, foot, "merely pulled behind a corner, they keep to their route")
	human.position = stood
	for k in WayRound.STUCK:
		eyes.step(human, WayRound.EVERY * (k + 1))
	check_eq(human.next, foot, "and stand a while before they give it up")
	eyes.step(human, WayRound.EVERY)
	check(human.next > foot, "stuck, they go on to a point they can see")
	check(eyes.clear(human.position, human.route[human.next]), "with nothing in the way")


func test_with_all_done_they_let_a_corner_long_out_of_sight_go() -> void:
	var got := _walk()
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	human.route.reverse()
	var foot := human.route.size() - 1 - (BRIDGE + 2)
	human.next = foot
	var stood := human.route[-1 - (BRIDGE - 1)] + Vector3.RIGHT * 14.0
	for k in WayRound.LOST * 3:  # led off on business
		human.position = stood + Vector3.RIGHT * WayRound.GOT * 1.2 * (k % 2)
		eyes.step(human, WayRound.EVERY * k)
	check_eq(human.next, foot, "led about for long, they still come back to their route")
	human.position = stood
	eyes.step(human, 0, true)
	check(human.next > foot, "with nothing left to do, they go on from where they are")


func test_in_plain_sight_they_keep_to_their_route() -> void:
	var got := _walk()
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	for i in human.route.size():
		human.next = i
		eyes.step(human, 0)
		check_eq(human.next, i, "point %d is next, and seen" % i)
		human.position = human.route[i]


func test_they_wait_when_nothing_is_in_sight() -> void:
	var got := _walk()
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	human.next = human.route.size() - 1
	human.position = Vector3.BACK * 50.0 + Vector3.RIGHT * 20.0
	for k in WayRound.STUCK * 2:
		eyes.step(human, WayRound.EVERY * k)
	check_eq(human.next, human.route.size() - 1, "the last point stays the last")


func test_a_parapet_is_a_wall_too() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/santa_coloma.json", DataReader.new())
	var eyes := WayRound.new(SolidGrid.new(lay.solids))
	var up := lay.anchors["route_7"]
	check(not eyes.clear(up, lay.anchors["route_3"]), "nobody walks off the lookout")
	check(eyes.clear(lay.anchors["route_3"], lay.anchors["route_4"]), "the stairs are the way")


func test_a_floor_hides_what_is_under_it() -> void:
	# Dragged up the wrong stairs, they walked at the hall through the square
	# over it, for good.
	var lay := LayoutFiles.load_layout("res://data/layouts/park_guell.json", DataReader.new())
	var eyes := WayRound.new(SolidGrid.new(lay.solids))
	var on := lay.anchors["route_4"]
	var under := lay.anchors["route_1"]
	check(not eyes.clear(on, under), "from the square, not the hall")
	check(not eyes.clear(under, on), "nor from the hall the square")
	check(eyes.clear(on, lay.anchors["route_5"]), "but along the bench, on the square")
	check(eyes.clear(under, lay.anchors["route_10"]), "and through the court, under it")


func test_nobody_is_sent_at_a_tree() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var eyes := WayRound.new(SolidGrid.new(lay.solids))
	var trunk := lay.solid("sol_tree_n2").center
	trunk.y = lay.ground_y
	var from := trunk + Vector3.FORWARD * 5.0 + Vector3.RIGHT * 0.6
	var to := from + Vector3.BACK * 10.0
	check(eyes.clear(from, to), "no wall in the way")
	check(not eyes.clear(from, to, true), "but a tree they would brush")


func _sitges(walk: String) -> Array:
	var lay := LayoutFiles.load_layout("res://data/layouts/sitges.json", DataReader.new())
	var human := HumanSim.new()
	human.start(lay.anchors["spawn_human"], lay.route(walk))
	return [WayRound.new(SolidGrid.new(lay.solids)), human]


func test_led_off_early_and_far_they_look_down_the_whole_route() -> void:
	var got := _sitges("far")
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	human.next = 0  # the sand, and the dog has them up on the rock
	human.position = human.route[-2]
	for k in WayRound.LOST - 1:
		eyes.step(human, WayRound.EVERY * k)
	check_eq(human.next, 0, "what they see is further on than they look at first")
	for k in 3:
		eyes.step(human, WayRound.EVERY * k)
	check(human.next > WayRound.AHEAD, "then they go on from where they are")


func test_a_rock_in_pieces_hides_what_is_on_it_and_a_stair_does_not() -> void:
	var got := _sitges("back")
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	var top := human.route.size() - 6  # over the stair, its foot is next
	var foot := human.route[top + 1]
	check(human.route[top].y - foot.y > 4.0, "a flight of stairs between the two")
	check(eyes.clear(human.route[top], foot), "down the stair")
	check(eyes.clear(foot, human.route[top]), "and up")
	var under := foot + Vector3.LEFT * 6.8 + Vector3.FORWARD * 15.5
	check(not eyes.clear(under, human.route[top]), "from beside it the rock is in the way")


func test_with_nothing_further_on_in_sight_they_turn_back() -> void:
	var got := _sitges("back")
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	var below := human.route.size() - 4  # the promenade, and they are up on the rock
	human.next = below
	human.position = human.route[below - 2] + Vector3.LEFT * 9.0 + Vector3.BACK * 5.0
	for k in WayRound.LOST + 2:
		eyes.step(human, WayRound.EVERY * k)
	check(human.next < below, "they go back to the top of the stair")
	check(eyes.clear(human.position, human.route[human.next]), "which they can see")


## Barceloneta's third walk, bound for the market's corner.
func _quay() -> Array:
	var lay := LayoutFiles.load_layout("res://data/layouts/barceloneta.json", DataReader.new())
	var human := HumanSim.new()
	human.start(lay.anchors["spawn_human"], lay.route("far"))
	human.next = 6
	var grid := SolidGrid.new(lay.solids)
	return [WayRound.new(grid), human, grid]


func test_hauled_off_and_done_they_look_back_along_the_route() -> void:
	var got := _quay()
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	human.position = Vector3(-28.0, human.position.y, 25.0)  # the quay, houses between
	for k in WayRound.LOST - 1:
		eyes.step(human, WayRound.EVERY * k)
	check_eq(human.next, 6, "for a while they keep to where they were going")
	eyes.step(human, 0, true)
	check(human.next < 6, "with all done they take a corner behind them")
	check(eyes.clear(human.position, human.route[human.next]), "which they can see")


func test_with_nothing_at_all_in_sight_they_go_back_the_way_they_came() -> void:
	var got := _quay()
	var eyes: WayRound = got[0]
	var human: HumanSim = got[1]
	var grid: SolidGrid = got[2]
	var y := human.position.y
	var led: Array[Vector3] = [
		Vector3(11.0, y, -32.0),
		Vector3(11.0, y, 6.0),
		Vector3(30.8, y, 6.0),
		Vector3(30.8, y, -12.0)
	]
	var tick := 0
	human.position = led[0]
	for to in led:  # hauled round two corners, into a thin street
		while human.position.distance_to(to) > 0.5:
			human.position = human.position.move_toward(to, 1.0)
			eyes.step(human, tick)
			tick += WayRound.EVERY
	for p in human.route:
		check(not eyes.clear(human.position, p), "no corner of the walk in sight")
	var was := human.next
	var stood := human.position
	for k in WayRound.LOST * 2:
		eyes.step(human, WayRound.EVERY * k)
	check(not human.detour.is_finite(), "with things to do they are held, not lost")
	human.position = stood
	for k in 180 * WayRound.EVERY:
		eyes.step(human, k, true)
		human.step(SimClock.DT, grid)
		if eyes.clear(human.position, human.route[human.next]):
			break
	check(eyes.clear(human.position, human.route[human.next]), "they find it again")
	check(human.next >= was - 1, "at the corner they were bound for, or the one before")
	eyes.step(human, 0)
	check(not human.detour.is_finite(), "with the way back forgotten")
