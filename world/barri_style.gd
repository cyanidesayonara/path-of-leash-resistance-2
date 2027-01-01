class_name BarriStyle
extends RefCounted
## How one barri looks, read from data/styles/<id>.json (docs/specs/barri-style.md):
## its wall and shutter colours, the rhythm of its facades, what stands at
## street level, how worn it is, what lies underfoot, and how crowded its
## balconies are, and what stands in its streets. A layout names its style
## in the manifest; one without a style is Gràcia.

const PLAQUES: Array[String] = ["marble", "carved", "tile", "enamel"]
const DIR := "res://data/styles/"
const DEFAULT_ID := "gracia"
const GROUND_FLOORS := ["shopfront", "arcade", "farm"]
const TREES := ["plane", "palm", "pine", "cypress", "oak", "cherry"]
const TREE_PITS := ["grate", "curb", "none"]
const LAMPS := ["column", "lantern", "mast"]
const BENCHES := ["romantic", "stone", "block"]
## Bounds on the light fields: a style bends the preset, never replaces it.
const LIGHT_SCALE := Vector2(0.5, 1.5)
const GRADE_SCALE := Vector2(0.7, 1.3)
const HAZE_DENSITY := Vector2(0.0, 0.02)
const SUN_YAW := Vector2(-180.0, 180.0)
## Low enough to stay golden, high enough to reach a street floor.
const SUN_PITCH := Vector2(-35.0, -6.0)
const FACADE_SHADER := preload("res://world/shaders/catalan_facade.gdshader")
const SHOP_SIGNS := preload("res://world/textures/shop_signs.webp")

var id := DEFAULT_ID
var walls: Array[Color] = [Color("#e2c59f")]
var shutters: Array[Color] = [Color("#355c42")]
var plinth := Color("#a89a86")
var bay_width := 3.2
var ground_floor := "shopfront"
## Fractions of bays, 0..1.
var roll_shutters := 0.4
var balconies := 0.8
var plants := 0.5
var laundry := 0.1
var ac_units := 0.1
## Wear, 0 (fresh paint) to 1 (soot, streaks, splash dirt, gum).
var grime := 0.4
## How much of its shutters and end walls somebody has painted (WallArt).
var street_art := 0.0
## Render flaked off to the brick, 0..1.
var flaking := 0.1
## How this barri builds (docs/specs/barri-style.md, Houses); null draws each
## building as its one box.
var houses: Houses = null
var ground := "panot"
var ground_color := Color("#c9bfae")
var sidewalk_color := Color("#c4b8a3")
## Streets and squares paved otherwise, by their id in the layout.
var places: Dictionary[String, Paving] = {}
var balcony_depth := 0.5
## Street furniture (docs/specs/barri-style.md, Street furniture).
var leaf_color := Color("#7a9a48")
var season := ""  # the layout's (Seasons), not the file's
## The street tree: a plane, a palm or an umbrella pine (a solid can still
## name its own with a variant).
var tree := "plane"
var tree_pit := "grate"
var lamp := "column"
var bench := "romantic"
## Whose bikes stand in the docks: the city's, the metropolitan ones or the
## neighbors' own on a rack.
var bikes := "city"
## What its streets' names are made of, on the corners (StreetPlaques.MADE).
var plaque := "marble"
## Fraction of street-level bays with an iron lantern on a bracket.
var wall_lanterns := 0.0
## On a mountaintop: no tabletop under it, slopes and the city below
## (docs/specs/tibidabo.md).
var hilltop := false
## In the forest: no tabletop under it, wooded slopes behind
## (docs/specs/collserola.md).
var woods := false
## On the open coast: the land ends at a sea lower than its streets
## (docs/specs/badalona.md).
var coast := false
## A train ride out of town: hills behind it and no city on its horizon
## (docs/specs/sitges.md).
var excursion := false
## Light and haze (docs/specs/barri-style.md, Light): how this barri bends
## the light preset. Neutral values leave the preset as it is.
var sun_energy := 1.0
var sun_tint := Color.WHITE
## The shadow fill: `ambient_share` of it is `ambient`, the rest the sky.
var ambient := Color.WHITE
var ambient_share := 0.0
var ambient_energy := 1.0
## Haze that hangs in the streets in any light, on top of the preset's own.
var haze := Color("#d8cfbf")
var haze_density := 0.0
## Where the golden-hour sun stands (degrees, as LightPreset's GOLDEN_SUN):
## turned so its low light runs down a street's axis instead of hitting
## only the tops of the walls. NAN keeps the preset's.
var golden_sun_yaw := NAN
var golden_sun_pitch := NAN
## Grade multipliers on the preset's exposure, saturation and contrast.
var exposure := 1.0
## The same at golden hour; `exposure` unless the style says otherwise.
var golden_exposure := 1.0
var saturation := 1.0
var contrast := 1.0


