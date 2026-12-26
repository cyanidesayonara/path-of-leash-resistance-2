class_name BrokenTiles
extends RefCounted
## The materials laid piece by piece (world/shaders/broken_tiles.gdshader):
## Park Güell's mosaics and rubble, and the hedges and flower borders of the
## parks. One of each in a build's cache.

const SHADER := preload("res://world/shaders/broken_tiles.gdshader")
## Per kind: the size of a piece and how far a color holds, m; the joint's
## share; how many pieces are of another color; gloss; mortar; six colors.
const KINDS: Dictionary[String, Dictionary] = {
	"bench":
	{
		"cell": 0.1,
		"patch_size": 0.85,
		"mixed": 0.22,
		"gloss": 0.7,
		"mortar": "#d9d2c0",
		"colors": ["#f2eee2", "#2f6fb0", "#e2a62b", "#3f8f6a", "#efe6cf", "#b5583a"]
	},
	"white":
	{
		"cell": 0.12,
		"patch_size": 0.9,
		"mixed": 0.12,
		"gloss": 0.7,
		"mortar": "#cfc6b2",
		"colors": ["#f4f0e6", "#eee8da", "#f6f3ec", "#e9e2d2", "#f1ecdf", "#c9d6d8"]
	},
	"dragon":
	{
		"cell": 0.075,
		"patch_size": 0.3,
		"mixed": 0.3,
		"gloss": 0.8,
		"mortar": "#cbbf9f",
		"colors": ["#2f7fb8", "#e0a32e", "#4d9a5e", "#2a5f9a", "#d9782f", "#77b6a6"]
	},
	"drac":
	{
		"cell": 0.085,
		"patch_size": 0.34,
		"mixed": 0.3,
		"gloss": 0.85,
		"carried": true,
		"mortar": "#cbbf9f",
		"belly": "#f3ead2",
		"spot": "#e08a2c",
		"colors": ["#2f7fb8", "#3f9c8c", "#4d9a5e", "#2a5f9a", "#8fc0a4", "#77b6a6"]
	},
	"tower":
	{
		"cell": 0.42,
		"patch_size": 0.55,
		"mixed": 0.35,
		"gloss": 0.6,
		"mortar": "#e8e2d4",
		"colors": ["#f2efe6", "#3f79ab", "#eef0ea", "#5b93bd", "#f4f1e8", "#2f6496"]
	},
	"roof":
	{
		"cell": 0.2,
		"patch_size": 0.9,
		"mixed": 0.3,
		"gloss": 0.5,
		"mortar": "#cdbf9f",
		"colors": ["#b9744a", "#c98a5a", "#a9633f", "#d8b58a", "#b06c46", "#e6dcc6"]
	},
	"batllo":
	{
		"cell": 0.15,
		"patch_size": 1.5,
		"mixed": 0.42,
		"gloss": 0.75,
		"mortar": "#cfc9bb",
		"colors": ["#e4dfd0", "#8fb0c4", "#d9d2bd", "#9dbb9c", "#5f86b4", "#c9a86e"]
	},
	"scales":
	{
		"cell": 0.3,
		"patch_size": 1.1,
		"mixed": 0.4,
		"gloss": 0.85,
		"mortar": "#2c4a63",
		"colors": ["#3f78a6", "#5a6fae", "#3f8f9c", "#6d8fc0", "#4a5f9a", "#58a08e"]
	},
	"scales_pink":
	{
		"cell": 0.3,
		"patch_size": 1.1,
		"mixed": 0.4,
		"gloss": 0.85,
		"mortar": "#7a5560",
		"colors": ["#c98a86", "#d9a48c", "#b8788e", "#d7b19a", "#a77fa3", "#cf9270"]
	},
	"amatller":
	{
		"cell": 0.24,
		"patch_size": 0.24,
		"mixed": 0.5,
		"gloss": 0.75,
		"mortar": "#b9b3a4",
		"colors": ["#e3e0d2", "#a9bccb", "#d9d6c4", "#8da9c2", "#e9e3cf", "#c3a78c"]
	},
	"sgraffito":
	{
		"cell": 0.17,
		"patch_size": 0.17,
		"mixed": 0.5,
		"gloss": 0.1,
		"mortar": "#e3cfab",
		"colors": ["#d2b48c", "#d9bd96", "#cfb089", "#dcc29d", "#d5b891", "#dfc7a3"]
	},
	"rubble":
	{
		"cell": 0.34,
		"patch_size": 0.8,
		"mixed": 0.6,
		"uneven": 0.18,
		"gloss": 0.0,
		"mortar": "#8a7350",
		"colors": ["#b9945f", "#a8844f", "#c9a873", "#94744a", "#b58c58", "#9f8a68"]
	},
	"glass":
	{
		"cell": 0.5,
		"patch_size": 1.4,
		"mixed": 0.4,
		"gloss": 0.9,
		"mortar": "#4a4038",
		"colors": ["#2f6fb0", "#c9472e", "#e2a62b", "#3f8f6a", "#4f86c0", "#d9782f"]
	},
	"hedge":
	{
		"cell": 0.11,
		"patch_size": 1.3,
		"mixed": 0.5,
		"uneven": 0.3,
		"joint": 0.12,
		"gloss": 0.0,
		"mortar": "#2e4224",
		"colors": ["#4c6b34", "#577a3a", "#435f2f", "#64883f", "#4f7038", "#3d5a2e"]
	},
	"lavender":
	{
		"cell": 0.13,
		"patch_size": 2.2,
		"mixed": 0.35,
		"uneven": 0.25,
		"joint": 0.16,
		"gloss": 0.0,
		"mortar": "#4d6340",
		"colors": ["#8a74b0", "#6f8a4c", "#9c86c0", "#7a64a4", "#83995a", "#a796c8"]
	},
	"flowers":
	{
		"cell": 0.15,
		"patch_size": 1.6,
		"mixed": 0.4,
		"uneven": 0.2,
		"joint": 0.16,
		"gloss": 0.0,
		"mortar": "#46632f",
		"colors": ["#d9573f", "#e8b33a", "#5d8a3c", "#f0e6d0", "#d77a94", "#6f9a45"]
	},
}


static func paint(cache: Dictionary[String, Material], kind: String) -> Material:
	var key := "_tiles_" + kind
	if not cache.has(key):
		var of := KINDS[kind]
		var m := ShaderMaterial.new()
		m.shader = SHADER
		var colors := PackedColorArray()
		for text: String in of["colors"]:
			colors.append(Color(text))
		m.set_shader_parameter("colors", colors)
		m.set_shader_parameter("mortar", Color(str(of["mortar"])))
		for key_of: String in [
			"cell", "patch_size", "mixed", "gloss", "uneven", "joint", "carried"
		]:
			if of.has(key_of):
				m.set_shader_parameter(key_of, of[key_of])
		for key_of: String in ["belly", "spot"]:
			if of.has(key_of):
				m.set_shader_parameter(key_of, Color(str(of[key_of])))
		cache[key] = m
	return cache[key]
