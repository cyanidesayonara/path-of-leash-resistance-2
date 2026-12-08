class_name ReplayCase
extends RefCounted
## A playtest replay kept as a regression test (backlog T4,
## tests/replays/README.md): the recorded input played into today's sim,
## the soak's invariants checked every tick, and every pair's leash numbers
## (LeashProbe) held to the case's expectations. A case is two files in
## tests/replays/: <name>.plr2, the replay, and <name>.json, what it checks.
## tools/replay_to_test.py writes both; tools/replay_case.gd runs one.

const DIR := "res://tests/replays"
const LAYOUTS := "res://data/layouts"
## An expectation that stands for LeashProbe.promises().
const PROMISES := "leash promises"
const OPS: Array[String] = ["<=", ">=", "==", "<", ">"]

var name := ""
var replay_path := ""
var sha256 := ""
var expects: Array[String] = []
## Load and run problems: a missing file, a changed replay, a bad line.
var problems: Array[String] = []
## Soak invariants broken while playing.
var breaches: Array[String] = []
## One LeashProbe summary per pair.
var summaries: Array[Dictionary] = []
var final_hash := ""
## The first checkpoint (every Replay.CHECKPOINT_TICKS) where today's sim
## differs from the recording, -1 if none does.
var drifts_at := -1


## Every case name in DIR, sorted.
static func names(dir := DIR) -> Array[String]:
	var out: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "json":
			out.append(f.get_basename())
	out.sort()
	return out


## Reads <dir>/<name>.json. Problems are kept on the case, never thrown.
static func open(case_name: String, dir := DIR) -> ReplayCase:
	var c := ReplayCase.new()
	c.name = case_name
	var path := dir.path_join(case_name + ".json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		c.problems.append("%s is not a JSON object" % path)
		return c
	var d: Dictionary = parsed
	var file: String = d.get("replay", case_name + ".plr2")
	c.replay_path = dir.path_join(file)
	c.sha256 = d.get("sha256", "")
	var list: Variant = d.get("expect", [])
	if typeof(list) == TYPE_ARRAY:
		var items: Array = list
		for e: Variant in items:
			c.expects.append(str(e))
	return c


## Splits "metric op value" or "metric/pair op value". Returns
## [metric, pair or -1, op, value], or [] for anything else.
static func parse(text: String) -> Array:
	var bits := text.strip_edges().split(" ", false)
	if bits.size() != 3 or not (bits[1] in OPS) or not bits[2].is_valid_float():
		return []
	var metric := bits[0]
	var pair := -1
	if "/" in metric:
		var tail := metric.get_slice("/", 1)
		if not tail.is_valid_int():
			return []
		pair = tail.to_int()
		metric = metric.get_slice("/", 0)
	return [metric, pair, bits[1], bits[2].to_float()]


static func holds(got: float, op: String, limit: float) -> bool:
	match op:
		"<=":
			return got <= limit
		">=":
			return got >= limit
		"==":
			return is_equal_approx(got, limit)
		"<":
			return got < limit
		">":
			return got > limit
	return false


## The expectations with PROMISES spelled out.
func expanded() -> Array[String]:
	var out: Array[String] = []
	for e in expects:
		if e == PROMISES:
			out.append_array(LeashProbe.promises())
		else:
			out.append(e)
	return out


## Plays the replay. Fills breaches, summaries, final_hash and drifts_at.
func run() -> void:
	if not problems.is_empty():
		return
	if not FileAccess.file_exists(replay_path):
		problems.append("no replay at %s" % replay_path)
		return
	var sum := FileAccess.get_sha256(replay_path)
	if sha256 != "" and sum != sha256:
		problems.append("%s changed: sha256 %s, the case says %s" % [replay_path, sum, sha256])
		return
	var replay := ReplayFiles.read(replay_path)
	if replay == null:
		problems.append("%s is not a replay this build reads" % replay_path)
		return
	var r := DataReader.new()
	var layout := LayoutFiles.load_layout(LAYOUTS.path_join(replay.layout_id + ".json"), r)
	if not r.errors.is_empty():
		problems.append("layout %s: %s" % [replay.layout_id, r.errors[0]])
		return
	var world := SimWorld.new(replay.world_seed, replay.players, layout)
	var soak := Soak.new(replay.world_seed, replay.players, 0.0)
	var probes: Array[LeashProbe] = []
	for i in replay.players:
		probes.append(LeashProbe.new(i))
		probes[i].start(world)
	for t in replay.tick_count():
		var inputs := replay.inputs_at(t)
		world.step(inputs)
		soak.ticks += 1
		soak.check_world(world)
		for p in probes:
			p.sample(world, inputs[p.pair])
		var expected: String = replay.checkpoints.get(world.tick, "")
		if drifts_at < 0 and expected != "" and expected != world.state_hash():
			drifts_at = world.tick
	breaches = soak.breaches
	for p in probes:
		summaries.append(p.summary())
	final_hash = world.state_hash()


## Every way the case fails today: problems, breaches, unmet expectations.
func failures() -> Array[String]:
	var out: Array[String] = []
	out.append_array(problems)
	out.append_array(breaches)
	for e in expanded():
		var p := parse(e)
		if p.is_empty():
			out.append("cannot read the expectation '%s'" % e)
			continue
		var metric: String = p[0]
		var only: int = p[1]
		var op: String = p[2]
		var limit: float = p[3]
		for i in summaries.size():
			if only >= 0 and i != only:
				continue
			if not summaries[i].has(metric):
				out.append("'%s': no number %s" % [e, metric])
				break
			var got: float = summaries[i][metric]
			if not holds(got, op, limit):
				out.append("pair %d: %s is %s, expected %s %s" % [i, metric, got, op, limit])
	return out
