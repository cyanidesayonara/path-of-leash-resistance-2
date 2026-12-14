class_name DriveExpect
extends RefCounted
## A drive's `expect` step (backlog T11): one check on the state a `state`
## step would record at that tick, so a feel card's Expect line can be a
## test. The step names a dotted path into that state, array indices as
## numbers (`autopilots.0.phone_broken`, `mission.cracks.0`), and one or
## more conditions:
##   is     equal (numbers compare as numbers, 1 == 1.0; floats to within
##          FLOAT_TOLERANCE, since states round with snappedf)
##   not    not equal
##   min    a number at least this
##   max    a number at most this
## and an optional note saying what it stands for. A failed expect is
## printed and kept in the report; the drive still runs to its end, then
## quits with exit code 1 (Drive.finish).

const CONDITIONS: Array[String] = ["is", "not", "min", "max"]
const FLOAT_TOLERANCE := 0.000001


## [found, value] at `path` in `doc`.
static func lookup(doc: Variant, path: String) -> Array:
	var here: Variant = doc
	for part in path.split(".", false):
		if typeof(here) == TYPE_DICTIONARY:
			var d: Dictionary = here
			if not d.has(part):
				return [false, null]
			here = d[part]
		elif typeof(here) == TYPE_ARRAY:
			var a: Array = here
			if not part.is_valid_int() or int(part) < 0 or int(part) >= a.size():
				return [false, null]
			here = a[int(part)]
		else:
			return [false, null]
	return [true, here]


## "" when every condition in `step` holds for `got`, else why not.
static func judge(got: Variant, step: Dictionary) -> String:
	var named := 0
	for key in CONDITIONS:
		if not step.has(key):
			continue
		named += 1
		var want: Variant = step[key]
		match key:
			"is":
				if not same(got, want):
					return "is %s, expected %s" % [JSON.stringify(got), JSON.stringify(want)]
			"not":
				if same(got, want):
					return "is %s, expected anything else" % JSON.stringify(got)
			"min", "max":
				if not _number(got) or not _number(want):
					return "%s is not a number to compare with %s" % [JSON.stringify(got), key]
				var g: float = got
				var w: float = want
				if key == "min" and g < w:
					return (
						"is %s, expected at least %s" % [JSON.stringify(got), JSON.stringify(want)]
					)
				if key == "max" and g > w:
					return (
						"is %s, expected at most %s" % [JSON.stringify(got), JSON.stringify(want)]
					)
	if named == 0:
		return "names no condition (one of %s)" % ", ".join(CONDITIONS)
	return ""


## The report entry for one expect step against a recorded state.
static func check(state: Dictionary, step: Dictionary) -> Dictionary:
	var path := str(step.get("path", ""))
	var found := lookup(state, path)
	var why := "no %s in the state" % path if path == "" or not found[0] else judge(found[1], step)
	var entry := {
		"path": path,
		"note": str(step.get("note", "")),
		"tick": state.get("tick", 0),
		"got": found[1],
		"ok": why == "",
	}
	if why != "":
		entry["why"] = why
	return entry


static func same(a: Variant, b: Variant) -> bool:
	if _number(a) and _number(b):
		var x: float = a
		var y: float = b
		return absf(x - y) <= FLOAT_TOLERANCE
	if typeof(a) != typeof(b):
		return false
	return a == b


static func _number(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT
