class_name KindRecord
extends RefCounted
## One kind of placed thing, and everything every system needs to know about
## it (ARCHITECTURE.md rule 1). Physics, the rope, routing, threats, audits,
## the camera and drawing all read this record and nothing else.

enum Shape { POLE, BAR, BOX, GROUND }
## What the rope does on contact.
enum Rope { WRAP, SNAG, SLIP, NONE }
## What bodies (dog, human, crowd) do on contact. LOW blocks bodies but a
## dog can be flung over it.
enum Body { SOLID, LOW, WALK_THROUGH }
## What a charging threat does on contact.
enum Threat { STOPS, PLOWABLE, BREAKABLE }

const SHAPES := {"pole": Shape.POLE, "bar": Shape.BAR, "box": Shape.BOX, "ground": Shape.GROUND}
const ROPES := {"wrap": Rope.WRAP, "snag": Rope.SNAG, "slip": Rope.SLIP, "none": Rope.NONE}
const BODIES := {"solid": Body.SOLID, "low": Body.LOW, "walk_through": Body.WALK_THROUGH}
const THREATS := {"stops": Threat.STOPS, "plowable": Threat.PLOWABLE, "breakable": Threat.BREAKABLE}

var id := ""
var shape := Shape.BOX
var rope := Rope.NONE
var body := Body.SOLID
var threat := Threat.STOPS
## The camera dithers this out when it stands between the camera and a
## character, instead of moving the camera.
var camera_fade := false
var color := Color.GRAY
## Default dimensions for props: pole and bar radius, height, box size.
## Parcels, barriers, roads and surfaces take theirs from the layout.
var radius := 0.0
var height := 0.0
var size := Vector3.ZERO
## Wall thickness for kinds drawn along a barrier polyline.
var thickness := 0.0
## Meters of room beneath it, 0 for none: a dog that ducks (DogKind) and her
## leash go under.
var under := 0.0
## A bar drawn thinner than the rope meets it (a festival garland's cord):
## the mesh's radius, 0 for the radius itself. Presentation only.
var draw_radius := 0.0
## A loose thing (a cup, a pot, a box): a presentation rigid body the dog,
## the human and the leash knock about. The sim never sees it, so it must be
## walk-through and leave the rope alone (docs/specs/layout.md, Loose props).
var loose := false
var mass := 0.0  # kg, loose kinds only
## What a dog can do at one: DogBusiness.Act bits (docs/specs/dog-business.md).
var business := 0


## Blocks bodies, and so has a collider.
func is_solid() -> bool:
	return shape == Shape.GROUND or body != Body.WALK_THROUGH


static func from_dict(d: Dictionary, r: DataReader) -> KindRecord:
	var k := KindRecord.new()
	k.id = r.text(d, "id", "kind")
	var ctx := "kind %s" % k.id
	k.shape = _pick(SHAPES, r.text(d, "shape", ctx), "shape", ctx, r) as Shape
	k.rope = _pick(ROPES, r.text(d, "rope", ctx), "rope", ctx, r) as Rope
	k.body = _pick(BODIES, r.text(d, "body", ctx), "body", ctx, r) as Body
	k.threat = _pick(THREATS, r.text(d, "threat", ctx), "threat", ctx, r) as Threat
	k.camera_fade = r.flag(d, "camera_fade", ctx)
	k.color = Color.from_string(r.text(d, "color", ctx), Color.MAGENTA)
	k.radius = r.num(d, "radius", ctx, 0.0, false)
	k.height = r.num(d, "height", ctx, 0.0, false)
	k.thickness = r.num(d, "thickness", ctx, 0.0, false)
	k.under = r.num(d, "under", ctx, 0.0, false)
	k.draw_radius = r.num(d, "draw_radius", ctx, 0.0, false)
	if d.has("size"):
		k.size = r.vec3(d, "size", ctx)
	if k.shape == Shape.BOX and d.has("size") and k.size.x * k.size.y * k.size.z <= 0.0:
		r.fail(ctx, "size must be [width, height, depth], all positive")
	if k.shape == Shape.POLE and (k.radius <= 0.0 or k.height <= 0.0):
		r.fail(ctx, "a pole needs radius and height")
	if k.shape == Shape.BAR and k.radius <= 0.0:
		r.fail(ctx, "a bar needs radius")
	k.business = _business(d, r, ctx)
	k.loose = r.flag(d, "loose", ctx)
	if k.loose:
		_check_loose(k, d, r, ctx)
	return k


static func _business(d: Dictionary, r: DataReader, ctx: String) -> int:
	var v: Variant = d.get("business")
	if v == null:
		return 0
	if typeof(v) != TYPE_ARRAY:
		r.fail(ctx, "business must be a list")
		return 0
	var items: Array = v
	var bits := 0
	for item: Variant in items:
		var act := str(item) if typeof(item) == TYPE_STRING else ""
		if not DogBusiness.ACTS.has(act):
			r.fail(ctx, "business has no act %s" % str(item))
			continue
		bits |= DogBusiness.ACTS[act]
	return bits


static func _check_loose(k: KindRecord, d: Dictionary, r: DataReader, ctx: String) -> void:
	k.mass = r.num(d, "mass", ctx)
	if k.mass <= 0.0:
		r.fail(ctx, "a loose kind needs a positive mass")
	if k.body != Body.WALK_THROUGH or k.rope != Rope.NONE:
		r.fail(ctx, "a loose kind is walk_through and rope none: the sim never sees it")
	if k.shape != Shape.POLE and k.shape != Shape.BOX:
		r.fail(ctx, "a loose kind is a pole or a box")
	if k.shape == Shape.BOX and k.size == Vector3.ZERO:
		r.fail(ctx, "a loose box needs size")


static func _pick(
	table: Dictionary, word: String, field: String, ctx: String, r: DataReader
) -> int:
	if table.has(word):
		var n: int = table[word]
		return n
	r.fail(ctx, "%s %s is not one of %s" % [field, word, ", ".join(table.keys())])
	return 0
