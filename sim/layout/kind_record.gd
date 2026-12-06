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
	if d.has("size"):
		k.size = r.vec3(d, "size", ctx)
	if k.shape == Shape.BOX and d.has("size") and k.size.x * k.size.y * k.size.z <= 0.0:
		r.fail(ctx, "size must be [width, height, depth], all positive")
	if k.shape == Shape.POLE and (k.radius <= 0.0 or k.height <= 0.0):
		r.fail(ctx, "a pole needs radius and height")
	if k.shape == Shape.BAR and k.radius <= 0.0:
		r.fail(ctx, "a bar needs radius")
	return k


static func _pick(
	table: Dictionary, word: String, field: String, ctx: String, r: DataReader
) -> int:
	if table.has(word):
		var n: int = table[word]
		return n
	r.fail(ctx, "%s %s is not one of %s" % [field, word, ", ".join(table.keys())])
	return 0
