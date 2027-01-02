class_name MissionGoal
extends RefCounted
## One goal of a mission (docs/specs/missions.md, item 3): what to do and
## where, resolved against the layout when the mission loads.

enum Kind {
	VISIT,
	WRAP,
	SCATTER,
	WHIRL,
	SNIFF,
	MARK,
	DIG,
	NEAR_MISS,
	BOOP,
	ROSETTE,
	WRAP_GEGANT,
	COMBO,
	BOSS,
	FUNICULAR,
	TRACA,
	TRAIN,
	DOMINO,
	SPRAY,
	WAVE,
	CASTELL,
	KITE,
	BOAR,
	OLLIE,
	CHASE,
	CHAIRS,
	SPARKS,
	CREMADA,
	SWIM,
	PEST,
	BELL,
	LETTERS,
	COOP,
	FIND,
	SCENE
}

const KINDS: Dictionary[String, Kind] = {
	"visit": Kind.VISIT,
	"wrap": Kind.WRAP,
	"scatter": Kind.SCATTER,
	"whirl": Kind.WHIRL,
	"sniff": Kind.SNIFF,
	"mark": Kind.MARK,
	"dig": Kind.DIG,
	"near_miss": Kind.NEAR_MISS,
	"boop": Kind.BOOP,
	"rosette": Kind.ROSETTE,
	"wrap_gegant": Kind.WRAP_GEGANT,
	"combo": Kind.COMBO,
	"boss": Kind.BOSS,
	"funicular": Kind.FUNICULAR,
	"traca": Kind.TRACA,
	"train": Kind.TRAIN,
	"domino": Kind.DOMINO,
	"spray": Kind.SPRAY,
	"wave": Kind.WAVE,
	"castell": Kind.CASTELL,
	"kite": Kind.KITE,
	"boar": Kind.BOAR,
	"ollie": Kind.OLLIE,
	"chase": Kind.CHASE,
	"chairs": Kind.CHAIRS,
	"sparks": Kind.SPARKS,
	"cremada": Kind.CREMADA,
	"swim": Kind.SWIM,
	"pest": Kind.PEST,
	"bell": Kind.BELL,
	"letters": Kind.LETTERS,
	"coop": Kind.COOP,
	"find": Kind.FIND,
	"scene": Kind.SCENE,
}
const PEST_WHATS: Array[String] = ["", "pickpocket", "dog", "ko"]
const COOP_WHATS: Array[String] = [
	"", "maypole", "sync_whirl", "team_save", "cross", "caught", "bail"
]
## Each business kind's DogBusiness act.
const ACTS: Dictionary[Kind, DogBusiness.Act] = {
	Kind.SNIFF: DogBusiness.Act.SNIFF,
	Kind.MARK: DogBusiness.Act.MARK,
	Kind.DIG: DogBusiness.Act.DIG,
}
const VISIT_RADIUS := 1.5  # m

var id := ""
var label := ""
## How it is done, for a walk of lessons; "" without one.
var hint := ""
## The pole a lesson is shown at before it is asked for; null for none.
var shown: Solid
## The route point the humans wait at until this is met; -1 for none.
var waits := -1
var kind: Kind = Kind.VISIT
## The anchor to visit, or the centre of the solid to wrap.
var at := Vector3.ZERO
var foot := 0.0  # height of the floor the solid to wrap stands on
var radius := VISIT_RADIUS
## Turns to wind (wrap), bursts (scatter), whirls (whirl), acts or the
## points one banked chain must reach (combo).
var amount := 1.0
## What a chase goal counts (SweeperSim.tally), or which scene it is.
var what := ""
## The one solid a business goal names; null for any.
var solid: Solid
## A visit to a whole plaza (its paving): met where she steps onto it, not
## at its middle. Null for a visit by radius.
var area: Solid


