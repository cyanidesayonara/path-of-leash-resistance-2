class_name Paving
extends RefCounted
## What one piece of ground is paved with (docs/specs/barri-style.md, Ground):
## a kind, its colors and, for a street or a square, the strips laid along
## its edges or down its middle. Read from a style's `places`.

const PANOT_SHADER := preload("res://world/shaders/panot_paving.gdshader")
## Kept for the day the Passeig de Gràcia is a street: nowhere else has it.
const HEX_SHADER := preload("res://world/shaders/hex_paving.gdshader")
const SLABS_SHADER := preload("res://world/shaders/stone_slabs.gdshader")
const LITTER_SHADER := preload("res://world/shaders/forest_floor.gdshader")
const SAULO_SHADER := preload("res://world/shaders/saulo_ground.gdshader")
const STONE_SHADER := preload("res://world/shaders/cut_stone.gdshader")
const YARD_SHADER := preload("res://world/shaders/cracked_yard.gdshader")
const GAMES_SHADER := preload("res://world/shaders/painted_games.gdshader")
const LATTICE_SHADER := preload("res://world/shaders/lattice_paving.gdshader")
const WAVE_SHADER := preload("res://world/shaders/wave_paving.gdshader")
## The tiles of panot_paving.gdshader, in its order. One to a pavement.
const PANOTS := ["panot", "panot_rings", "panot_small_rings", "panot_squares"]
## The kinds cut_stone.gdshader draws, by its settings.
const CUT: Dictionary[String, Dictionary] = {
	"stone": {"piece": Vector2(1.2, 0.4), "uneven": 0.1, "other_share": 0.45, "speckle": 0.2},
	"granite": {"piece": Vector2(0.9, 0.45), "uneven": 0.05, "speckle": 0.8, "joint": 0.004},
	"square": {"piece": Vector2(0.6, 0.6), "broken": 0.0, "uneven": 0.06, "speckle": 0.3},
	"setts": {"piece": Vector2(0.24, 0.14), "uneven": 0.16, "speckle": 0.5, "joint": 0.008},
	"concrete":
	{
		"piece": Vector2(3.0, 2.5),
		"broken": 0.0,
		"uneven": 0.075,
		"speckle": 0.3,
		"joint": 0.011,
		"polish": 1.0
	},
	"kerb": {"piece": Vector2(1.1, 1000.0), "uneven": 0.05, "speckle": 0.8, "joint": 0.004},
	"timber": {"piece": Vector2(2.6, 0.14), "uneven": 0.13, "grain": 1.0, "joint": 0.005},
}
const KINDS := [
	"panot",
	"panot_rings",
	"panot_small_rings",
	"panot_squares",
	"slabs",
	"hex",
	"saulo",
	"litter",
	"stone",
	"granite",
	"square",
	"setts",
	"concrete",
	"kerb",
	"timber",
	"waves",
	"yard",
	"games",
	"lattice",
]
## What a square may have laid in it in another stone, as cut_stone.gdshader
## numbers them from 1.
const DESIGNS := ["rays", "rings", "diamonds", "stripes", "checks"]
## Where a strip lies: along both long sides, across both ends, all round, along the
## side with the lower or the higher coordinate, or down the middle.
const AT := ["sides", "ends", "round", "low", "high", "middle"]

var kind := "panot"
var color := Color("#c9bfae")
## The other stone in the mix, or the waves' dark one.
var other := Color("#8f8778")
var grime := 0.4
## A piece's length and depth (m) where the kind's own will not do.
var piece := Vector2.ZERO
## From the outside in; empty on a strip.
var strips: Array[Strip] = []
## Of DESIGNS, "" for none: from where (world x and z), every so many meters (or so
## many rays), and in what color.
var design := ""
var design_at := Vector2.ZERO
var design_every := 5.0
var design_color := Color("#7f7a70")


class Strip:
	var at := "sides"
	var width := 1.0
	var paving: Paving


static func make(p_kind: String, p_color: Color, p_grime: float) -> Paving:
	var p := Paving.new()
	p.kind = p_kind
	p.color = p_color
	p.other = p_color.darkened(0.25)
	p.grime = p_grime
	return p


