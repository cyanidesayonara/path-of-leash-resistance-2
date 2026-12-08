class_name Golden
extends RefCounted
## A golden replay (backlog T7, tests/goldens/README.md): a great moment
## kept so that tuning and refactors cannot quietly kill it. It is a replay
## case (ReplayCase: the replay, its sha256, expectations held on every
## platform) plus a pin: the state hash at every Replay.CHECKPOINT_TICKS and
## at the last tick, and every pair's leash numbers, as the sim played it
## when the golden was last blessed. A change that moves the pin fails until
## tools/golden.py blesses the golden again with a reason, which is kept in
## its blessings.
##
## The sim's floats differ by the last bit between the Windows and Linux
## builds of Godot from tick 3 of a free-play replay (backlog T8), so the pin
## holds on the platform it was blessed on; elsewhere only the expectations
## and the soak's invariants do.

const DIR := "res://tests/goldens"

var name := ""
## The replay and the expectations, run as a replay case.
var case := ReplayCase.new()
## What makes the moment worth keeping, in the words of whoever kept it.
var moment := ""
## OS.get_name() where the pin was blessed.
var platform := ""
## The pinned state hashes, keyed by tick as text.
var pin_hashes: Dictionary[String, String] = {}
## The pinned LeashProbe summary per pair.
var pin_numbers: Array[Dictionary] = []
## Every blessing, oldest first: date, commit, platform, reason, final.
var blessings: Array[Dictionary] = []
## Problems with the golden file itself.
var problems: Array[String] = []


static func names(dir := DIR) -> Array[String]:
	return ReplayCase.names(dir)


## Reads <dir>/<name>.json. Problems are kept on the golden, never thrown.
static func open(golden_name: String, dir := DIR) -> Golden:
	var g := Golden.new()
	g.name = golden_name
	g.case = ReplayCase.open(golden_name, dir)
	var path := dir.path_join(golden_name + ".json")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return g
	var d: Dictionary = parsed
	var said: Variant = d.get("moment", "")
	if typeof(said) == TYPE_STRING and str(said).strip_edges() != "":
		g.moment = said
	else:
		g.problems.append("%s: no moment, what makes it golden" % path)
	g._read_pin(d.get("pin", null), path)
	g._read_blessings(d.get("blessings", null), path)
	return g


## True when the pin was blessed on this platform, so it holds here.
func pinned_here() -> bool:
	return platform == OS.get_name()


## Plays the replay even when the golden file has problems, so that
## tools/golden.py can bless a damaged pin again from today's run.
func run() -> void:
	case.run()


## Every way the golden fails today: a bad file, the case's failures and,
## on the pin's platform, the first tick it moved and every number it moved.
func failures() -> Array[String]:
	var out: Array[String] = []
	out.append_array(problems)
	out.append_array(case.failures())
	if not out.is_empty() or not pinned_here():
		return out
	var moved := moved_at()
	if moved >= 0:
		out.append(
			(
				(
					"%s moved by tick %d (%.1f s), the first checkpoint that differs: "
					+ "if it should, bless it again with the reason"
				)
				% [name, moved, moved * SimClock.DT]
			)
		)
	out.append_array(number_changes())
	return out


## The first pinned tick (a checkpoint every Replay.CHECKPOINT_TICKS, or the
## last tick) whose hash differs today, -1 if none does. The sim may have
## moved at any tick before it.
func moved_at() -> int:
	var ticks: Array[int] = []
	for t: String in pin_hashes:
		ticks.append(t.to_int())
	for t: String in case.hashes:
		if not pin_hashes.has(t):
			ticks.append(t.to_int())
	ticks.sort()
	for t in ticks:
		if pin_hashes.get(str(t), "") != case.hashes.get(str(t), ""):
			return t
	return -1


## Each pinned number that differs today, as "pair i: metric now, pinned was".
## A number the probe gained since is not pinned; one it lost fails.
func number_changes() -> Array[String]:
	var out: Array[String] = []
	if pin_numbers.size() != case.summaries.size():
		out.append("%d pairs pinned, %d played" % [pin_numbers.size(), case.summaries.size()])
		return out
	for i in pin_numbers.size():
		for metric: String in pin_numbers[i]:
			var was: float = pin_numbers[i][metric]
			if not case.summaries[i].has(metric):
				out.append("pair %d: no number %s, pinned %s" % [i, metric, was])
				continue
			var now: float = case.summaries[i][metric]
			if not is_equal_approx(now, was):
				out.append("pair %d: %s %s, pinned %s" % [i, metric, now, was])
	return out


func _read_pin(raw: Variant, path: String) -> void:
	if typeof(raw) != TYPE_DICTIONARY:
		problems.append("%s: no pin" % path)
		return
	var pin: Dictionary = raw
	var where: Variant = pin.get("platform", "")
	var hashes: Variant = pin.get("hashes", null)
	var numbers: Variant = pin.get("numbers", null)
	if typeof(where) == TYPE_STRING and str(where) != "":
		platform = where
	else:
		problems.append("%s: the pin names no platform" % path)
	if typeof(hashes) == TYPE_DICTIONARY:
		var hd: Dictionary = hashes
		for t: Variant in hd:
			var h: Variant = hd[t]
			if typeof(t) != TYPE_STRING or not str(t).is_valid_int() or typeof(h) != TYPE_STRING:
				problems.append("%s: pin hash %s is not a tick and a hash" % [path, t])
				continue
			var key: String = t
			var value: String = h
			pin_hashes[key] = value
	if pin_hashes.is_empty():
		problems.append("%s: the pin has no hashes" % path)
	if typeof(numbers) == TYPE_ARRAY:
		var na: Array = numbers
		for n: Variant in na:
			if typeof(n) != TYPE_DICTIONARY:
				problems.append("%s: pinned numbers are not one object per pair" % path)
				return
			var nd: Dictionary = n
			for v: Variant in nd.values():
				if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
					problems.append("%s: a pinned number is not a number" % path)
					return
			pin_numbers.append(nd)
	if pin_numbers.is_empty():
		problems.append("%s: the pin has no numbers" % path)


## Every blessing needs a reason, and the newest one must be of this pin:
## a pin edited by hand, without a blessing, fails.
func _read_blessings(raw: Variant, path: String) -> void:
	var list: Array = []
	if typeof(raw) == TYPE_ARRAY:
		list = raw
	if list.is_empty():
		problems.append("%s: never blessed" % path)
		return
	for b: Variant in list:
		if typeof(b) != TYPE_DICTIONARY:
			problems.append("%s: a blessing is not an object" % path)
			return
		var bd: Dictionary = b
		var why: Variant = bd.get("reason", "")
		if typeof(why) != TYPE_STRING or str(why).strip_edges() == "":
			problems.append("%s: a blessing without a reason" % path)
		blessings.append(bd)
	var last: Dictionary = blessings[-1]
	var final: Variant = last.get("final", "")
	var final_tick := -1
	for t: String in pin_hashes:
		final_tick = maxi(final_tick, t.to_int())
	if final_tick < 0 or final != pin_hashes.get(str(final_tick), ""):
		problems.append("%s: the pin is not the one last blessed (edited by hand?)" % path)
	if last.get("platform", "") != platform:
		problems.append("%s: the pin's platform is not the one last blessed" % path)
