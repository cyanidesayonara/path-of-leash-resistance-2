class_name FilmRoom
extends Node3D
## A film's modeled set (docs/specs/cutscenes.md, Sets): a room baked by
## tools/sculpt/, its soft light in its vertices, with the sun let in by its
## openings and what the actors need to be lit as the room is. Also the
## pieces that move, by name.

const ROOMS: Dictionary[String, PackedScene] = {
	"piso": preload("res://view/models/piso.glb"),
	"plaza": preload("res://view/models/plaza.glb"),
	"station": preload("res://view/models/station.glb"),
	"lookout": preload("res://view/models/lookout.glb"),
}
const SHADER := preload("res://view/shaders/film_room.gdshader")
const PORTRAIT := preload("res://view/models/millie_portrait.png")
## Where each room's moving pieces hang, by name.
const HINGES: Dictionary[String, Vector3] = {"Door": Vector3(2.65, 0.0, -2.63)}
const DOOR_ANGLE := 98.0  # degrees, into the room, against its right wall
const PORTRAIT_AT := Vector3(-0.72, 1.72, -2.577)
const PORTRAIT_SIZE := Vector2(0.58, 0.7)
## How each room is lit: the baked light's strength (`soft`) and tint, the
## live sun (degrees), the even fill the actors get, the big soft lamp that
## gives them a shadow (`key`, from and to), and what keeps the sun out where
## the camera looks in (`dark`, each a middle and a size).
const LIGHTS: Dictionary[String, Dictionary] = {
	"piso":
	{
		"soft": 4.0,
		"warm": Color("#fffbf5"),
		"sun": Vector3(-39.0, -65.0, 0.0),
		"sun_color": Color("#ffdf9f"),
		"sun_energy": 5.0,
		"fill": Color("#ffe7cc"),
		"fill_energy": 0.5,
		"behind": Color("#f3e3c4"),
		"key": [Vector3(-1.6, 3.4, 3.4), Vector3(0.2, 0.4, -1.4)],
		"key_energy": 3.2,
		"dark":
		[
			[Vector3(0.0, 3.6, -0.25), Vector3(8.0, 0.1, 6.6)],
			[Vector3(0.0, 1.6, 2.2), Vector3(8.0, 4.4, 0.1)],
			[Vector3(-3.3, 3.0, -0.5), Vector3(0.6, 1.3, 6.0)],
		],
	},
	"plaza":
	{
		"soft": 1.0,
		"warm": Color("#ffffff"),
		"sun": Vector3(-42.0, 38.0, 0.0),
		"sun_color": Color("#fff0d0"),
		"sun_energy": 2.0,
		"fill": Color("#e2ecff"),
		"fill_energy": 0.6,
		"behind": Color("#a9d4ee"),
	},
	"station":
	{
		"soft": 1.0,
		"warm": Color("#ffffff"),
		"sun": Vector3(-88.0, 0.0, 0.0),
		"sun_color": Color("#fff4e0"),
		"sun_energy": 0.0,
		"fill": Color("#fff1dc"),
		"fill_energy": 0.6,
		"behind": Color("#30343c"),
		"key": [Vector3(-3.2, 2.7, 2.4), Vector3(0.0, 0.7, 0.4)],
		"key_energy": 4.0,
	},
	"lookout":
	{
		"soft": 1.0,
		"warm": Color("#ffffff"),
		"sun": Vector3(-11.0, 158.0, 0.0),
		"sun_color": Color("#ffa45c"),
		"sun_energy": 2.6,
		"fill": Color("#c9a0b4"),
		"fill_energy": 0.55,
		"behind": Color("#f0a070"),
		"key": [Vector3(2.6, 2.6, 3.6), Vector3(0.0, 0.8, -1.0)],
		"key_energy": 1.6,
	},
}
## What a room's evening changes.
const DUSK: Dictionary[String, Dictionary] = {
	"piso":
	{
		"soft": 2.4,
		"warm": Color("#f2d0bd"),
		"sun": Vector3(-24.0, -65.0, 0.0),
		"sun_color": Color("#ffb37a"),
		"fill": Color("#f2d0bd"),
		"fill_energy": 0.3,
		"behind": Color("#ffb37a"),
		"key_energy": 1.9,
	},
}

var pieces: Dictionary[String, Node3D] = {}
var _lit: Dictionary = {}


static func known(id: String) -> bool:
	return ROOMS.has(id)


func build(id: String, dusk := false) -> void:
	_lit = LIGHTS[id].duplicate()
	if dusk:
		var evening: Dictionary = DUSK.get(id, {})
		_lit.merge(evening, true)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("soft", _lit["soft"])
	mat.set_shader_parameter("warm", _lit["warm"])
	var model: Node3D = ROOMS[id].instantiate()
	add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
		pieces[String(mi.name)] = mi
		if mi.name == &"Sky":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = HINGES.get(String(mi.name), Vector3.ZERO)
	for dark: Array in _lit.get("dark", []):
		var shade := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = dark[1]
		shade.mesh = slab
		shade.position = dark[0]
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(shade)
	if id == "piso":
		_hang_portrait()
	if _lit.has("key"):
		var between: Array = _lit["key"]
		_hang_key(between)


func _hang_portrait() -> void:
	var art := MeshInstance3D.new()
	var canvas := QuadMesh.new()
	canvas.size = PORTRAIT_SIZE
	art.mesh = canvas
	var oils := StandardMaterial3D.new()
	oils.albedo_texture = PORTRAIT
	oils.roughness = 0.6
	oils.emission_enabled = true
	oils.emission_texture = PORTRAIT
	oils.emission_energy_multiplier = 0.35
	art.material_override = oils
	art.position = PORTRAIT_AT
	add_child(art)


func _hang_key(between: Array) -> void:
	var from: Vector3 = between[0]
	var to: Vector3 = between[1]
	var key := SpotLight3D.new()
	key.position = from
	key.basis = Basis.looking_at(to - from)
	key.spot_range = 9.0
	key.spot_angle = 48.0
	key.spot_attenuation = 0.6
	key.light_color = _lit["fill"]
	key.light_energy = _lit["key_energy"]
	key.light_size = 0.5
	key.light_specular = 0.2
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	add_child(key)


## A mug as wide as `size`, for a film to lose.
static func mug(size: Vector3) -> ArrayMesh:
	var cup := CylinderMesh.new()
	cup.height = size.y
	cup.top_radius = size.x * 0.5
	cup.bottom_radius = size.x * 0.44
	var tea := CylinderMesh.new()
	tea.height = 0.002
	tea.top_radius = size.x * 0.42
	tea.bottom_radius = tea.top_radius
	var ear := TorusMesh.new()
	ear.inner_radius = size.y * 0.2
	ear.outer_radius = size.y * 0.34
	var out := ArrayMesh.new()
	for part: Array in [
		[cup, Transform3D.IDENTITY],
		[ear, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(size.x * 0.52, 0.0, 0.0))],
		[tea, Transform3D(Basis.IDENTITY, Vector3(0.0, size.y * 0.5, 0.0))],
	]:
		var st := SurfaceTool.new()
		var piece: PrimitiveMesh = part[0]
		var at: Transform3D = part[1]
		st.append_from(piece, 0, at)
		st.commit(out)
	return out


## Lights `look` as the room is lit, not as the street is.
func light(look: Look) -> void:
	look.indoors(_lit)