## One place of a style file. What it does not say is the barri's own.
static func from_dict(d: Dictionary, ctx: String, barri: Paving, r: DataReader) -> Paving:
	var kind_text := r.text(d, "ground", ctx)
	if not kind_text in KINDS:
		r.fail(ctx, "ground must be one of %s" % ", ".join(KINDS))
		return barri
	var p := make(kind_text, _color(d, "color", ctx, barri.color, r), barri.grime)
	p.other = _color(d, "other", ctx, p.other, r)
	if d.has("piece"):
		p.piece = Vector2(r.num(d, "piece", ctx), r.num(d, "piece_deep", ctx))
		if not kind_text in CUT or minf(p.piece.x, p.piece.y) <= 0.0:
			r.fail(ctx, "piece and piece_deep are a cut stone's size in meters")
	if d.has("design"):
		p._read_design(r.obj(d, "design", ctx), ctx + " design", r)
	if not d.has("strips"):
		return p
	for sd in r.dicts(d, "strips", ctx):
		var s := Strip.new()
		s.at = r.text(sd, "at", ctx)
		if not s.at in AT:
			r.fail(ctx, "a strip's at must be one of %s" % ", ".join(AT))
		s.width = r.num(sd, "width", ctx)
		if s.width <= 0.0:
			r.fail(ctx, "a strip's width must be positive")
		if sd.has("strips"):
			r.fail(ctx, "a strip has no strips of its own")
		s.paving = from_dict(sd, ctx + " strip", barri, r)
		p.strips.append(s)
	return p


func _read_design(d: Dictionary, ctx: String, r: DataReader) -> void:
	design = r.text(d, "kind", ctx)
	if not design in DESIGNS or not kind in CUT:
		r.fail(ctx, "a design is one of %s, in cut stone" % ", ".join(DESIGNS))
	design_at = Vector2(r.num(d, "x", ctx), r.num(d, "z", ctx))
	design_every = r.num(d, "every", ctx)
	if design_every <= 0.0:
		r.fail(ctx, "a design's every must be positive")
	design_color = _color(d, "color", ctx, design_color, r)


static func _color(
	d: Dictionary, key: String, ctx: String, fallback: Color, r: DataReader
) -> Color:
	if not d.has(key):
		return fallback
	var text := r.text(d, key, ctx)
	if not Color.html_is_valid(text):
		r.fail(ctx, "%s is not a #rrggbb colour" % key)
		return fallback
	return Color(text)


## `along_z`: the ground is longer that way, so its courses run that way.
func material(along_z: bool) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	if kind in PANOTS:
		sm.shader = PANOT_SHADER
		sm.set_shader_parameter("kind", PANOTS.find(kind))
		sm.set_shader_parameter("base_color", color)
		sm.set_shader_parameter("groove_color", color.darkened(0.38))
		sm.set_shader_parameter("grout_color", color.darkened(0.5))
	elif kind == "hex":
		sm.shader = HEX_SHADER
		sm.set_shader_parameter("base_color", color)
		sm.set_shader_parameter("joint_color", color.darkened(0.38))
	elif kind == "saulo":
		sm.shader = SAULO_SHADER
		sm.set_shader_parameter("sand_color", color)
	elif kind == "litter":
		sm.shader = LITTER_SHADER
		sm.set_shader_parameter("leaf_color", color)
		sm.set_shader_parameter("moss_color", other)
	elif kind == "slabs":
		sm.shader = SLABS_SHADER
		sm.set_shader_parameter("stone_color", color)
		sm.set_shader_parameter("joint_color", color.darkened(0.45))
	elif kind == "yard":
		sm.shader = YARD_SHADER
		sm.set_shader_parameter("stone_color", color)
	elif kind == "games":
		sm.shader = GAMES_SHADER
		sm.set_shader_parameter("asphalt", color)
	elif kind == "lattice":
		sm.shader = LATTICE_SHADER
		sm.set_shader_parameter("block_color", color)
		sm.set_shader_parameter("line_color", other)
	elif kind == "waves":
		sm.shader = WAVE_SHADER
		sm.set_shader_parameter("light_color", color)
		sm.set_shader_parameter("dark_color", other)
		sm.set_shader_parameter("joint_color", other.darkened(0.25))
		sm.set_shader_parameter("turned", along_z)
	else:
		sm.shader = STONE_SHADER
		sm.set_shader_parameter("stone_color", color)
		sm.set_shader_parameter("other_color", other)
		sm.set_shader_parameter("joint_color", color.darkened(0.38))
		sm.set_shader_parameter("turned", along_z)
		for key: String in CUT[kind]:
			sm.set_shader_parameter(key, CUT[kind][key])
		if piece != Vector2.ZERO:
			sm.set_shader_parameter("piece", piece)
		if design != "":
			sm.set_shader_parameter("design", DESIGNS.find(design) + 1)
			sm.set_shader_parameter("design_at", design_at)
			sm.set_shader_parameter("design_every", design_every)
			sm.set_shader_parameter("design_color", design_color)
	sm.set_shader_parameter("grime", grime)
	return sm


