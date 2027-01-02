class_name Mission
extends RefCounted
## A mission record (docs/specs/missions.md): its layout, start, route,
## goals and how many cracks a phone takes, resolved against the layout.
## MissionFiles (world/) reads the file; MissionSim plays it.

const CRACKS := 3
const WEATHERS: Array[String] = ["clear", "rain"]
const SEASONS: Array[String] = ["", "autumn", "winter"]
const FESTIVALS: Array[String] = ["festa_major", CremadaSim.KIND]

var id := ""
var title := ""
## The layout's path, as a session loads it.
var layout_path := ""
var start_human := Vector3.ZERO
var start_dog := Vector3.ZERO
var route: Array[Vector3] = []
var goals: Array[MissionGoal] = []
## Extras for two pairs (docs/specs/coop.md), and how many of `goals` are
## those, at its end (for_players): a bonus, never counted in the stars.
var coop_goals: Array[MissionGoal] = []
var bonus := 0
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
## Where it is walked: its anchors place the boss and the devils.
var layout: Layout


## A mission from its record and its loaded layout. Check `r.errors`.
static func from_dict(doc: Dictionary, p_layout: Layout, ctx: String, r: DataReader) -> Mission:
	var m := Mission.new()
	m.layout = p_layout
	m.id = r.text(doc, "id", ctx)
	m.title = r.text(doc, "title", ctx)
	m.layout_path = r.text(doc, "layout", ctx)
	m.start_human = _anchor(p_layout, r.text(doc, "start_human", ctx, "spawn_human", false), ctx, r)
	m.start_dog = _anchor(p_layout, r.text(doc, "start_dog", ctx, "spawn_dog", false), ctx, r)
	var prefix := r.text(doc, "route", ctx, "route", false)
	m.route = p_layout.route(prefix)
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
	p_layout.season = m.season
	m.festival = r.text(doc, "festival", ctx, "", false)
	if m.festival != "" and m.festival not in FESTIVALS:
		r.fail(ctx, "unknown festival %s" % m.festival)
	p_layout.keep(m.festival)
	if m.festival == CremadaSim.KIND and CremadaSim.spots_of(p_layout).is_empty():
		r.fail(ctx, "no devils dance in the layout")
	m.quiet = r.flag(doc, "quiet", ctx, false)
	StreetDay.pack_up(m, p_layout)
	m.lessons = r.flag(doc, "lessons", ctx, false)
	if doc.has("wind"):
		m.wind = WindSim.towards(r.num(doc, "wind", ctx))
	m.boss = r.text(doc, "boss", ctx, "", false)
	if m.boss != "":
		var wrong := Bosses.missing(m.boss, p_layout)
		if wrong != "":
			r.fail(ctx, wrong)
	var records := r.dicts(doc, "goals", ctx, true)
	if records.is_empty():
		r.fail(ctx, "goals must list at least one goal")
	for d in records:
		var g := MissionGoal.from_dict(d, p_layout, ctx, r)
		if g != null:
			m.goals.append(g)
	if doc.has("coop_goals"):
		for d in r.dicts(doc, "coop_goals", ctx, false):
			var g := MissionGoal.from_dict(d, p_layout, ctx, r)
			if g != null:
				m.coop_goals.append(g)
	return m


## The goals the stars count: all but the co-op extras.
func core_goals() -> int:
	return goals.size() - bonus


## Returns a view of this mission with coop_goals appended when players > 1.
func for_players(players: int) -> Mission:
	if players <= 1 or coop_goals.is_empty() or bonus > 0:
		return self
	var copy := Mission.new()
	copy.id = id
	copy.title = title
	copy.layout_path = layout_path
	copy.start_human = start_human
	copy.start_dog = start_dog
	copy.route = route
	copy.goals = goals.duplicate()
	copy.goals.append_array(coop_goals)
	copy.coop_goals = coop_goals
	copy.bonus = coop_goals.size()
	copy.cracks = cracks
	copy.light = light
	copy.quiet = quiet
	copy.weather = weather
	copy.season = season
	copy.festival = festival
	copy.lessons = lessons
	copy.wind = wind
	copy.boss = boss
	copy.layout = layout
	return copy


static func _anchor(p_layout: Layout, anchor: String, ctx: String, r: DataReader) -> Vector3:
	if not p_layout.anchors.has(anchor):
		r.fail(ctx, "no anchor %s in the layout" % anchor)
		return Vector3.ZERO
	return p_layout.anchors[anchor]


## Whether the humans stand and wait for any of the goals.
func waits() -> bool:
	for g in goals:
		if g.waits >= 0:
			return true
	return false
