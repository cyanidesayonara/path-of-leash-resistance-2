class_name Mission
extends RefCounted
## A mission record (docs/specs/missions.md): its layout, start, route,
## goals and how many cracks a phone takes, resolved against the layout.
## MissionFiles (world/) reads the file; MissionSim plays it.

const CRACKS := 3
const WEATHERS: Array[String] = ["clear", "rain"]
const SEASONS: Array[String] = ["", "autumn", "winter"]
const FESTIVALS: Array[String] = ["festa_major"]

var id := ""
var title := ""
## The layout's path, as a session loads it.
var layout_path := ""
var start_human := Vector3.ZERO
var start_dog := Vector3.ZERO
var route: Array[Vector3] = []
var goals: Array[MissionGoal] = []
var cracks := CRACKS
## The light it is walked in, "" for the player's own; and whether the streets
## are empty, as they are at dawn (docs/specs/chases.md).
var light := ""
var quiet := false
## "clear" or "rain" (WEATHERS); the view's, as the light is.
var weather := "clear"
## The time of year (SEASONS), "" for summer. The view's, by its layout.
var season := ""
## The festival the barri keeps that day (FESTIVALS), "" on any other. The view's.
var festival := ""
## Taught one goal at a time, in order (docs/specs/first-walk.md).
var lessons := false
## The way the wind blows to on it (WindSim), zero for a still day.
var wind := Vector3.ZERO
## The boss to fight there (Bosses), "" without one.
var boss := ""
## The layout whose anchors place the boss; null without one.
var boss_layout: Layout


## A mission from its record and its loaded layout. Check `r.errors`.
static func from_dict(doc: Dictionary, layout: Layout, ctx: String, r: DataReader) -> Mission:
	var m := Mission.new()
	m.id = r.text(doc, "id", ctx)
	m.title = r.text(doc, "title", ctx)
	m.layout_path = r.text(doc, "layout", ctx)
	m.start_human = _anchor(layout, r.text(doc, "start_human", ctx, "spawn_human", false), ctx, r)
	m.start_dog = _anchor(layout, r.text(doc, "start_dog", ctx, "spawn_dog", false), ctx, r)
	var prefix := r.text(doc, "route", ctx, "route", false)
	m.route = layout.route(prefix)
	if m.route.is_empty():
		r.fail(ctx, "no route %s_0 in the layout" % prefix)
	m.cracks = maxi(1, roundi(r.num(doc, "cracks", ctx, CRACKS, false)))
	m.light = r.text(doc, "light", ctx, "", false)
	m.weather = r.text(doc, "weather", ctx, "clear", false)
	if m.weather not in WEATHERS:
		r.fail(ctx, "unknown weather %s" % m.weather)
	m.season = r.text(doc, "season", ctx, "", false)
	if m.season not in SEASONS:
		r.fail(ctx, "unknown season %s" % m.season)
	layout.season = m.season
	m.festival = r.text(doc, "festival", ctx, "", false)
	if m.festival != "" and m.festival not in FESTIVALS:
		r.fail(ctx, "unknown festival %s" % m.festival)
	m.quiet = r.flag(doc, "quiet", ctx, false)
	m.lessons = r.flag(doc, "lessons", ctx, false)
	if doc.has("wind"):
		m.wind = WindSim.towards(r.num(doc, "wind", ctx))
	m.boss = r.text(doc, "boss", ctx, "", false)
	if m.boss != "":
		m.boss_layout = layout
		var wrong := Bosses.missing(m.boss, layout)
		if wrong != "":
			r.fail(ctx, wrong)
	var records := r.dicts(doc, "goals", ctx, true)
	if records.is_empty():
		r.fail(ctx, "goals must list at least one goal")
	for d in records:
		var g := MissionGoal.from_dict(d, layout, ctx, r)
		if g != null:
			m.goals.append(g)
	return m


static func _anchor(layout: Layout, anchor: String, ctx: String, r: DataReader) -> Vector3:
	if not layout.anchors.has(anchor):
		r.fail(ctx, "no anchor %s in the layout" % anchor)
		return Vector3.ZERO
	return layout.anchors[anchor]
