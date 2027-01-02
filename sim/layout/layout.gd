class_name Layout
extends RefCounted
## A playable area parsed from a TownMapV2 document (docs/specs/layout.md):
## every placed thing as a Solid with its registry record, and the named
## anchors gameplay binds to. Validation follows validateTownMapV2 in
## docs/reference/townmap-v2/schema.ts, plus PoLR 2's `props` extension.

const FLOOR_HEIGHT := 3.2  # m per storey
const SLAB := 0.2  # m, thickness of ground, road and sidewalk slabs
const TOUCH := 0.05  # m from a street that a wall still stands on
const WALK_AROUND_CLEARANCE := 1.5  # m, as in schema.ts
## The anchor kinds in use; any other is a typo. Six barris once named
## their pigeons "pigeon", which nothing read, so no flock landed there
## (backlog T13). Some kinds are read by kind, some by id prefix.
const ANCHOR_KINDS: Array[String] = [
	"bell",
	"boar",
	"camera",
	"castellers",
	"crowd",
	"flock",
	"funicular",
	"gegant",
	"boss",
	"hazard",
	"kite",
	"letter",
	"musician",
	"petanca",
	"pest_dog",
	"pickpocket",
	"pinya",
	"place",
	"poi",
	"ride",
	"car",
	"sell",
	"hawk",
	"cheat",
	"route",
	"sit",
	"skate",
	"snack",
	"chairs",
	"spawn",
	"spot",
	"spray",
	"stand",
	"watch",
	"start",
	"traca",
	"diable",
	"train",
	"wave",
	"scene",
]

var world_bounds := Rect2()
var ground_y := 0.0
var sea_level := 0.0
## The look this layout is drawn in (data/styles/<style>.json); the sim
## never reads it.
var style := "gracia"
## View-only camera hint from manifest.camera (e.g. side_lock); ignored by the sim.
var camera_spec: Dictionary = {}
## The time of year of the walk on it (Mission.season), "" for summer; as above.
var season := ""
var district_bounds: Dictionary[String, Rect2] = {}
var solids: Array[Solid] = []
## Loose props (KindRecord.loose): drawn and knocked about by the view's
## physics, never part of the sim, so never in `solids`.
var loose: Array[Solid] = []
var anchors: Dictionary[String, Vector3] = {}
var anchor_kinds: Dictionary[String, String] = {}
var anchor_labels: Dictionary[String, String] = {}
## Which way whoever is there looks, where the data says (0 is south, +z).
var anchor_yaws: Dictionary[String, float] = {}
## Parts of the document read but not built yet (crossings).
var notes: Array[String] = []

## Its streets that bend, the paving of each (Solid.bend says how).
var bent: Array[Solid] = []

## The sea to swim in, where there is one.
var sea: SwimSea
## What is only there on a festival (a prop's `festival`), by festival, until
## `keep` puts it out.
var festive: Dictionary[String, Array] = {}

var _for_festival := ""
var _ids: Dictionary[String, bool] = {}
var _drawn: Array[Solid] = []


func solid(id: String) -> Solid:
	for s in drawn():
		if s.id == id:
			return s
	return null


## What there is to draw: every solid, but where a street bends its houses and its
## paving whole, not the pieces a body meets.
func drawn() -> Array[Solid]:
	return solids if bent.is_empty() else _drawn


func anchor(id: String) -> Vector3:
	assert(anchors.has(id), "no anchor %s" % id)
	return anchors.get(id, Vector3.ZERO)


