class_name Houses
extends RefCounted
## How a barri builds (docs/specs/barri-style.md, Houses): a building of the
## layout is one long box, and is drawn as the row of houses that would stand
## there, each with its own width, height, colours and roof. Read from a
## style's `houses`; a style without one draws its boxes whole.

const PATTERNS := [
	"balconies", "flats", "quarts", "stone", "eixample", "palace", "church", "fort", "works"
]
## The roof of a building that is one thing.
const LANDMARK_ROOFS: Dictionary[String, String] = {
	"church": "tiled", "works": "tiled", "fort": "battlements"
}
const BALCONIES := ["iron", "solid"]
const ROOFS := ["terrace", "tiled", "attic"]
## m, how far back from its parcel's edge a house in a row may stand.
const BACKS: Array[float] = [0.0, 0.12, 0.22, 0.3]
## m, how deep a house of a ring is, and the least a block is across to be one.
const DEEP := 10.0
const RING := 26.0
## The ground outside, over the foot of a building that starts at 0.
const GROUND := 0.15

## m, the narrowest and widest a house is.
var plot := Vector2(6.0, 12.0)
## Storeys a house may stand under and over its box.
var under := 1
var over := 1
var storey := 3.2  # m
var rhythm := 3.2  # m, the style's bay_width
var pattern := "balconies"
var balcony := "iron"
## Buildings that are one thing, a church or a fort, and never a row: by id,
## the pattern each is drawn with. Nobody lives there, so nothing hangs out.
var landmarks: Dictionary[String, String] = {}
## Chances, 0..1, that a house has each roof; what is left over is a terrace.
var tiled := 0.0
var attic := 0.0
## Fraction of balconies with an awning pulled out, and its colours.
var awnings := 0.0
var awning_colors: Array[Color] = [Color("#3f7a55")]
## How much stands on the roofs: aerials, tanks, stairheads.
var clutter := 0.5
## A stone cornice along the top, and a string course over the shops.
var cornice := true
## Chance that a street corner carries a round tower under a dome.
var towers := 0.0


## Houses side by side. A slim building is one row; a wide block is a ring of
## four round a courtyard, as the city's blocks are.
class Row:
	var along_x := true
	var lo := 0.0  # world m along it
	var hi := 0.0
	var near := 0.0  # and across it
	var far := 0.0
	var inside := false  # between two others, its ends against them
	var bend: Bend = null
	var houses: Array[House] = []

	## The end of the straight piece of it that starts at `from`, or `to`.
	func stop(from: float, to: float) -> float:
		return to if bend == null else bend.breaks(from, to)[1]


## One house of a row.
class House:
	var lo := 0.0  # world m along the row
	var hi := 0.0
	var storeys := 3
	var wall := 0  # index into the style's walls
	var shutter := 0
	var roof := "terrace"
	var number := 0
	var pattern := 0  # index into PATTERNS
	var landmark := false
	var back := 0.0  # m its fronts stand back from the row's


static func from_dict(d: Dictionary, ctx: String, r: DataReader) -> Houses:
	var h := Houses.new()
	h.plot = Vector2(r.num(d, "narrowest", ctx, h.plot.x), r.num(d, "widest", ctx, h.plot.y))
	if h.plot.x < 3.0 or h.plot.y < h.plot.x:
		r.fail(ctx, "a house is at least 3 m wide, and the widest no less than the narrowest")
	h.under = int(r.num(d, "under", ctx, h.under))
	h.over = int(r.num(d, "over", ctx, h.over))
	h.storey = r.num(d, "storey", ctx, h.storey)
	h.pattern = BarriStyle._one_of(d, "pattern", ctx, h.pattern, PATTERNS, r)
	h.balcony = BarriStyle._one_of(d, "balcony", ctx, h.balcony, BALCONIES, r)
	h.tiled = r.num(d, "tiled", ctx, h.tiled)
	h.attic = r.num(d, "attic", ctx, h.attic)
	h.awnings = r.num(d, "awnings", ctx, h.awnings)
	h.clutter = r.num(d, "clutter", ctx, h.clutter)
	if d.has("landmarks"):
		var named := r.obj(d, "landmarks", ctx)
		for id: String in named:
			h.landmarks[id] = BarriStyle._one_of(named, id, ctx, "church", PATTERNS, r)
	h.cornice = r.flag(d, "cornice", ctx, h.cornice)
	h.towers = r.num(d, "towers", ctx, h.towers, false)
	if d.has("awning_colors"):
		h.awning_colors = BarriStyle._colors(d, "awning_colors", ctx, h.awning_colors, r)
	return h


static func along_x(b: Solid) -> bool:
	return b.half.x >= b.half.z


static func foot(b: Solid) -> float:
	return maxf(b.bottom(), GROUND)