## A goal from its record, or null with the reason in `r`.
static func from_dict(d: Dictionary, layout: Layout, ctx: String, r: DataReader) -> MissionGoal:
	var g := MissionGoal.new()
	g.id = r.text(d, "id", ctx)
	var here := "%s goal %s" % [ctx, g.id]
	g.label = r.text(d, "label", here)
	g.hint = r.text(d, "hint", here, "", false)
	g.waits = roundi(r.num(d, "waits", here, -1.0, false))
	var show_at := r.text(d, "shown", here, "", false)
	if show_at != "":
		g.shown = layout.solid(show_at)
		if g.shown == null:
			r.fail(here, "no solid %s in the layout" % show_at)
			return null
	var kind_name := r.text(d, "kind", here)
	if not KINDS.has(kind_name):
		r.fail(here, "unknown kind %s" % kind_name)
		return null
	g.kind = KINDS[kind_name]
	match g.kind:
		Kind.VISIT:
			var anchor := r.text(d, "anchor", here)
			if not layout.anchors.has(anchor):
				r.fail(here, "no anchor %s in the layout" % anchor)
				return null
			g.at = layout.anchors[anchor]
			if d.has("area"):
				var ground := r.text(d, "area", here)
				g.area = layout.solid(ground)
				if g.area == null or g.area.kind.shape != KindRecord.Shape.GROUND:
					r.fail(here, "no ground %s in the layout" % ground)
					return null
			g.radius = r.num(d, "radius", here, VISIT_RADIUS, false)
		Kind.WRAP:
			var solid_id := r.text(d, "solid", here)
			var s := layout.solid(solid_id)
			if s == null:
				r.fail(here, "no solid %s in the layout" % solid_id)
				return null
			g.at = s.center
			g.foot = s.bottom()
			g.amount = r.num(d, "turns", here, 1.0, false)
		Kind.SCATTER, Kind.WHIRL, Kind.NEAR_MISS, Kind.BOOP, Kind.ROSETTE, Kind.WRAP_GEGANT, Kind.BOSS:
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.CHASE:
			g.what = r.text(d, "what", here)
			g.amount = r.num(d, "count", here)
			if not SweeperSim.TALLIES.has(g.what):
				r.fail(here, "a chase does not count %s" % g.what)
				return null
		Kind.FUNICULAR:
			var by := r.text(d, "anchor", here)
			if not layout.anchors.has(by) or Funicular.stops_of(layout).is_empty():
				r.fail(here, "no funicular passes anchor %s in the layout" % by)
				return null
			g.at = layout.anchors[by]
			g.radius = r.num(d, "radius", here, Funicular.WATCH_RADIUS, false)
		Kind.TRACA:
			if TracaSim.ends_of(layout).is_empty():
				r.fail(here, "no firecrackers hang in the layout")
				return null
			g.at = (layout.anchors[TracaSim.WEST] + layout.anchors[TracaSim.EAST]) * 0.5
			g.at.y = layout.ground_y
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.SPARKS, Kind.CREMADA:
			var devils := CremadaSim.spots_of(layout)
			var him := layout.solid(CremadaSim.DIMONI)
			if devils.is_empty() or him == null:
				r.fail(here, "no devils dance in the layout")
				return null
			g.at = devils[0] if g.kind == Kind.SPARKS else him.center
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.DOMINO:
			var tables := DominoSim.tables_of(layout)
			if tables.is_empty():
				r.fail(here, "nobody plays dominoes in the layout")
				return null
			g.at = tables[0]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.SPRAY:
			if SpraySim.spots_of(layout).is_empty():
				r.fail(here, "nobody paints a wall in the layout")
				return null
			g.at = layout.anchors[SpraySim.ZONE]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.WAVE:
			var washed := WaveSim.ground_of(layout)
			if not washed.has_area():
				r.fail(here, "no wave breaks in the layout")
				return null
			var mid := washed.get_center()
			g.at = Vector3(mid.x, layout.ground_y, mid.y)
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.KITE:
			var sky := KiteSim.spots_of(layout)
			if sky.is_empty():
				r.fail(here, "nobody flies a kite in the layout")
				return null
			g.at = sky[2]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.BOAR:
			var herd := BoarSim.round_of(layout)
			if herd.is_empty():
				r.fail(here, "no boars live in the layout")
				return null
			g.at = herd[0]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.OLLIE:
			var ends := SkaterSim.ends_of(layout)
			if ends.is_empty():
				r.fail(here, "nobody skates in the layout")
				return null
			g.at = (ends[0] + ends[1]) * 0.5
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.CHAIRS:
			var stacked := ChairTower.spot_of(layout)
			if stacked.is_empty():
				r.fail(here, "nobody sells chairs in the layout")
				return null
			g.at = stacked[0]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.BELL:
			var rung := BellRopeSim.spot_of(layout)
			if rung.is_empty():
				r.fail(here, "no cloister bell hangs in the layout")
				return null
			g.at = rung[0]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.LETTERS:
			if not LeashLettersSim.has_in(layout):
				r.fail(here, "no LEASH letters in the layout")
				return null
			var preview := LeashLettersSim.new(layout, 1)
			g.at = preview.spots[0]
			g.amount = r.num(d, "count", here, float(preview.spots.size()), false)
		Kind.FIND:
			if not BuriedFind.has_in(layout.solids):
				r.fail(here, "nothing is buried in the layout")
				return null
		Kind.SCENE:
			g.what = r.text(d, "what", here)
			if not StreetScenes.has_in(layout, g.what):
				r.fail(here, "no scene %s in the layout" % g.what)
				return null
			g.at = layout.anchors[StreetScenes.ANCHOR + g.what]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.COOP:
			g.what = r.text(d, "what", here, "", false)
			if g.what not in COOP_WHATS:
				r.fail(here, "a coop goal does not count %s" % g.what)
				return null
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.CASTELL:
			var towers := PinyaSim.spot_of(layout)
			if towers.is_empty():
				r.fail(here, "no colla rehearses in the layout")
				return null
			g.at = towers[0]
			g.amount = r.num(d, "count", here, 1.0, false)
		Kind.TRAIN:
			var under := r.text(d, "anchor", here)
			if not layout.anchors.has(under) or CoastTrain.ends_of(layout).is_empty():
				r.fail(here, "no train passes over anchor %s in the layout" % under)
				return null
			g.at = layout.anchors[under]
			g.radius = r.num(d, "radius", here, CoastTrain.OVER_RADIUS, false)
		Kind.SWIM:
			var by := r.text(d, "anchor", here)
			if layout.sea == null or not layout.anchors.has(by):
				r.fail(here, "nobody swims at anchor %s in the layout" % by)
				return null
			g.at = layout.anchors[by]
			g.amount = r.num(d, "seconds", here, 10.0, false)
		Kind.COMBO:
			g.amount = r.num(d, "points", here, 500.0, false)
		Kind.PEST:
			var spawns := PestSim.spawns_of(layout)
			if spawns.is_empty():
				r.fail(here, "no street pests in the layout")
				return null
			g.what = r.text(d, "what", here, "", false)
			if g.what not in PEST_WHATS:
				r.fail(here, "a pest goal does not count %s" % g.what)
				return null
			g.amount = r.num(d, "count", here, 1.0, false)
			g.at = spawns[0]["pos"]
		Kind.SNIFF, Kind.MARK, Kind.DIG:
			g.amount = r.num(d, "count", here, 1.0, false)
			if d.has("solid"):
				var named := r.text(d, "solid", here)
				g.solid = layout.solid(named)
				if g.solid == null:
					r.fail(here, "no solid %s in the layout" % named)
					return null
				if g.solid.kind.business & ACTS[g.kind] == 0:
					r.fail(here, "%s is not a spot to %s" % [named, kind_name])
					return null
	return g
