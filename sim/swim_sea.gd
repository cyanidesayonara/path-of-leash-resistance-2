class_name SwimSea
extends RefCounted
## A sea one can go into (docs/specs/swimming.md): the sand goes on down under it
## from the end of the beach, and where it lies too deep to stand on a body floats.
## The swim line's floats keep everybody near, and off what stands in the water.
## Only a layout that says "swim" has one; the rest of the sim never asks.

const SHELF := 9.0  # m, from the last flat sand to the waterline
const DOG_DRAUGHT := 0.36  # m of a dog under the surface
const HUMAN_DRAUGHT := 1.2
## Share of their pace that is left to a body afloat; a wading one is between.
const DOG_PACE := 0.55
const HUMAN_PACE := 0.6
## This far afloat there is nothing to stand on: no digging, no phone calls.
const DEEP := 0.95
const OVER := 0.6  # m over the sand; whoever is higher is on a pier

## Where along the shore (x) it is, and the parts of it that are open to swim.
var span := Vector2.ZERO
var zones: Array[Vector2] = []
var shore := 0.0  # z where the flat sand ends
var far := 0.0  # z of the swim line
var sand := 0.0  # m, the beach
var level := 0.0  # m, the water
## A river's bank is steeper than a beach, bends less and is soon at the bottom.
var shelf := SHELF
var bend := 1.0  # of `bay`
var deepest := INF  # m of water


## From a layout's "swim" (docs/specs/layout.md); null with the reason in `r`.
static func from_dict(d: Dictionary, r: DataReader) -> SwimSea:
	if d.has("waters"):
		return SwimPond.of(d, r)
	var out := SwimSea.new()
	out.shelf = maxf(1.0, r.num(d, "shelf", "swim", SHELF, false))
	out.bend = r.num(d, "bend", "swim", 1.0, false)
	out.deepest = r.num(d, "deepest", "swim", INF, false)
	out.shore = r.num(d, "shore", "swim")
	out.far = r.num(d, "far", "swim")
	out.sand = r.num(d, "sand", "swim")
	out.level = r.num(d, "level", "swim")
	out.span = DataReader.pair(d.get("span"))
	for z in r.points(d, "zones", "swim"):
		out.zones.append(z)
	if not out.span.is_finite() or out.zones.is_empty() or out.level >= out.sand:
		r.fail("swim", "needs a span [x0, x1], zones [[x0, x1], ...] and water under the sand")
		return null
	return out


## How far the waterline bends out to sea at `x` (m): no beach ends in a ruled
## line. The shaders bend it alike (world/shaders/shoreline.gdshaderinc).
static func bay(x: float) -> float:
	return (
		2.3 * SimMath.sin(x * 0.041 + 0.9)
		+ 1.3 * SimMath.sin(x * 0.097 + 4.1)
		+ 0.5 * SimMath.sin(x * 0.23 + 2.0)
	)


## How far down the sand is `f` of the way out to the waterline, as a share of
## the drop to the water: slowly at first.
static func sunk(f: float) -> float:
	return f * f * (1.6 - 0.6 * f) if f < 1.0 else f


## Whether `p` is over it, and not up on a pier.
func covers(p: Vector3) -> bool:
	return p.z > shore and p.x > span.x and p.x < span.y and p.y < sand + OVER


## The sand under the water at (x, z), out from the shore.
func bed(x: float, z: float) -> float:
	var down := sand - (sand - level) * sunk((z - shore) / (shelf + bend * bay(x)))
	return maxf(down, level - deepest)


## `p` kept inside the swim line, and off the sea where it is not open.
func hold(p: Vector3, radius: float) -> Vector3:
	var back := p.z - (shore - radius)
	if back <= 0.0 or p.x <= span.x or p.x >= span.y or p.y >= sand + OVER:
		return p
	var aside := INF
	for z in zones:
		var to := clampf(p.x, z.x + radius, z.y - radius) - p.x
		if absf(to) < absf(aside):
			aside = to
	if absf(aside) > back:
		return Vector3(p.x, p.y, shore - radius)
	return Vector3(p.x + aside, p.y, minf(p.z, far - radius))


## How high a body stands, or floats, at `p`.
func stand(p: Vector3, draught: float) -> float:
	return maxf(bed(p.x, p.z), level - draught) if covers(p) else p.y


## How deep in it a body at `p` is: 0 dry, 1 afloat.
func depth(p: Vector3, draught: float) -> float:
	return clampf((level - p.y) / draught, 0.0, 1.0) if covers(p) else 0.0


## A leash lies on the sand going down, and floats on the water.
func lift_floors(points: PackedVector3Array, clear: float, out: PackedFloat64Array) -> void:
	for i in range(1, points.size() - 1):
		var p := points[i]
		if p.z > shore and p.x > span.x and p.x < span.y and p.y < sand + OVER:
			out[i] = maxf(out[i], maxf(bed(p.x, p.z), level) + clear)
