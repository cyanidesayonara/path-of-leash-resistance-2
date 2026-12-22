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
## The grammar tools/replay_to_test.py checks (EXPECT there): a lower-case
## metric, an optional /pair, an operator and a plain number.
const GRAMMAR := r"^([a-z_]+)(?:/(\d+))? (<=|>=|==|<|>) (-?\d+(?:\.\d+)?)$"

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
## Today's state hash at every Replay.CHECKPOINT_TICKS and at the last
## tick, keyed by the tick as text (what a golden replay pins).
var hashes: Dictionary[String, String] = {}
## The first checkpoint (every Replay.CHECKPOINT_TICKS) where today's sim
## differs from the recording, -1 if none does.
var drifts_at := -1
## Pairs in the replay, once read.
var players := 0
## True once run() has played every tick and summed every pair.
var ran := false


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
	var file: Variant = d.get("replay", case_name + ".plr2")
	var sum: Variant = d.get("sha256", "")
	var list: Variant = d.get("expect", [])
	if typeof(file) != TYPE_STRING:
		c.problems.append("%s: replay is not a file name" % path)
	else:
		var file_name: String = file
		c.replay_path = dir.path_join(file_name)
	if typeof(sum) != TYPE_STRING or str(sum).length() != 64:
		c.problems.append("%s: no sha256 of the replay" % path)
	else:
		c.sha256 = sum
	if typeof(list) == TYPE_ARRAY:
		var items: Array = list
		for e: Variant in items:
			c.expects.append(str(e))
	if c.expects.is_empty():
		c.problems.append("%s: expect is not a list of expectations" % path)
	return c


## Splits "metric op value" or "metric/pair op value". Returns
## [metric, pair or -1, op, value], or [] for anything else.
static func parse(text: String) -> Array:
	var re := RegEx.create_from_string(GRAMMAR)
	var m := re.search(text)
	if m == null:
		return []
	var pair := -1 if m.get_string(2) == "" else m.get_string(2).to_int()
	return [m.get_string(1), pair, m.get_string(3), m.get_string(4).to_float()]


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
	if sum != sha256:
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
	players = replay.players
	var world := SimWorld.new(replay.world_seed, replay.players, layout)
	world.use_leash(replay.leash)
	var soak := Soak.new(replay.world_seed, replay.players, 0.0)
	var probes: Array[LeashProbe] = []
	for i in replay.players:
		probes.append(LeashProbe.new(i))
		probes[i].start(world)
	for t in replay.tick_count():
		replay.change_dogs(world)
		var inputs := replay.inputs_at(t)
		world.step(inputs)
		soak.ticks += 1
		soak.check_world(world)
		for p in probes:
			p.sample(world, inputs[p.pair])
		if world.tick % Replay.CHECKPOINT_TICKS == 0:
			hashes[str(world.tick)] = world.state_hash()
		var expected: String = replay.checkpoints.get(world.tick, "")
		if drifts_at < 0 and expected != "" and expected != hashes.get(str(world.tick), ""):
			drifts_at = world.tick
	breaches = soak.breaches
	for p in probes:
		summaries.append(p.summary())
	final_hash = world.state_hash()
	hashes[str(world.tick)] = final_hash
	ran = true


## Every way the case fails today: problems, breaches, unmet expectations.
func failures() -> Array[String]:
	var out: Array[String] = []
	out.append_array(problems)
	out.append_array(breaches)
	if problems.is_empty() and (not ran or summaries.size() != players or players < 1):
		out.append("%s did not play to the end" % name)
	if not out.is_empty():
		return out
	for e in expanded():
		var p := parse(e)
		if p.is_empty():
			out.append("cannot read the expectation '%s'" % e)
			continue
		var metric: String = p[0]
		var only: int = p[1]
		var op: String = p[2]
		var limit: float = p[3]
		if only >= summaries.size():
			out.append("'%s': the replay has no pair %d" % [e, only])
			continue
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
