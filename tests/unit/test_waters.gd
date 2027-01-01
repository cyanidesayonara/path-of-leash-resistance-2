extends TestCase
## Every water one can go into (docs/specs/swimming.md): in from the bank, afloat or up to
## their waist, and out again, and nobody else's way goes through it.

const TIER := "full"  # a walk into each
const IN := "res://data/layouts/%s.json"
## Where a pair goes in: the bank, and a place in the water.
const WAYS: Dictionary[String, Array] = {
	"barceloneta": [Vector3(138, 0.08, 117), Vector3(138, 0.08, 138)],
	"poblenou": [Vector3(90, 0.08, 234), Vector3(90, 0.08, 253)],
	"sant_adria": [Vector3(120, 0.08, 138), Vector3(120, 0.08, 157)],
	"sitges": [Vector3(60, 0.08, 96), Vector3(60, 0.08, 115)],
	"tarragona": [Vector3(60, 0.08, 107), Vector3(60, 0.08, 126)],
	"collserola": [Vector3(47, 2.39, 28), Vector3(64, 2.39, 29)],
	"santa_coloma": [Vector3(64, 0.15, 194), Vector3(64, 0.15, 204)],
}
const WADED: Array[String] = ["santa_coloma"]  # the Besòs is nowhere deep


func test_in_and_out_of_every_one() -> void:
	for id: String in WAYS:
		var bank: Vector3 = WAYS[id][0]
		var out: Vector3 = WAYS[id][1]
		var w := _world(id)
		var human := w.humans[0]
		var dog := w.dogs[0]
		human.start(bank, [out] as Array[Vector3])
		dog.position = bank + (out - bank).normalized() * 1.5
		w.reset_leash(0)
		_lead(w, out, 40.0)
		check(human.arrived, "%s: they went in" % id)
		check_near(dog.water, 1.0, 1e-3, "%s: she swims" % id)
		if id in WADED:
			check(human.water > 0.3 and human.water < 0.8, "%s: waist deep" % id)
		else:
			check_near(human.water, 1.0, 1e-3, "%s: they swim" % id)
		for p in w.ropes[0].points:
			check(p.y > w.solid_grid.sea.level - 0.05, "%s: the leash floats" % id)
		human.start(human.position, [bank] as Array[Vector3])
		_lead(w, bank, 50.0)
		check(human.arrived, "%s: and out again" % id)
		check_near(human.position.y, bank.y, 0.01, "%s: on dry land" % id)
		check_near(human.water + dog.water, 0.0, 1e-6, "%s: dry" % id)


func test_nobody_who_walks_there_gets_wet() -> void:
	for id: String in WAYS:
		var lay := _layout(id)
		for anchor: String in lay.anchors:
			var kind: String = lay.anchor_kinds.get(anchor, "")
			if kind in ["crowd", "ride", "route"]:
				var p := lay.anchors[anchor]
				check(lay.sea.bed(p.x, p.z) > lay.sea.sand - 0.01 or not lay.sea.covers(p), anchor)


func test_a_pond_is_shallow_by_every_bank() -> void:
	var pond := _layout("collserola").sea
	check(pond is SwimPond, "the reservoir")
	check(pond.bed(50.1, 28.0) > pond.sand - 0.05, "a step off the bank is hardly a step down")
	check_near(pond.bed(90.0, 30.0), pond.level - pond.deepest, 1e-6, "deep in the middle")
	check(not pond.covers(Vector3(45.0, 2.39, 28.0)), "and not on the shore")  # coord-ok


func _layout(id: String) -> Layout:
	return LayoutFiles.load_layout(IN % id, DataReader.new())


func _world(id: String) -> SimWorld:
	var w := SimWorld.new(1, 1, _layout(id))
	w.crowd = null
	w.riders = null
	w.hazards = null
	w.pests = null
	return w


## She keeps a little ahead of them, on the way to `to`.
func _lead(w: SimWorld, to: Vector3, seconds: float) -> void:
	for _k in roundi(seconds * SimClock.HZ):
		var h := w.humans[0]
		if h.arrived and w.dogs[0].position.distance_to(h.position) < 2.5:
			break
		var want := h.position + (to - h.position).limit_length(1.5) - w.dogs[0].position
		var move := Vector2(want.x, want.z)
		w.step([InputFrame.make(move.limit_length(1.0))] as Array[InputFrame])
