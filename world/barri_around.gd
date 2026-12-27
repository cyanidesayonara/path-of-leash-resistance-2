class_name BarriAround
extends RefCounted
## What lies round a barri and how its name stands in front of it
## (data/around.json, docs/specs/skyline.md): how big its blocks are, how wide
## its streets, how high it is built, how green and how steep, and the
## letters' pattern and colors.

const PATH := "res://data/around.json"
const PATTERNS: Array[String] = [
	"stripes",
	"trencadis",
	"bulbs",
	"planks",
	"glass",
	"tiles",
	"blocks",
	"mural",
	"hedge",
	"awning",
	"diamonds",
	"dominoes",
	"concrete",
	"brick",
	"limewash",
	"tesserae",
]
const COLORS := 3
const MOST_RELIEF := 12
const SWELLS_BY := 25.0  # m to the side

var block := Vector2(30.0, 30.0)
var street := 8.0
var low := 9.0
var more := 10.0
var roofs := 0.3
var green := 0.0
var trees := false
var chamfer := false
var hill := 0.0
var cars := 30
## The lie of the land beside the barri: z in the layout and m over its ground,
## north to south, straight between and level past the ends. Empty: flat.
var relief := PackedVector2Array()
## How much higher it all stands well to the sides: the barri's own terraces are
## as high as its stairs are long, the town beside it need not be.
var swell := 0.0
## Whether the last point of `relief` is the water's edge, for a barri that has
## no shore of its own; and whether a cemetery climbs the cliff over it.
var harbor := false
## m of its own sea a barri keeps before its name; 0 keeps it all.
var sea := 0.0
var graves := false
## m of harbor beside the barri, on its west: the city goes on across it.
var basin := 0.0
## The side the zoomed-out view looks from (rad, as CameraRig.yaw): the side
## toward the sea, so the map lies as Barcelona draws it.
var from_yaw := 0.0
## The name's letters; "" where a layout has no sign.
var text := ""
var pattern := 0
var colors := PackedColorArray([Color.WHITE, Color.GRAY, Color.DIM_GRAY])


## What is round the barri of `style_id`, or plain blocks and no name.
static func of(style_id: String, r: DataReader) -> BarriAround:
	var out := BarriAround.new()
	var all := r.obj(LayoutFiles.read_json(PATH, r), "barris", "around")
	if not all.has(style_id):
		return out
	var ctx := "around %s" % style_id
	var one := r.obj(all, style_id, ctx)
	out._read_around(r.obj(one, "around", ctx), ctx, r)
	out._read_sign(r.obj(one, "sign", ctx), ctx + " sign", r)
	return out


func _read_around(d: Dictionary, ctx: String, r: DataReader) -> void:
	var size: Variant = d.get("block")
	if typeof(size) == TYPE_ARRAY:
		var pair: Array = size
		if pair.size() == 2:
			block = Vector2(str(pair[0]).to_float(), str(pair[1]).to_float())
	if minf(block.x, block.y) < 10.0:
		r.fail(ctx, "block must be two sides of 10 m or more")
	street = r.num(d, "street", ctx)
	low = r.num(d, "low", ctx)
	more = r.num(d, "more", ctx)
	roofs = r.num(d, "roofs", ctx)
	green = r.num(d, "green", ctx)
	hill = r.num(d, "hill", ctx)
	cars = int(r.num(d, "cars", ctx))
	from_yaw = deg_to_rad(r.num(d, "from", ctx, 0.0, false))
	swell = r.num(d, "swell", ctx, 0.0, false)
	harbor = d.get("harbor") == true
	sea = r.num(d, "sea", ctx, 0.0, false)
	graves = d.get("graves") == true
	basin = r.num(d, "basin", ctx, 0.0, false)
	_read_relief(d.get("relief", []), ctx, r)
	trees = r.flag(d, "trees", ctx)
	chamfer = r.flag(d, "chamfer", ctx)
	if street < 3.0 or low < 3.0:
		r.fail(ctx, "a street and a house need 3 m")


func _read_relief(list: Variant, ctx: String, r: DataReader) -> void:
	var given: Array = list if typeof(list) == TYPE_ARRAY else []
	for one: Variant in given:
		var pair: Array = one if typeof(one) == TYPE_ARRAY else []
		if pair.size() == 2:
			relief.append(Vector2(str(pair[0]).to_float(), str(pair[1]).to_float()))
	for i in range(1, relief.size()):
		if relief[i].x <= relief[i - 1].x:
			r.fail(ctx, "relief must run north to south")
	if relief.size() != given.size() or relief.size() > MOST_RELIEF:
		r.fail(ctx, "relief must be up to %d pairs" % MOST_RELIEF)
	if harbor and relief.is_empty():
		r.fail(ctx, "a harbor needs a relief to end it")


## How high the land beside `barri` is at `at` (m over the barri's ground), its
## hill inland included. pale_city.gdshader does the same.
func height(at: Vector2, barri: Rect2, reach: float) -> float:
	var t := clampf((barri.position.y - at.y) / reach, 0.0, 1.0)
	var out := hill * t * t * (3.0 - 2.0 * t)
	if relief.is_empty():
		return out
	var h := relief[0].y
	for i in range(1, relief.size()):
		var a := relief[i - 1]
		var b := relief[i]
		h = lerpf(h, b.y, clampf((at.y - a.x) / (b.x - a.x), 0.0, 1.0))
	var aside := maxf(barri.position.x - at.x, at.x - barri.end.x)
	return out + h * (1.0 + swell * smoothstep(0.0, SWELLS_BY, aside))


func _read_sign(d: Dictionary, ctx: String, r: DataReader) -> void:
	text = r.text(d, "text", ctx)
	pattern = PATTERNS.find(r.text(d, "pattern", ctx))
	if pattern < 0:
		r.fail(ctx, "pattern must be one of %s" % [PATTERNS])
	var list: Variant = d.get("colors")
	var given: Array = list if typeof(list) == TYPE_ARRAY else []
	if given.size() != COLORS:
		r.fail(ctx, "colors must be three")
		return
	for i in COLORS:
		colors[i] = Color.html(str(given[i]))