## One facade material per wall colour; `h` (a solid id's hash) picks the
## colour and the shutters.
func facade_material(cache: Dictionary[String, Material], h: int) -> Material:
	var wi := 0 if houses != null else h % walls.size()
	var si := 0 if houses != null else (h >> 4) % shutters.size()
	var key := "facade_%s_%d_%d" % [id, wi, si]
	if not cache.has(key):
		var sm := ShaderMaterial.new()
		sm.shader = FACADE_SHADER
		sm.set_shader_parameter("wall_color", walls[wi])
		sm.set_shader_parameter("shutter_color", shutters[si])
		sm.set_shader_parameter("plinth_color", plinth)
		sm.set_shader_parameter("bay_width", bay_width)
		sm.set_shader_parameter("ground_floor", GROUND_FLOORS.find(ground_floor))
		sm.set_shader_parameter("roll_shutters", roll_shutters)
		if ground_floor == "shopfront":
			sm.set_shader_parameter("shop_signs", SHOP_SIGNS)
		sm.set_shader_parameter("grime", grime)
		if street_art > 0.0:
			sm.set_shader_parameter("street_art", street_art)
			sm.set_shader_parameter("street_art_sheet", WallArt.PIECES)
		sm.set_shader_parameter("flaking", flaking)
		sm.set_shader_parameter("painted_rails", balconies <= 0.0)
		if houses != null:
			sm.set_shader_parameter("row", true)
			sm.set_shader_parameter("walls", PackedColorArray(walls))
			sm.set_shader_parameter("shutters", PackedColorArray(shutters))
			sm.set_shader_parameter("floor_height", houses.storey)
		cache[key] = sm
	return cache[key]


## What a piece of ground is paved with: its own entry in `places`, or the
## barri's ground.
func paving_of(place: String) -> Paving:
	if places.has(place):
		return places[place]
	# a step is paved as its flight is
	var flight := place.rstrip("0123456789").trim_suffix("_")
	if places.has(flight):
		return places[flight]
	return Paving.make(ground, ground_color, grime)


func ground_material(sidewalk: bool) -> Material:
	var paving := Paving.make(ground, sidewalk_color if sidewalk else ground_color, grime)
	var sm := paving.material(false)
	if ground == "slabs" and sidewalk:
		sm.set_shader_parameter("course", 0.45)
	return sm


static func load_id(style_id: String, r: DataReader) -> BarriStyle:
	var path := DIR + style_id + ".json"
	if not FileAccess.file_exists(path):
		r.fail("style", "no style file %s" % path)
		return BarriStyle.new()
	var doc := LayoutFiles.read_json(path, r)
	return from_dict(doc, r)


static func from_dict(d: Dictionary, r: DataReader) -> BarriStyle:
	var st := BarriStyle.new()
	var ctx := "style"
	if int(r.num(d, "version", ctx)) != 1:
		r.fail(ctx, "version must be 1")
	st.id = r.text(d, "id", ctx)
	ctx = "style %s" % st.id
	st.walls = _colors(d, "walls", ctx, st.walls, r)
	st.shutters = _colors(d, "shutters", ctx, st.shutters, r)
	st.plinth = _color(d, "plinth", ctx, st.plinth, r)
	st.bay_width = r.num(d, "bay_width", ctx, st.bay_width)
	if st.bay_width < 1.6:
		r.fail(ctx, "bay_width must be at least 1.6 m")
	st.ground_floor = _one_of(d, "ground_floor", ctx, st.ground_floor, GROUND_FLOORS, r)
	st.ground = _one_of(d, "ground", ctx, st.ground, Paving.KINDS, r)
	st.ground_color = _color(d, "ground_color", ctx, st.ground_color, r)
	st.sidewalk_color = _color(d, "sidewalk_color", ctx, st.sidewalk_color, r)
	st.balcony_depth = r.num(d, "balcony_depth", ctx, st.balcony_depth)
	st.roll_shutters = _unit(d, "roll_shutters", ctx, st.roll_shutters, r)
	st.balconies = _unit(d, "balconies", ctx, st.balconies, r)
	st.plants = _unit(d, "plants", ctx, st.plants, r)
	st.laundry = _unit(d, "laundry", ctx, st.laundry, r)
	st.ac_units = _unit(d, "ac_units", ctx, st.ac_units, r)
	st.grime = _unit(d, "grime", ctx, st.grime, r)
	st.street_art = _unit(d, "street_art", ctx, st.street_art, r)
	st.leaf_color = _color(d, "leaf_color", ctx, st.leaf_color, r)
	st.tree_pit = _one_of(d, "tree_pit", ctx, st.tree_pit, TREE_PITS, r)
	st.tree = _one_of(d, "tree", ctx, st.tree, TREES, r)
	st.lamp = _one_of(d, "lamp", ctx, st.lamp, LAMPS, r)
	st.bench = _one_of(d, "bench", ctx, st.bench, BENCHES, r)
	st.bikes = _one_of(d, "bikes", ctx, st.bikes, BikeDocks.SHARES, r)
	st.plaque = _one_of(d, "plaque", ctx, st.plaque, PLAQUES, r)
	st.wall_lanterns = _unit(d, "wall_lanterns", ctx, st.wall_lanterns, r)
	st.flaking = _unit(d, "flaking", ctx, st.flaking, r)
	if d.has("houses"):
		st.houses = Houses.from_dict(r.obj(d, "houses", ctx), ctx + " houses", r)
	if d.has("places"):
		var barri := Paving.make(st.ground, st.ground_color, st.grime)
		var pd := r.obj(d, "places", ctx)
		for place: String in pd:
			var one := r.obj(pd, place, ctx + " places")
			st.places[place] = Paving.from_dict(one, "%s place %s" % [ctx, place], barri, r)
	st.hilltop = r.flag(d, "hilltop", ctx)
	st.woods = r.flag(d, "woods", ctx)
	st.coast = r.flag(d, "coast", ctx)
	st.excursion = r.flag(d, "excursion", ctx)
	var lv: Variant = d.get("light", {})
	if typeof(lv) != TYPE_DICTIONARY:
		r.fail(ctx, "light must be an object")
	else:
		var ld: Dictionary = lv
		_read_light(st, ld, ctx + " light", r)
	return st


