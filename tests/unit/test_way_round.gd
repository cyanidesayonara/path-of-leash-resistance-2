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
	eyes.step(human, WayRound.EVERY)
	check(human.next > foot, "they go on to a point they can see")
	check(eyes.clear(human.position, human.route[human.next]), "with nothing in the way")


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
	eyes.step(human, 0)
	check_eq(human.next, human.route.size() - 1, "the last point stays the last")
