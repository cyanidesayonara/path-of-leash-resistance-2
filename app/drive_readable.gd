class_name DriveReadable
extends RefCounted
## A drive's `readable` step (backlog T14): from the camera as it stands,
## every marked thing of the named kinds (Readable) measured at 1080p and
## held to its kind's floor. The step names:
##   kinds  the kinds to measure (place_label, landmark)
##   ids    optional: only these ids
##   need   "all" (default): every one must be in frame, seen and at its
##          floor; or a number: at least that many must
##   note   what it stands for
## Its report entry sits with the expects, so a failure fails the drive the
## same way (Drive.finish). Occlusion is judged by static colliders
## (Readable.measure says what that leaves out).


static func check(cam: Camera3D, tree: SceneTree, ground_y: float, step: Dictionary) -> Dictionary:
	var kinds: Array = step.get("kinds", [])
	var ids: Array = step.get("ids", [])
	var items: Array[Dictionary] = []
	var passed := 0
	for node in Readable.all(tree):
		var m := Readable.measure(cam, node, ground_y)
		if not kinds.is_empty() and not kinds.has(m["kind"]):
			continue
		if not ids.is_empty() and not ids.has(m["id"]):
			continue
		var why := Readable.judge(m)
		if why == "":
			passed += 1
		else:
			m["why"] = why
		var px: float = m["px"]
		m["px"] = snappedf(px, 0.1)
		items.append(m)
	var need: Variant = step.get("need", "all")
	var want := items.size()
	if typeof(need) == TYPE_INT or typeof(need) == TYPE_FLOAT:
		var n: float = need
		want = int(n)
	var why_not := ""
	if items.is_empty():
		why_not = "nothing marked readable of kinds %s" % JSON.stringify(kinds)
	elif not _missing(ids, items).is_empty():
		why_not = "not marked readable: %s" % ", ".join(_missing(ids, items))
	elif passed < want:
		why_not = "%d of %d readable, %d needed: %s" % [passed, items.size(), want, _fails(items)]
	var entry := {
		"path": "readable:%s" % str(step.get("name", "readable")),
		"note": str(step.get("note", "")),
		"got": items,
		"ok": why_not == "",
	}
	if why_not != "":
		entry["why"] = why_not
	return entry


static func _missing(ids: Array, items: Array[Dictionary]) -> Array[String]:
	var found: Array[String] = []
	for m in items:
		found.append(str(m["id"]))
	var out: Array[String] = []
	for id: Variant in ids:
		if not found.has(str(id)):
			out.append(str(id))
	return out


static func _fails(items: Array[Dictionary]) -> String:
	var parts: Array[String] = []
	for m in items:
		if m.has("why"):
			parts.append("%s %s" % [m["id"], m["why"]])
	return "; ".join(parts)