static func ring(b: Solid) -> bool:
	return minf(b.half.x, b.half.z) * 2.0 >= RING


## The rows of a building: one, or a block's four, north and south first.
func rows(b: Solid, style: BarriStyle) -> Array[Row]:
	var bay := style.bay_width
	var lo := b.center - b.half
	var hi := b.center + b.half
	var out: Array[Row] = []
	if landmarks.has(b.id) or not ring(b):
		if along_x(b):
			out.append(_strip(true, lo.x, hi.x, lo.z, hi.z))
		else:
			out.append(_strip(false, lo.z, hi.z, lo.x, hi.x))
	else:
		# the corners fall on bays too
		var z0 := roundf((lo.z + DEEP) / bay) * bay
		var z1 := roundf((hi.z - DEEP) / bay) * bay
		out.append(_strip(true, lo.x, hi.x, lo.z, z0))
		out.append(_strip(true, lo.x, hi.x, z1, hi.z))
		out.append(_strip(false, z0, z1, lo.x, lo.x + DEEP, true))
		out.append(_strip(false, z0, z1, hi.x - DEEP, hi.x, true))
	var first := 0
	for one in out:
		one.bend = null if one.along_x else b.bend
		if landmarks.has(b.id):
			one.houses = [_landmark(b, one.lo, one.hi, style.walls.size())]
		else:
			one.houses = _fill(b, one, first, style)
		first += one.houses.size()
	return out


static func _strip(x: bool, lo: float, hi: float, near: float, far: float, inside := false) -> Row:
	var out := Row.new()
	out.along_x = x
	out.lo = lo
	out.hi = hi
	out.near = near
	out.far = far
	out.inside = inside
	return out


## The houses of a row, in order, numbered from `first`. Their party walls fall
## on the facade's bays, so no window is cut in half.
func _fill(b: Solid, of: Row, first: int, style: BarriStyle) -> Array[House]:
	var bay := style.bay_width
	var walls := style.walls.size()
	var shutters := style.shutters.size()
	var lo := of.lo
	var hi := of.hi
	var tall := maxi(1, roundi((b.top() - foot(b)) / Layout.FLOOR_HEIGHT))
	var out: Array[House] = []
	var at := lo
	var last := -1
	var before := -99
	while at < hi - 0.01:
		var n := first + out.size()
		var h := House.new()
		h.number = n
		h.pattern = PATTERNS.find(pattern)
		h.lo = at
		var wide := lerpf(plot.x, plot.y, roll([b.id, n], 1))
		h.hi = roundf((at + wide) / bay) * bay
		var end := of.stop(at, hi)  # where the street turns, so does a new house
		if h.hi < at + bay or end - h.hi < plot.x:
			h.hi = end
		h.wall = int(roll([b.id, n], 2) * walls) % walls
		if h.wall == last:  # never the same colour twice running
			h.wall = (h.wall + 1) % walls
		h.shutter = int(roll([b.id, n], 3) * shutters) % shutters
		h.storeys = maxi(2, tall - under + int(roll([b.id, n], 4) * float(under + over + 1)))
		if h.storeys == before and under + over > 0:  # nor the same height
			h.storeys += 1 if h.storeys < tall + over else -1
		var top := roll([b.id, n], 5)
		h.roof = "tiled" if top < tiled else ("attic" if top < tiled + attic else "terrace")
		h.back = BACKS[int(roll([b.id, n], 6) * BACKS.size()) % BACKS.size()]
		if at <= lo + 0.01 or h.hi >= hi - 0.01:
			h.back = 0.0  # a corner stands on the corner
		last = h.wall
		before = h.storeys
		at = h.hi
		out.append(h)
	return out


func _landmark(b: Solid, lo: float, hi: float, walls: int) -> House:
	var h := House.new()
	h.lo = lo
	h.hi = hi
	h.landmark = true
	h.pattern = PATTERNS.find(landmarks[b.id])
	h.wall = int(roll([b.id], 2) * walls) % walls
	h.storeys = maxi(1, roundi((b.top() - foot(b)) / storey))
	h.roof = LANDMARK_ROOFS.get(landmarks[b.id], "terrace")
	return h


func top_of(b: Solid, h: House) -> float:
	if h.landmark:
		return b.top()
	return foot(b) + float(h.storeys) * storey


## The lowest roof of a building: all that is sure to hide what is behind it.
func lowest(b: Solid, style: BarriStyle) -> float:
	var low := INF
	for one in rows(b, style):
		for h in one.houses:
			low = minf(low, top_of(b, h))
	return low


## A repeatable 0..1 roll for one house and question.
static func roll(key: Array, question: int) -> float:
	return float(absi(hash(key + [question])) % 10007) / 10007.0
