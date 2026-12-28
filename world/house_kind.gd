class_name HouseKind
extends RefCounted
## One kind of house of a barri (docs/specs/barri-style.md, Houses): a street is
## a mix of them, a low town house beside a modernista front beside a block of
## flats, each with its own width, height, windows, balconies and crown. A barri
## that names none builds all its houses one way.

const CROWNS := ["plain", "eave", "gable", "posts", "arch", "bell", "wave", "steps", "ship"]
const BAY_WINDOWS := 91  # the roll that says which bay has one

var id := ""
var pattern := "balconies"
var plot := Vector2(6.0, 12.0)  # m, the narrowest and widest
## Storeys, the least and the most; (0, 0) is what the building's box says.
var floors := Vector2i.ZERO
var tiled := 0.0
var attic := 0.0
var towers := 0.0
var cornice := true
## Fraction of bays with a balcony, or below 0 what the barri has.
var balconies := -1.0
var balcony := "iron"
## How much longer and deeper its balconies are than the barri's.
var reach := Vector2.ONE
var awnings := 0.0
var ac_units := -1.0
## What may crown it; none named is whatever the roll says.
var crowns: Array[String] = []
## Which of the barri's walls it may have; none named is any.
var walls: Array[int] = []
## Chances of a glazed bay over the door, and of a tiled frieze under its roof.
var bay_window := 0.0
var frieze := 0.0


static func from_dict(d: Dictionary, base: HouseKind, ctx: String, r: DataReader) -> HouseKind:
	var k := HouseKind.new()
	k.id = ctx
	k.pattern = _word(d, "pattern", base.pattern, Houses.PATTERNS, ctx, r)
	k.plot = Vector2(
		_num(d, "narrowest", base.plot.x, ctx, r), _num(d, "widest", base.plot.y, ctx, r)
	)
	k.floors = Vector2i(int(_num(d, "least", 0.0, ctx, r)), int(_num(d, "most", 0.0, ctx, r)))
	if k.plot.x < 3.0 or k.plot.y < k.plot.x or k.floors.y < k.floors.x:
		r.fail(ctx, "a house is at least 3 m wide, and its most no less than its least")
	k.tiled = _num(d, "tiled", base.tiled, ctx, r)
	k.attic = _num(d, "attic", base.attic, ctx, r)
	k.towers = _num(d, "towers", base.towers, ctx, r)
	k.cornice = r.flag(d, "cornice", ctx, base.cornice)
	k.balconies = _num(d, "balconies", base.balconies, ctx, r)
	k.balcony = _word(d, "balcony", base.balcony, Houses.BALCONIES, ctx, r)
	k.reach = Vector2(_num(d, "longer", 1.0, ctx, r), _num(d, "deeper", 1.0, ctx, r))
	k.awnings = _num(d, "awnings", base.awnings, ctx, r)
	k.ac_units = _num(d, "ac_units", base.ac_units, ctx, r)
	k.bay_window = _num(d, "bay_window", 0.0, ctx, r)
	k.frieze = _num(d, "frieze", 0.0, ctx, r)
	for crown in _list(d, "crowns", ctx, r):
		if not crown in CROWNS:
			r.fail(ctx, "a crown is one of %s, not %s" % [", ".join(CROWNS), crown])
		else:
			k.crowns.append(crown)
	for n in _list(d, "walls", ctx, r):
		k.walls.append(n.to_int())
	return k


static func _num(d: Dictionary, key: String, fallback: float, ctx: String, r: DataReader) -> float:
	return r.num(d, key, ctx, fallback, false)


static func _word(
	d: Dictionary, key: String, fallback: String, choices: Array, ctx: String, r: DataReader
) -> String:
	return BarriStyle._one_of(d, key, ctx, fallback, choices, r) if d.has(key) else fallback


static func _list(d: Dictionary, key: String, ctx: String, r: DataReader) -> PackedStringArray:
	var out := PackedStringArray()
	if not d.has(key):
		return out
	if typeof(d[key]) != TYPE_ARRAY:
		r.fail(ctx, "%s is a list" % key)
		return out
	var list: Array = d[key]
	for one: Variant in list:
		out.append("%d" % one if typeof(one) == TYPE_FLOAT else str(one))
	return out


## The bay of the house from `lo` to `hi` that has a glazed bay window, or -1:
## the one nearest its middle, where it has one at all.
func bay_of(lo: float, hi: float, bay: float, own: float, far: bool) -> int:
	if Houses.roll([own, far], BAY_WINDOWS) >= bay_window:
		return -1
	return floori((lo + hi) * 0.5 / bay)
