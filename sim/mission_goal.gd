class_name MissionGoal
extends RefCounted
## One goal of a mission (docs/specs/missions.md, item 3): what to do and
## where, resolved against the layout when the mission loads.

enum Kind { VISIT, WRAP, SCATTER, WHIRL }

const KINDS: Dictionary[String, Kind] = {
	"visit": Kind.VISIT,
	"wrap": Kind.WRAP,
	"scatter": Kind.SCATTER,
	"whirl": Kind.WHIRL,
}
const VISIT_RADIUS := 1.5  # m

var id := ""
var label := ""
var kind: Kind = Kind.VISIT
## The anchor to visit, or the centre of the solid to wrap.
var at := Vector3.ZERO
var radius := VISIT_RADIUS
## Turns to wind (wrap), bursts (scatter) or whirls (whirl).
var amount := 1.0


## A goal from its record, or null with the reason in `r`.
static func from_dict(d: Dictionary, layout: Layout, ctx: String, r: DataReader) -> MissionGoal:
	var g := MissionGoal.new()
	g.id = r.text(d, "id", ctx)
	var here := "%s goal %s" % [ctx, g.id]
	g.label = r.text(d, "label", here)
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
			g.radius = r.num(d, "radius", here, VISIT_RADIUS, false)
		Kind.WRAP:
			var solid_id := r.text(d, "solid", here)
			var s := layout.solid(solid_id)
			if s == null:
				r.fail(here, "no solid %s in the layout" % solid_id)
				return null
			g.at = s.center
			g.amount = r.num(d, "turns", here, 1.0, false)
		Kind.SCATTER, Kind.WHIRL:
			g.amount = r.num(d, "count", here, 1.0, false)
	return g