## The anchors prefix_0, prefix_1, ... in order, up to the first gap.
func route(prefix: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	while anchors.has("%s_%d" % [prefix, out.size()]):
		out.append(anchors["%s_%d" % [prefix, out.size()]])
	return out


## Every route prefix: anchors named <prefix>_0, sorted.
func route_names() -> Array[String]:
	var out: Array[String] = []
	for id: String in anchors:
		if id.ends_with("_0"):
			out.append(id.trim_suffix("_0"))
	out.sort()
	return out


static func from_dict(doc: Dictionary, reg: Registry, r: DataReader) -> Layout:
	var lay := Layout.new()
	var m := r.obj(doc, "manifest", "layout")
	if int(r.num(m, "version", "manifest")) != 2:
		r.fail("manifest", "version must be 2")
	if r.text(m, "units", "manifest") != "meters":
		r.fail("manifest", "units must be meters")
	lay.world_bounds = _bounds(r.obj(m, "worldBounds", "manifest"), "worldBounds", r)
	lay.ground_y = r.num(m, "groundY", "manifest")
	lay.sea_level = r.num(m, "seaLevel", "manifest")
	lay.style = r.text(m, "style", "manifest", lay.style, false)
	if m.has("camera"):
		lay.camera_spec = r.obj(m, "camera", "manifest")
	for d in r.dicts(doc, "districts", "layout", true):
		lay._district(d, reg, r)
	if doc.has("swim"):
		lay.sea = SwimSea.from_dict(r.obj(doc, "swim", "layout"), r)
	return lay


## Puts out what is only there on `festival`; the walk that keeps it says so
## (Mission.festival) before anything is built.
func keep(festival: String) -> void:
	for s: Solid in festive.get(festival, []):
		solids.append(s)
		if not bent.is_empty():
			_drawn.append(s)
	festive.erase(festival)


## Takes every solid of `kinds` away, and the anchor `id`, as if they had never been
## there: before anything is built (StreetDay).
func take_away(kinds: Array[String]) -> void:
	var stays := func(s: Solid) -> bool: return s.kind.id not in kinds
	solids.assign(solids.filter(stays))
	_drawn.assign(_drawn.filter(stays))


func forget(id: String) -> void:
	for about: Dictionary in [anchors, anchor_kinds, anchor_labels, anchor_yaws]:
		about.erase(id)


func _district(d: Dictionary, reg: Registry, r: DataReader) -> void:
	var id := r.text(d, "id", "district")
	var ctx := "district %s" % id
	if district_bounds.has(id):
		r.fail(ctx, "duplicate district id")
	var b := _bounds(r.obj(d, "bounds", ctx), ctx + " bounds", r)
	if not world_bounds.encloses(b):
		r.fail(ctx, "bounds lie outside manifest.worldBounds")
	for other: String in district_bounds:
		if _overlaps(b, district_bounds[other]):
			r.fail(ctx, "overlaps district %s" % other)
	district_bounds[id] = b
	for s in r.dicts(d, "surfaces", ctx):
		_surface(s, id, b, reg, r)
	for road in r.dicts(d, "roads", ctx):
		_road(road, id, reg, r)
	_parcels(r.dicts(d, "parcels", ctx), id, b, reg, r)
	for bar in r.dicts(d, "barriers", ctx):
		_barrier(bar, id, reg, r)
	for p in r.dicts(d, "props", ctx):
		_for_festival = r.text(p, "festival", ctx, "", false)
		_prop(p, id, b, reg, r)
	_for_festival = ""
	for a in r.dicts(d, "anchors", ctx):
		_anchor(a, id, b, r)
	var crossings := r.dicts(d, "crossings", ctx)
	if not crossings.is_empty():
		notes.append("%s: %d crossings not built yet" % [ctx, crossings.size()])


func _surface(s: Dictionary, district: String, b: Rect2, reg: Registry, r: DataReader) -> void:
	var id := r.text(s, "id", "surface")
	var ctx := "surface %s" % id
	var rect := _bounds(s, ctx, r)
	if not b.encloses(rect):
		r.fail(ctx, "lies outside district %s bounds" % district)
	var top := r.num(s, "elevation", ctx, ground_y, false)
	var slope_axis := 0
	var slope_at0 := 0.0
	var slope_at1 := 0.0
	var slide_boost := 0.0
	if s.has("grade"):
		var g := r.obj(s, "grade", ctx)
		var axis := r.text(g, "axis", ctx, "x", false)
		if axis == "x":
			slope_axis = 1
		elif axis == "z":
			slope_axis = 2
		else:
			r.fail(ctx, "grade axis must be x or z")
		slope_at0 = r.num(g, "at0", ctx)
		slope_at1 = r.num(g, "at1", ctx)
		slide_boost = r.num(g, "slide_boost", ctx, 0.0, false)
		top = (slope_at0 + slope_at1) * 0.5
	var deck := r.flag(s, "deck", ctx)  # a floor over another one
	var drop := r.flag(s, "drop", ctx)  # stepping off this edge is allowed
	if s.has("stairs"):
		_stairs(r.obj(s, "stairs", ctx), id, rect, top, district, reg, r, deck)
		return
	var c := Vector3(rect.get_center().x, top - SLAB * 0.5, rect.get_center().y)
	var h := Vector3(rect.size.x * 0.5, SLAB * 0.5, rect.size.y * 0.5)
	var laid := Solid.make(id, reg.get_kind("deck" if deck else "ground"), district, c, h)
	laid.slope_axis = slope_axis
	laid.slope_at0 = slope_at0
	laid.slope_at1 = slope_at1
	laid.slide_boost = slide_boost
	laid.drop_ok = drop
	if s.has("bend"):
		var bend := Bend.new()
		bend.rect = rect
		var line := Bend.checked(r.points(s, "bend", ctx), ctx, r)
		if rect.size.y >= rect.size.x:
			bend.west = line
			bend.east = line
		else:
			bend.north = line
			bend.south = line
		if bent.is_empty():
			_drawn = solids.duplicate()
		bent.append(laid)
		_add_bent(laid, bend, BentBlock.floor_of(laid, bend), r)
		return
	_add(laid, r)


## A flight up from `low` at the surface's z1 toward its z0, or the way `up`
## says, a slab a step (docs/specs/layout.md): the last one is the landing.
func _stairs(
	d: Dictionary,
	id: String,
	rect: Rect2,
	low: float,
	district: String,
	reg: Registry,
	r: DataReader,
	deck := false
) -> void:
	var ctx := "stairs %s" % id
	var steps := int(r.num(d, "steps", ctx))
	var rise := r.num(d, "rise", ctx)
	var tread := r.num(d, "tread", ctx)
	var up := r.text(d, "up", ctx) if d.has("up") else "n"
	var room := rect.size.x if up in ["e", "w"] else rect.size.y
	if not up in ["n", "s", "e", "w"]:
		r.fail(ctx, "goes up n, s, e or w")
		return
	if steps < 1 or rise <= 0.0 or rise > Collide.STEP_UP or tread * steps > room + tread:
		r.fail(ctx, "needs steps a body can climb, that fit between its ends")
		return
	var across := up in ["e", "w"]
	var ends := (
		Vector2(rect.position.x, rect.end.x) if across else Vector2(rect.position.y, rect.end.y)
	)
	var back := up in ["n", "w"]  # toward the lower number
	var at := ends.y if back else ends.x
	var kind := reg.get_kind("deck" if deck else "ground")
	for n in range(1, steps + 1):
		var to := at - tread if back else at + tread
		if n == steps:
			to = ends.x if back else ends.y
		var mid := (at + to) * 0.5
		var deep := absf(at - to) * 0.5
		var c := Vector3(rect.get_center().x, low + rise * n - SLAB * 0.5, mid)
		var h := Vector3(rect.size.x * 0.5, SLAB * 0.5, deep)
		if across:
			c = Vector3(mid, c.y, rect.get_center().y)
			h = Vector3(deep, h.y, rect.size.y * 0.5)
		_add(Solid.make("%s_%d" % [id, n], kind, district, c, h), r)
		at = to


func _road(road: Dictionary, district: String, reg: Registry, r: DataReader) -> void:
	var id := r.text(road, "id", "road")
	var ctx := "road %s" % id
	var pts := r.points(road, "points", ctx)
	var cw := r.num(road, "carriagewayWidth", ctx)
	var left := r.num(road, "sidewalkLeft", ctx)
	var right := r.num(road, "sidewalkRight", ctx)
	var curb := r.num(road, "curbHeight", ctx)
	if pts.size() < 2:
		r.fail(ctx, "needs at least 2 points")
	if cw <= 0.0:
		r.fail(ctx, "carriagewayWidth must be positive")
	if left < 0.0 or right < 0.0:
		r.fail(ctx, "sidewalk widths cannot be negative")
	var base := ground_y - SLAB
	for i in maxi(pts.size() - 1, 0):
		var a := pts[i]
		var e := pts[i + 1]
		var seg := "%s/%d" % [id, i]
		var road_kind := reg.get_kind("road")
		var walk_kind := reg.get_kind("sidewalk")
		_add(Solid.along(seg, road_kind, district, a, e, base, Vector2(SLAB, cw) * 0.5), r)
		# Left is the side a walker facing from a to b has on their left.
		var n := (e - a).orthogonal().normalized()
		var raised := Vector2(SLAB + curb, 0.0) * 0.5
		if left > 0.0:
			var o := n * (cw + left) * 0.5
			var hl := raised + Vector2(0.0, left * 0.5)
			_add(Solid.along(seg + "/left", walk_kind, district, a + o, e + o, base, hl), r)
		if right > 0.0:
			var o := -n * (cw + right) * 0.5
			var hr := raised + Vector2(0.0, right * 0.5)
			_add(Solid.along(seg + "/right", walk_kind, district, a + o, e + o, base, hr), r)


func _parcels(
	parcels: Array[Dictionary], district: String, b: Rect2, reg: Registry, r: DataReader
) -> void:
	var rects: Array[Rect2] = []
	for p in parcels:
		var id := r.text(p, "id", "parcel")
		var ctx := "parcel %s" % id
		var rect := _bounds(p, ctx, r)
		rects.append(rect)
		if not b.encloses(rect):
			r.fail(ctx, "lies outside district %s bounds" % district)
		var floors := r.num(p, "floors", ctx)
		if floors <= 0.0:
			r.fail(ctx, "floors must be positive")
		var base := r.num(p, "baseY", ctx, ground_y, false)
		var h := floors * FLOOR_HEIGHT
		var c := Vector3(rect.get_center().x, base + h * 0.5, rect.get_center().y)
		var half := Vector3(rect.size.x * 0.5, h * 0.5, rect.size.y * 0.5)
		var house := Solid.make(id, reg.get_kind("building"), district, c, half)
		var bend := null if r.flag(p, "straight", ctx) else _bend_of(rect)
		if bend != null:
			_add_bent(house, bend, BentBlock.pieces(house, bend), r)
		else:
			_add(house, r)
	for street in bent:
		_edges(street)
	for i in parcels.size():
		for j in range(i + 1, parcels.size()):
			var pair := "parcels %s and %s" % [parcels[i].get("id"), parcels[j].get("id")]
			if _overlaps(rects[i], rects[j]):
				r.fail(pair, "overlap")
			elif parcels[i].get("walkAround", false) or parcels[j].get("walkAround", false):
				if _gap(rects[i], rects[j]) < WALK_AROUND_CLEARANCE:
					r.fail(
						pair,
						"closer than %.1f m around a walkAround parcel" % WALK_AROUND_CLEARANCE
					)


func _barrier(bar: Dictionary, district: String, reg: Registry, r: DataReader) -> void:
	var id := r.text(bar, "id", "barrier")
	var ctx := "barrier %s" % id
	var kind := _kind(reg, r.text(bar, "kind", ctx), ctx, r)
	var pts := r.points(bar, "points", ctx)
	var h := r.num(bar, "height", ctx)
	var base := r.num(bar, "baseY", ctx, ground_y, false)
	if pts.size() < 2:
		r.fail(ctx, "needs at least 2 points")
	if h <= 0.0:
		r.fail(ctx, "height must be positive")
	if kind == null:
		return
	var t := kind.thickness if kind.thickness > 0.0 else 0.2
	for i in maxi(pts.size() - 1, 0):
		var seg := "%s/%d" % [id, i]
		var half := Vector2(h, t) * 0.5
		_add(Solid.along(seg, kind, district, pts[i], pts[i + 1], base, half), r)


func _prop(p: Dictionary, district: String, b: Rect2, reg: Registry, r: DataReader) -> void:
	var id := r.text(p, "id", "prop")
	var ctx := "prop %s" % id
	var kind := _kind(reg, r.text(p, "kind", ctx), ctx, r)
	var at := Vector2(r.num(p, "x", ctx), r.num(p, "z", ctx))
	if not _contains(b, at):
		r.fail(ctx, "lies outside district %s bounds" % district)
	if kind == null:
		return
	var base := r.num(p, "y", ctx, ground_y, false)
	var yaw := deg_to_rad(r.num(p, "yaw", ctx, 0.0, false))
	var variant := r.text(p, "variant", ctx, "", false)
	match kind.shape:
		KindRecord.Shape.POLE:
			var h := r.num(p, "height", ctx, kind.height, false)
			var c := Vector3(at.x, base + h * 0.5, at.y)
			var pole := Solid.make(
				id, kind, district, c, Vector3(kind.radius, h * 0.5, kind.radius)
			)
			pole.variant = variant
			_add(pole, r)
		KindRecord.Shape.BAR:
			var to := DataReader.pair(p.get("to"))
			if not to.is_finite():
				r.fail(ctx, "a bar needs to: [x, z]")
				return
			var y := r.num(p, "height", ctx, kind.height, false)
			var half := Vector2(kind.radius, kind.radius)
			var bar := Solid.along(id, kind, district, at, to, base + y - 2.0 * kind.radius, half)
			bar.variant = variant
			_add(bar, r)
		KindRecord.Shape.BOX:
			var c := Vector3(at.x, base + kind.size.y * 0.5, at.y)
			var box := Solid.make(id, kind, district, c, kind.size * 0.5, yaw)
			box.variant = variant
			_add(box, r)
		KindRecord.Shape.GROUND:
			r.fail(ctx, "ground kinds are placed as surfaces, not props")


func _anchor(a: Dictionary, district: String, b: Rect2, r: DataReader) -> void:
	var id := r.text(a, "id", "anchor")
	var ctx := "anchor %s" % id
	var at := Vector2(r.num(a, "x", ctx), r.num(a, "z", ctx))
	if not _contains(b, at):
		r.fail(ctx, "lies outside district %s bounds" % district)
	if anchors.has(id):
		r.fail(ctx, "duplicate anchor id")
	anchors[id] = Vector3(at.x, r.num(a, "y", ctx, ground_y, false), at.y)
	anchor_kinds[id] = r.text(a, "kind", ctx)
	if anchor_kinds[id] not in ANCHOR_KINDS:
		r.fail(ctx, "unknown kind %s" % anchor_kinds[id])
	anchor_labels[id] = r.text(a, "label", ctx, id, false)
	if a.has("yaw"):
		anchor_yaws[id] = deg_to_rad(r.num(a, "yaw", ctx))


func _add(s: Solid, r: DataReader) -> void:
	if s.kind == null:
		r.fail("solid %s" % s.id, "has no registry record")
		return
	if _ids.has(s.id):
		r.fail("solid %s" % s.id, "duplicate id")
	_ids[s.id] = true
	if _for_festival != "":
		var kept: Array = festive.get_or_add(_for_festival, [])
		kept.append(s)
	elif s.kind.loose:
		loose.append(s)
	else:
		solids.append(s)
		if not bent.is_empty() and s.piece_of == "":
			_drawn.append(s)


## How the walls of a block stand, each along its own street; null where none of
## them bends.
func _bend_of(block: Rect2) -> Bend:
	var out := Bend.new()
	out.rect = block
	for street in bent:
		var s := street.bend.rect
		if not s.grow(TOUCH).intersects(block):
			continue
		if not street.bend.west.is_empty():
			if not Bend.touches(street.bend.west, block.position.y, block.end.y):
				continue
			if absf(s.end.x - block.position.x) < TOUCH:
				out.west = Bend.joined(out.west, street.bend.west)
			elif absf(s.position.x - block.end.x) < TOUCH:
				out.east = Bend.joined(out.east, street.bend.west)
		elif Bend.touches(street.bend.north, block.position.x, block.end.x):
			if absf(s.end.y - block.position.y) < TOUCH:
				out.north = Bend.joined(out.north, street.bend.north)
			elif absf(s.position.y - block.end.y) < TOUCH:
				out.south = Bend.joined(out.south, street.bend.north)
	return out if out.most() != Vector2.ZERO else null


## The paving of a street goes off with the blocks beside it, and nowhere else: on
## a square, or by a block that stands straight, its edge is where it was.
func _edges(street: Solid) -> void:
	var on := street.bend.rect
	var along_z := not street.bend.west.is_empty()
	var line := street.bend.west if along_z else street.bend.north
	var low: Array[Vector2] = []
	var high: Array[Vector2] = []
	for s in _drawn:
		if s.kind.id != "building" or s.bend == null:
			continue
		var b := s.bend.rect
		var span := Vector2(b.position.y, b.end.y) if along_z else Vector2(b.position.x, b.end.x)
		var near := on.position.x - b.end.x if along_z else on.position.y - b.end.y
		var far := b.position.x - on.end.x if along_z else b.position.y - on.end.y
		if absf(near) < TOUCH:
			low.append(span)
		elif absf(far) < TOUCH:
			high.append(span)
	street.bend.middle = line
	if along_z:
		street.bend.west = Bend.only(line, low)
		street.bend.east = Bend.only(line, high)
	else:
		street.bend.north = Bend.only(line, low)
		street.bend.south = Bend.only(line, high)


## `whole`, to be drawn along the bend, and the `pieces` of it that are there.
func _add_bent(whole: Solid, bend: Bend, pieces: Array[Solid], r: DataReader) -> void:
	whole.bend = bend
	_drawn.append(whole)
	for p in pieces:
		p.piece_of = whole.id
		_add(p, r)


static func _kind(reg: Registry, id: String, ctx: String, r: DataReader) -> KindRecord:
	var k := reg.get_kind(id)
	if k == null:
		r.fail(ctx, "kind %s is not in the registry" % id)
	return k


## TownMapV2 bounds {x0, x1, z0, z1} as a Rect2 in the ground plane.
static func _bounds(d: Dictionary, ctx: String, r: DataReader) -> Rect2:
	var x0 := r.num(d, "x0", ctx)
	var z0 := r.num(d, "z0", ctx)
	var rect := Rect2(x0, z0, r.num(d, "x1", ctx) - x0, r.num(d, "z1", ctx) - z0)
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		r.fail(ctx, "must have positive width and depth")
	return rect


static func _overlaps(a: Rect2, b: Rect2) -> bool:
	var i := a.intersection(b)
	return i.size.x > 0.0 and i.size.y > 0.0


static func _gap(a: Rect2, b: Rect2) -> float:
	var gx := maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), 0.0)
	var gz := maxf(maxf(a.position.y - b.end.y, b.position.y - a.end.y), 0.0)
	return Vector2(gx, gz).length()


static func _contains(b: Rect2, p: Vector2) -> bool:
	return p.x >= b.position.x and p.x <= b.end.x and p.y >= b.position.y and p.y <= b.end.y
