class_name Llista
extends RefCounted
## A barri's goal list (docs/specs/llista.md, backlog 54): things to do,
## find and reach, met in any walk on the barri's layout. Its items are
## mission goals (MissionGoal), so the list is checked by the same rules
## and a bot plays it as a mission; each item adds whether it is core (the
## barri's stamp, later) and hidden (shown as a hint until found).

var id := ""
var title := ""
## The metro station the barri sits at (data/network.json).
var station := ""
var layout_path := ""
## The items as a mission: its goals, in the list's order.
var mission: Mission
var core := PackedByteArray()
var hidden := PackedByteArray()
var hints: Array[String] = []


## A list from its record and its loaded layout. Check `r.errors`.
static func from_dict(doc: Dictionary, layout: Layout, ctx: String, r: DataReader) -> Llista:
	var l := Llista.new()
	l.mission = Mission.from_dict(doc, layout, ctx, r)
	l.id = l.mission.id
	l.title = l.mission.title
	l.layout_path = l.mission.layout_path
	l.station = r.text(doc, "station", ctx)
	var seen: Dictionary[String, bool] = {}
	for d in r.dicts(doc, "goals", ctx, true):
		var gid := str(d.get("id", ""))
		if seen.has(gid):
			r.fail(ctx, "item %s is listed twice" % gid)
		seen[gid] = true
		var secret: bool = d.get("hidden", false) == true
		l.core.append(1 if d.get("core", false) == true else 0)
		l.hidden.append(1 if secret else 0)
		var hint := str(d.get("hint", ""))
		if secret and hint == "":
			r.fail(ctx, "hidden item %s needs a hint" % gid)
		l.hints.append(hint)
	if l.core.count(1) == 0:
		r.fail(ctx, "a list needs a core item or more")
	return l


func size() -> int:
	return mission.goals.size()


func item_id(i: int) -> String:
	return mission.goals[i].id


func label(i: int) -> String:
	return mission.goals[i].label


func is_core(i: int) -> bool:
	return core[i] == 1


func is_hidden(i: int) -> bool:
	return hidden[i] == 1


func ids() -> Array[String]:
	var out: Array[String] = []
	for g in mission.goals:
		out.append(g.id)
	return out


func core_ids() -> Array[String]:
	var out: Array[String] = []
	for i in size():
		if is_core(i):
			out.append(item_id(i))
	return out
