extends TestCase
## Dog business (docs/specs/dog-business.md) on DogBusiness alone: the
## spots from the registry, each act's time, once per dog per spot, letting
## go or being dragged, reach, the bladder, holding stops the dog, the hash.

const PLAZA := "res://data/layouts/placa_del_sol.json"
const SNIFF := InputFrame.Act.SNIFF
const MARK := InputFrame.Act.MARK
const DIG := InputFrame.Act.DIG
## Beside a pole, within reach of its edge.
const BESIDE := Vector3(0.4, 0.0, 0.0)


func _layout() -> Layout:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(PLAZA, r)
	check_eq(r.errors, [] as Array[String], "the plaza loads")
	return lay


func _business(dogs := 1) -> DogBusiness:
	return DogBusiness.new(_layout().solids, dogs)


static func _spot(b: DogBusiness, id: String) -> int:
	for k in b.spots.size():
		if b.spots[k].id == id:
			return k
	return -1


## Holds `bits` at `p` standing still for `seconds`.
static func _hold(b: DogBusiness, p: Vector3, bits: int, seconds: float, i := 0) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		b.step(i, p, 0.0, InputFrame.make(Vector2.ZERO, bits), SimClock.DT)


func test_spots_are_the_kinds_that_offer_business() -> void:
	var b := _business()
	check(_spot(b, "lamp_centre") >= 0, "a lamppost is a spot")
	check(_spot(b, "bench_1") >= 0, "a bench is")
	check(_spot(b, "box_1") < 0 and _spot(b, "cafe_chair_1") < 0, "a box and a chair are not")
	var lamp := b.spots[_spot(b, "lamp_centre")]
	check_eq(lamp.kind.business, DogBusiness.Act.SNIFF | DogBusiness.Act.MARK, "sniff and mark")
	var tree := b.spots[_spot(b, "tree_n1")]
	check(tree.kind.business & DogBusiness.Act.DIG != 0, "a tree's pit digs")


func test_a_bad_business_in_the_registry_says_so() -> void:
	var r := DataReader.new()
	var shape := {"id": "k", "shape": "pole", "rope": "wrap", "body": "solid", "threat": "stops"}
	shape.merge({"color": "#000000", "radius": 0.1, "height": 1.0, "business": ["sniff", "nap"]})
	KindRecord.from_dict(shape, r)
	check("business has no act nap" in "; ".join(r.errors), "an unknown act")


func test_each_act_fills_in_its_time_once_per_dog_per_spot() -> void:
	var b := _business(2)
	var lamp := b.spots[_spot(b, "lamp_centre")]
	var p := lamp.center + BESIDE
	_hold(b, p, SNIFF, DogBusiness.SNIFF_TIME - 0.05)
	check_eq(b.sniffs, 0, "not yet")
	check(b.act[0] == DogBusiness.Act.SNIFF and b.share(0) > 0.9, "nearly full")
	_hold(b, p, SNIFF, 0.1)
	check_eq(b.sniffs, 1, "sniffed in %.1f s" % DogBusiness.SNIFF_TIME)
	check(b.done_at(lamp, DogBusiness.Act.SNIFF), "done at the lamp")
	_hold(b, p, SNIFF, 2.0)
	check_eq(b.sniffs, 1, "once per dog per spot")
	_hold(b, p, SNIFF, DogBusiness.SNIFF_TIME + 0.05, 1)
	check_eq(b.sniffs, 2, "the other dog sniffs it too")
	_hold(b, p, MARK, DogBusiness.MARK_TIME + 0.05)
	check_eq(b.marks, 1, "marked in %.1f s" % DogBusiness.MARK_TIME)
	var tree := b.spots[_spot(b, "tree_n1")]
	_hold(b, tree.center + BESIDE, DIG, DogBusiness.DIG_TIME - 0.05)
	check_eq(b.digs, 0, "a dig takes longer")
	_hold(b, tree.center + BESIDE, DIG, 0.1)
	check_eq(b.digs, 1, "dug in %.1f s" % DogBusiness.DIG_TIME)


func test_letting_go_or_being_dragged_empties_it() -> void:
	var b := _business()
	var p := b.spots[_spot(b, "lamp_centre")].center + BESIDE
	_hold(b, p, MARK, 0.5)
	_hold(b, p, 0, SimClock.DT)
	check_eq(b.progress[0], 0.0, "let go: empty")
	_hold(b, p, MARK, 0.5)
	b.step(0, p, DogBusiness.STILL + 0.5, InputFrame.make(Vector2.ZERO, MARK), SimClock.DT)
	check_eq(b.progress[0], 0.0, "dragged: empty")
	_hold(b, p, MARK, 0.5)
	check_eq(b.marks, 0, "and it starts again from nothing")


