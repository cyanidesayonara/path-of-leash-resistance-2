class_name RoundHotel
extends RefCounted
## The round hotel on the square beside the Rambla del Raval
## (docs/specs/raval.md): ten floors behind one skin of metal mesh, glass at
## the foot, a deck of parasols on the roof. Its name and its owner are
## nobody's: the sign says hotel.

const KIND := "round_hotel"
const SHADER := preload("res://world/shaders/hotel_mesh.gdshader")
const SIDES := 48
const FOOT := 4.4  # m of glass under the skin
const STOREY := 3.5  # m
const WHITE := Color("#e9e6de")
const DECK := Color("#b9a184")
const GLASS := Color("#3a464c")
const STEEL := Color("#5c6266")
const CLOTH := Color("#f1e7d2")
const LOBBY := Color("#ffc98a")


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id != KIND:
		return null
	if not meshes.has(KIND):
		meshes[KIND] = _mesh(s, cache)
	return meshes[KIND]


static func skin(cache: Dictionary[String, Material], r: float) -> ShaderMaterial:
	if not cache.has("_hotel_skin"):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("storey", STOREY)
		m.set_shader_parameter("girth", TAU * r)
		cache["_hotel_skin"] = m
	return cache["_hotel_skin"]


## The lobby's lamps, on day and night.
static func lamp_lit(cache: Dictionary[String, Material]) -> Material:
	var m := ToyMesh.paint(cache, "_hotel_lobby", LOBBY, 0.6)
	m.emission_enabled = true
	m.emission = LOBBY
	m.emission_energy_multiplier = 0.9
	return m


## The skin of the one built, or of the glass tower, for the evening to reach.
static func skin_of(mi: MeshInstance3D) -> Material:
	if mi == null or mi.mesh == null:
		return null
	for k in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(k) as ShaderMaterial
		if m != null and m.shader in [SHADER, MarketFurniture.SHADER]:
			return m
	return null


static func _mesh(s: Solid, cache: Dictionary[String, Material]) -> Mesh:
	var r := s.half.x
	var tall := s.half.y * 2.0
	var t := ToyMesh.new()
	t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
	var white := ToyMesh.paint(cache, "_hotel_white", WHITE, 0.6)
	var steel := ToyMesh.paint(cache, "_hotel_steel", STEEL, 0.4, 0.5)
	var glass := ToyMesh.paint(cache, "_hotel_glass", GLASS, 0.12, 0.3)
	var deck := ToyMesh.paint(cache, "_hotel_deck", DECK, 0.85)
	var cloth := ToyMesh.cloth(cache, "_hotel_cloth", CLOTH)
	# the lobby, set back under the floors, and the posts round it
	var lobby := lamp_lit(cache)
	t.cylinder(lobby, r - 0.62, r - 0.62, 0.22, Vector3.UP * (FOOT - 0.35), SIDES)
	t.cylinder(glass, r - 0.7, r - 0.7, FOOT, Vector3.UP * FOOT * 0.5, SIDES)
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		var post := Vector3(sin(a) * (r - 0.35), FOOT * 0.5, cos(a) * (r - 0.35))
		t.cylinder(white, 0.17, 0.17, FOOT, post, 8)
	t.cylinder(white, r, r, 0.45, Vector3.UP * (FOOT + 0.1), SIDES)
	# the skin
	var top := tall - 2.6
	t.lathe(
		skin(cache, r),
		PackedVector2Array([Vector2(r - 0.05, FOOT + 0.3), Vector2(r - 0.05, top)]),
		Vector3.ZERO,
		SIDES
	)
	# the roof: a rail, a deck, a pavilion and parasols
	var floor_y := top - 1.0
	t.cylinder(deck, r - 0.3, r - 0.3, 0.2, Vector3.UP * floor_y, SIDES)
	t.lathe(
		steel,
		PackedVector2Array(
			[
				Vector2(r - 0.05, top),
				Vector2(r + 0.05, top + 0.06),
				Vector2(r - 0.12, top + 0.12),
				Vector2(r - 0.2, top)
			]
		),
		Vector3.ZERO,
		SIDES
	)
	t.cylinder(white, r * 0.42, r * 0.42, 2.6, Vector3.UP * (floor_y + 1.3), 24)
	t.cylinder(steel, r * 0.5, r * 0.5, 0.18, Vector3.UP * (floor_y + 2.7), 24)
	for k in 9:
		var a := TAU * k / 9.0
		var at := Vector3(sin(a), 0.0, cos(a)) * r * 0.76 + Vector3.UP * floor_y
		t.cylinder(steel, 0.04, 0.04, 2.4, at + Vector3.UP * 1.2, 6)
		t.cylinder(cloth, 1.05, 0.05, 0.42, at + Vector3.UP * 2.4, 8)
	return t.mesh()
