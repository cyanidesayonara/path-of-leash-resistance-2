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