func test_out_of_reach_or_not_offered_does_nothing() -> void:
	var b := _business()
	var lamp := b.spots[_spot(b, "lamp_centre")]
	_hold(b, lamp.center + Vector3(1.0, 0.0, 0.0), SNIFF, 2.0)
	check_eq(b.sniffs, 0, "a metre off: nothing")
	_hold(b, lamp.center + BESIDE, DIG, 2.0)
	check_eq(b.digs, 0, "a lamppost does not dig")
	check_eq(b.act[0], DogBusiness.Act.NONE, "nothing filling")
	var offer := b.offer(0, lamp.center + BESIDE)
	check_eq(
		offer[1], DogBusiness.Act.SNIFF | DogBusiness.Act.MARK, "the prompt offers sniff and mark"
	)
	var bench := b.spots[_spot(b, "bench_1")]
	check_eq(
		b.offer(0, bench.center + Vector3(0.0, 0.0, 0.6))[1],
		DogBusiness.Act.SNIFF,
		"a bench: sniff"
	)


func test_the_bladder_runs_out() -> void:
	var b := _business()
	for k in b.spots.size():
		if b.spots[k].kind.business & DogBusiness.Act.MARK == 0:
			continue
		var p := b.spots[k].center + BESIDE
		_hold(b, p, MARK, DogBusiness.MARK_TIME + 0.05)
		if b.bladder[0] <= 0.0:
			break
	check(b.bladder[0] <= 0.0, "emptied")
	check(b.marks >= 7 and b.marks <= 10, "about nine marks to a bladder (%d)" % b.marks)
	var before := b.marks
	var last := b.spots.size() - 1
	while b.spots[last].kind.business & DogBusiness.Act.MARK == 0 or b.done[0][last] != 0:
		last -= 1
	_hold(b, b.spots[last].center + BESIDE, MARK, 2.0)
	check_eq(b.marks, before, "empty, no more marks")
	check_eq(
		b.offer(0, b.spots[last].center + BESIDE)[1] & DogBusiness.Act.MARK, 0, "nor a prompt to"
	)


func test_holding_business_stops_the_dog_but_does_not_brace() -> void:
	var d := DogSim.new()
	for _t in 60:
		d.step(InputFrame.make(Vector2(1.0, 0.0)), SimClock.DT)
	check(d.velocity.length() > 4.0, "running")
	for _t in 60:
		d.step(InputFrame.make(Vector2(1.0, 0.0), SNIFF), SimClock.DT)
	check(d.busy, "busy")
	check(d.velocity.length() < 0.01, "stopped to sniff")
	check(not d.planted, "not braced")


func test_business_is_in_the_hash() -> void:
	var lay := _layout()
	var a := SimWorld.new(1, 1, lay)
	var b := SimWorld.new(1, 1, lay)
	check_eq(a.state_hash(), b.state_hash(), "same")
	b.business.bladder[0] = 0.5
	check(a.state_hash() != b.state_hash(), "the bladder is in it")


func test_the_prompt_says_what_and_how_far() -> void:
	var b := _business()
	var keys := {DogBusiness.Act.SNIFF: "E", DogBusiness.Act.MARK: "Q", DogBusiness.Act.DIG: "F"}
	var lamp := b.spots[_spot(b, "lamp_centre")]
	var p := lamp.center + BESIDE
	var line := BusinessPrompt.Line.new(0, keys, false)
	line.read(b, p)
	check_eq(line.words.text, "The lamppost", "the offer")
	check_eq(_offered(line), ["E sniff", "Q mark"] as Array[String], "its keys")
	check(not line.meter.visible, "nothing filling")
	line.read(b, lamp.center + Vector3(3, 0, 0))
	check(not line.visible, "nothing near")
	_hold(b, p, SNIFF, DogBusiness.SNIFF_TIME * 0.5)
	line.read(b, p)
	check_eq(line.words.text, "Sniffing the lamppost", "what she is doing")
	check_eq(_offered(line), [] as Array[String], "no keys while she does")
	check_near(line.meter.share, 0.5, 0.05, "half done")
	_hold(b, p, SNIFF, DogBusiness.SNIFF_TIME)
	_hold(b, p, 0, SimClock.DT)
	line.read(b, p)
	check_eq(_offered(line), ["Q mark"] as Array[String], "sniffed: only the mark left")
	line.free()
	var tree := b.spots[_spot(b, "tree_n1")]
	check_eq(BusinessPrompt.spot_name(tree), "the tree", "a spot's name")


## The keys and verbs a prompt's line shows.
func _offered(line: BusinessPrompt.Line) -> Array[String]:
	var out: Array[String] = []
	for act in line.acts:
		var pair := line.acts[act]
		if pair.visible:
			var cap: HudKit.KeyCap = pair.get_child(0)
			var verb: Label = pair.get_child(1)
			out.append("%s %s" % [cap.letter.text, verb.text])
	return out


## El Gat gets up, so a world has a statue of its own; a goal means it too.
func test_a_solid_the_world_may_move_still_counts() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/raval.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var cat := lay.solid("rav_gat")
	var at := w.business.spot_of(cat)
	check(at >= 0, "the layout's cat is a spot in the world")
	check(w.business.spots[at] != cat, "though the world's is its own")
	w.business.done[0][at] = DogBusiness.Act.MARK
	check(w.business.done_at(cat, DogBusiness.Act.MARK), "and marking it counts")
