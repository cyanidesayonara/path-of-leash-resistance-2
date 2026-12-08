extends TestCase
## Every golden replay in tests/goldens/ (README.md there) still plays out
## the way it was last blessed: on the pin's platform the same hashes and
## leash numbers, everywhere its expectations and the soak's invariants.
## The other tests plant goldens of their own in user://.

const SCRATCH := "user://golden_test"
const STREET := "res://data/layouts/test_street.json"
## Long enough for one checkpoint (Replay.CHECKPOINT_TICKS) and a last tick.
const PLANTED_TICKS := 720

## The planted golden as blessed, made once: each test damages a copy.
var _base := {}


func test_every_golden_holds() -> void:
	var names := Golden.names()
	check(names.size() >= 1, "tests/goldens/ keeps at least one golden")
	for golden_name in names:
		var g := Golden.open(golden_name)
		g.run()
		for why in g.failures():
			check(false, "%s: %s" % [golden_name, why])


func test_a_planted_golden_holds_as_blessed() -> void:
	var doc := _blessed()
	_write("good", doc)
	var g := Golden.open("good", SCRATCH)
	g.run()
	check_eq(g.failures(), [] as Array[String], "the planted golden holds")
	check(g.pinned_here(), "pinned on this platform")
	check_eq(g.moved_at(), -1, "nothing moved")
	check_eq(g.case.hashes.keys(), ["600", "720"], "a hash per checkpoint and the last tick")


## A pin that no longer matches today fails, naming the first tick that
## moved and every number that did.
func test_a_moved_pin_fails_until_blessed() -> void:
	var doc := _blessed()
	var pin: Dictionary = doc["pin"]
	var hashes: Dictionary = pin["hashes"]
	hashes["600"] = "0".repeat(64)
	_write("moved", doc)
	var why := _failures("moved")
	check(_says(why, "moved by tick 600"), "the first moved checkpoint: %s" % [why])
	doc = _blessed()
	pin = doc["pin"]
	var numbers: Array = pin["numbers"]
	var pair: Dictionary = numbers[0]
	pair["dog_dragged"] = 99.0
	pair["gone_metric"] = 1.0
	_write("renumbered", doc)
	why = _failures("renumbered")
	check(_says(why, "dog_dragged"), "a moved number: %s" % [why])
	check(_says(why, "no number gone_metric"), "a lost number: %s" % [why])


## A golden file that was not blessed properly fails before it plays.
func test_a_badly_blessed_golden_fails() -> void:
	_write("control", _blessed())
	var control := Golden.open("control", SCRATCH)
	check_eq(control.problems + control.case.problems, [] as Array[String], "an undamaged file")
	# Each damage, with the problem it must raise: checked on the file's
	# problems, since an unplayed golden fails anyway ("did not play").
	var cases := {
		"no reason": [func(d: Dictionary) -> void: _last(d)["reason"] = "  ", "without a reason"],
		"hand edit":
		[
			func(d: Dictionary) -> void: _last(d)["final"] = "f".repeat(64),
			"not the one last blessed"
		],
		"never blessed": [func(d: Dictionary) -> void: d["blessings"] = [], "never blessed"],
		"no moment": [func(d: Dictionary) -> void: d.erase("moment"), "no moment"],
		"no pin": [func(d: Dictionary) -> void: d.erase("pin"), "no pin"],
		"platform":
		[func(d: Dictionary) -> void: _last(d)["platform"] = "Elsewhere", "platform is not"],
		"no expect": [func(d: Dictionary) -> void: d["expect"] = [], "expect is not"],
	}
	for label: String in cases:
		var doc := _blessed()
		var damage: Callable = cases[label][0]
		var want: String = cases[label][1]
		damage.call(doc)
		var golden_name := label.replace(" ", "_")
		_write(golden_name, doc)
		var g := Golden.open(golden_name, SCRATCH)
		var said := g.problems + g.case.problems
		check(_says(said, want), "%s: says '%s' in %s" % [label, want, said])


## Pinned on another platform: the hashes are not held here (backlog T8),
## the expectations still are.
func test_a_pin_from_elsewhere_holds_only_its_expectations() -> void:
	var doc := _blessed()
	_elsewhere(doc)
	var pin: Dictionary = doc["pin"]
	var hashes: Dictionary = pin["hashes"]
	hashes["600"] = "0".repeat(64)
	_write("elsewhere", doc)
	var g := Golden.open("elsewhere", SCRATCH)
	g.run()
	check(not g.pinned_here(), "not pinned here")
	check_eq(g.failures(), [] as Array[String], "its hashes are not held here")
	doc["expect"] = ["whirls == 1"]
	_write("elsewhere_unmet", doc)
	check(_says(_failures("elsewhere_unmet"), "whirls is"), "its expectations are")


func _failures(golden_name: String) -> Array[String]:
	var g := Golden.open(golden_name, SCRATCH)
	g.run()
	return g.failures()


func _says(why: Array[String], part: String) -> bool:
	return why.any(func(w: String) -> bool: return part in w)


func _last(doc: Dictionary) -> Dictionary:
	var list: Array = doc["blessings"]
	var last: Dictionary = list[-1]
	return last


func _elsewhere(doc: Dictionary) -> void:
	var pin: Dictionary = doc["pin"]
	pin["platform"] = "Elsewhere"
	_last(doc)["platform"] = "Elsewhere"


## A golden blessed from today's run of a planted replay: six seconds of a
## dog trotting east on the test street.
func _blessed() -> Dictionary:
	if _base.is_empty():
		_base = _bless()
	return _base.duplicate(true)


func _bless() -> Dictionary:
	var sha := _plant()
	var doc := {
		"replay": "planted.plr2",
		"sha256": sha,
		"moment": "a dog trots east",
		"expect": ["whirls == 0"],
	}
	_write("_probe", doc)
	var c := ReplayCase.open("_probe", SCRATCH)
	c.run()
	doc["pin"] = {"platform": OS.get_name(), "hashes": c.hashes, "numbers": c.summaries}
	doc["blessings"] = [
		{
			"date": "2026-12-08",
			"commit": "test",
			"platform": OS.get_name(),
			"reason": "planted",
			"final": c.final_hash,
		}
	]
	# Through JSON and back, as the file is read.
	var parsed: Variant = JSON.parse_string(JSON.stringify(doc))
	var out: Dictionary = parsed
	return out


func _plant() -> String:
	var path := SCRATCH.path_join("planted.plr2")
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var replay := Replay.new()
	replay.world_seed = 3
	replay.players = 1
	replay.layout_id = "test_street"
	var world := SimWorld.new(replay.world_seed, replay.players, lay)
	for _t in PLANTED_TICKS:
		var inputs: Array[InputFrame] = [InputFrame.make(Vector2(1.0, 0.0), 0)]
		replay.record(inputs)
		world.step(inputs)
		replay.maybe_checkpoint(world)
	ReplayFiles.save(replay, path)
	return FileAccess.get_sha256(path)


func _write(golden_name: String, d: Dictionary) -> void:
	var f := FileAccess.open(SCRATCH.path_join(golden_name + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