static func _read_light(st: BarriStyle, d: Dictionary, ctx: String, r: DataReader) -> void:
	st.sun_energy = _within(d, "sun_energy", ctx, st.sun_energy, LIGHT_SCALE, r)
	st.ambient_energy = _within(d, "ambient_energy", ctx, st.ambient_energy, LIGHT_SCALE, r)
	st.exposure = _within(d, "exposure", ctx, st.exposure, GRADE_SCALE, r)
	st.golden_exposure = _within(d, "golden_exposure", ctx, st.exposure, GRADE_SCALE, r)
	st.saturation = _within(d, "saturation", ctx, st.saturation, GRADE_SCALE, r)
	st.contrast = _within(d, "contrast", ctx, st.contrast, GRADE_SCALE, r)
	st.ambient_share = _within(d, "ambient_share", ctx, st.ambient_share, Vector2(0.0, 1.0), r)
	st.haze_density = _within(d, "haze_density", ctx, st.haze_density, HAZE_DENSITY, r)
	if d.has("golden_sun_yaw"):
		st.golden_sun_yaw = _within(d, "golden_sun_yaw", ctx, 0.0, SUN_YAW, r)
	if d.has("golden_sun_pitch"):
		st.golden_sun_pitch = _within(d, "golden_sun_pitch", ctx, -16.0, SUN_PITCH, r)
	if d.has("sun_tint"):
		st.sun_tint = _color(d, "sun_tint", ctx, st.sun_tint, r)
	if d.has("ambient"):
		st.ambient = _color(d, "ambient", ctx, st.ambient, r)
	if d.has("haze"):
		st.haze = _color(d, "haze", ctx, st.haze, r)


## An optional number in [span.x, span.y], or a failure naming the span.
static func _within(
	d: Dictionary, key: String, ctx: String, fallback: float, span: Vector2, r: DataReader
) -> float:
	var v := r.num(d, key, ctx, fallback, false)
	if v < span.x or v > span.y:
		r.fail(ctx, "%s must be between %s and %s" % [key, span.x, span.y])
	return clampf(v, span.x, span.y)


static func _one_of(
	d: Dictionary, key: String, ctx: String, fallback: String, choices: Array, r: DataReader
) -> String:
	var v := r.text(d, key, ctx, fallback, false)
	if not v in choices:
		r.fail(ctx, "%s must be one of %s" % [key, choices])
	return v


static func _unit(d: Dictionary, key: String, ctx: String, fallback: float, r: DataReader) -> float:
	var v := r.num(d, key, ctx, fallback)
	if v < 0.0 or v > 1.0:
		r.fail(ctx, "%s must be between 0 and 1" % key)
	return clampf(v, 0.0, 1.0)


static func _color(
	d: Dictionary, key: String, ctx: String, fallback: Color, r: DataReader
) -> Color:
	var t := r.text(d, key, ctx)
	if not Color.html_is_valid(t):
		r.fail(ctx, "%s must be a #rrggbb colour" % key)
		return fallback
	return Color.html(t)


static func _colors(
	d: Dictionary, key: String, ctx: String, fallback: Array[Color], r: DataReader
) -> Array[Color]:
	var v: Variant = d.get(key)
	if typeof(v) != TYPE_ARRAY:
		r.fail(ctx, "%s must be a list of colours" % key)
		return fallback
	var items: Array = v
	var out: Array[Color] = []
	for item: Variant in items:
		var t := str(item)
		if typeof(item) != TYPE_STRING or not Color.html_is_valid(t):
			r.fail(ctx, "%s: %s is not a #rrggbb colour" % [key, t])
			continue
		out.append(Color.html(t))
	if out.is_empty():
		r.fail(ctx, "%s needs at least one colour" % key)
		return fallback
	return out