## `rect` cut into its strips and what is left inside them.
func zones(rect: Rect2) -> Array[Zone]:
	var out: Array[Zone] = []
	var left := rect
	var along_z := rect.size.y > rect.size.x
	for s in strips:
		if s.at == "middle":
			continue
		var low := s.at in ["sides", "round", "low"]
		var high := s.at in ["sides", "round", "high"]
		if s.at != "ends":
			left = _peel(left, not along_z, s, low, high, out)
		if s.at in ["round", "ends"]:
			left = _peel(left, along_z, s, true, true, out)
	var rest: Array[Rect2] = [left]
	for s in strips:
		if s.at == "middle":
			var mid := _middle(left, along_z, s.width)
			rest = Paving.without(rest, mid)
			out.append(Zone.make(mid, s.paving, along_z))
	for part in rest:
		out.append(Zone.make(part, self, along_z))
	return out


## Takes strip `s` off the low and high ends of `r` across z (or x), and
## returns what is left.
static func _peel(
	r: Rect2, across_z: bool, s: Strip, low: bool, high: bool, out: Array[Zone]
) -> Rect2:
	var axis := 1 if across_z else 0
	var strip_size := r.size
	strip_size[axis] = s.width
	var left := r
	if low:
		out.append(Zone.make(Rect2(r.position, strip_size), s.paving, not across_z))
		left.position[axis] += s.width
		left.size[axis] -= s.width
	if high:
		var at := r.position
		at[axis] = r.end[axis] - s.width
		out.append(Zone.make(Rect2(at, strip_size), s.paving, not across_z))
		left.size[axis] -= s.width
	return left


static func _middle(r: Rect2, along_z: bool, width: float) -> Rect2:
	var axis := 0 if along_z else 1
	var mid := r
	mid.position[axis] = r.get_center()[axis] - width * 0.5
	mid.size[axis] = width
	return mid


## `parts` less `hole`, still as rectangles.
static func without(parts: Array[Rect2], hole: Rect2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in parts:
		var cut := p.intersection(hole)
		if not cut.has_area():
			out.append(p)
			continue
		var around: Array[Rect2] = [
			Rect2(p.position, Vector2(p.size.x, cut.position.y - p.position.y)),
			Rect2(Vector2(p.position.x, cut.end.y), Vector2(p.size.x, p.end.y - cut.end.y)),
			Rect2(
				Vector2(p.position.x, cut.position.y),
				Vector2(cut.position.x - p.position.x, cut.size.y)
			),
			Rect2(Vector2(cut.end.x, cut.position.y), Vector2(p.end.x - cut.end.x, cut.size.y)),
		]
		for a in around:
			if a.size.x > 0.001 and a.size.y > 0.001:
				out.append(a)
	return out


## A rectangle of ground all paved alike.
class Zone:
	var rect: Rect2
	var paving: Paving
	var along_z: bool

	static func make(p_rect: Rect2, p_paving: Paving, p_along_z: bool) -> Zone:
		var z := Zone.new()
		z.rect = p_rect
		z.paving = p_paving
		z.along_z = p_along_z
		return z
