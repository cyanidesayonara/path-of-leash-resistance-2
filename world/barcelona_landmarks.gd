class_name BarcelonaLandmarks
extends RefCounted
## Bespoke sculpted silhouettes for signature Barcelona landmarks (Placa Reial
## fountain, Sagrada Familia basilica spires, Park Guell Trencadis benches).

const FALLING_WATER := preload("res://world/shaders/falling_water.gdshader")
const FOUNTAIN_STONE := Color("#b9ab92")
const FOUNTAIN_IRON := Color("#3f4d46")
const LOWER_BOWL := 1.2  # m
const UPPER_BOWL := 0.62  # m
const TRENCADIS_TILE_SIZE := Vector3(0.42, 0.16, 0.12)
const TRENCADIS_COLORS: Array[Color] = [Color("#ffb020"), Color("#1fc9b7"), Color("#e5487a")]


## The basin, turned in the solid's own cylinder, so what blocks bodies is
## what is drawn: a step, a waist, a rolled lip and the bowl inside it.
static func fountain_basin(s: Solid, cache: Dictionary[String, Material]) -> Mesh:
	var stone := _std(cache, "_fountain_stone", FOUNTAIN_STONE, 0.88)
	var r := s.radius()
	var h := s.half.y * 2.0
	var profile := PackedVector2Array()
	for p: Vector2 in [
		Vector2(0.0, 0.0),
		Vector2(0.0, 0.16),
		Vector2(0.16, 0.22),
		Vector2(0.2, 0.62),
		Vector2(0.06, 0.8),
		Vector2(0.0, 0.86),
		Vector2(0.0, 0.96),
		Vector2(0.04, 1.0),
		Vector2(0.34, 1.0),
		Vector2(0.38, 0.95),
		Vector2(0.4, 0.4)
	]:
		profile.append(Vector2(r - p.x, -s.half.y + p.y * h))
	profile.append(Vector2(0.0, -s.half.y + 0.4 * h))
	var t := ToyMesh.new()
	t.lathe(stone, profile, Vector3.ZERO, 32)
	return t.mesh()


## Water to the brim, the iron column with its two bowls, and the water
## coming down off each.
static func dress_fountain(
	node: Node3D, s: Solid, cache: Dictionary[String, Material], sea_shader: Shader
) -> void:
	var water_mat: Material = cache.get("sea_water", null)
	if water_mat == null:
		var sm := ShaderMaterial.new()
		sm.shader = sea_shader
		cache["sea_water"] = sm
		water_mat = sm
	var y0 := -s.half.y
	var pool := s.half.x - 0.37
	var water := _cyl(pool, pool, 0.04, 32, water_mat, Vector3(0.0, s.half.y - 0.09, 0.0))
	water.name = "Water"
	node.add_child(water)
	var iron := _std(cache, "_fountain_iron", FOUNTAIN_IRON, 0.5)
	var t := ToyMesh.new()
	var column := PackedVector2Array()
	for p: Vector2 in [
		Vector2(0.72, 0.2),
		Vector2(0.72, 0.8),
		Vector2(0.5, 0.92),
		Vector2(0.24, 1.05),
		Vector2(0.2, 1.5),
		Vector2(0.3, 1.62),
		Vector2(0.3, 1.7),
		Vector2(0.95, 1.92),
		Vector2(LOWER_BOWL, 2.06),
		Vector2(LOWER_BOWL - 0.04, 2.1),
		Vector2(0.9, 2.02),
		Vector2(0.18, 2.0),
		Vector2(0.14, 2.55),
		Vector2(0.22, 2.66),
		Vector2(0.52, 2.8),
		Vector2(UPPER_BOWL, 2.9),
		Vector2(UPPER_BOWL - 0.03, 2.93),
		Vector2(0.4, 2.87),
		Vector2(0.1, 2.86),
		Vector2(0.09, 3.1),
		Vector2(0.16, 3.2),
		Vector2(0.1, 3.34),
		Vector2(0.0, 3.42)
	]:
		column.append(Vector2(p.x, y0 + p.y))
	t.lathe(iron, column, Vector3.ZERO, 20)
	var stem := MeshInstance3D.new()
	stem.name = "Stem"
	stem.mesh = t.mesh()
	node.add_child(stem)
	var brim := s.half.y - 0.08
	node.add_child(_fall("LowerFall", LOWER_BOWL, y0 + 2.08, brim, cache))
	node.add_child(_fall("UpperFall", UPPER_BOWL, y0 + 2.92, y0 + 2.06, cache))


## A curtain of water off a bowl of radius `r` at `top`, thrown out a
## little as it falls to `foot`.
static func _fall(
	label: String, r: float, top: float, foot: float, cache: Dictionary[String, Material]
) -> MeshInstance3D:
	if not cache.has("_falling_water"):
		var sm := ShaderMaterial.new()
		sm.shader = FALLING_WATER
		cache["_falling_water"] = sm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 24
	var drops := 4
	for k in sides:
		for d in drops:
			for c: Vector2i in [
				Vector2i(0, 0),
				Vector2i(1, 0),
				Vector2i(1, 1),
				Vector2i(0, 0),
				Vector2i(1, 1),
				Vector2i(0, 1)
			]:
				var u := float(k + c.x) / sides
				var v := float(d + c.y) / drops
				var a := u * TAU
				var wide := r + 0.2 * sqrt(v)
				st.set_normal(Vector3(sin(a), 0.0, cos(a)))
				st.set_uv(Vector2(u, v))
				st.add_vertex(Vector3(sin(a) * wide, lerpf(top, foot, v * v), cos(a) * wide))
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = st.commit()
	mi.material_override = cache["_falling_water"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = GreyboxBuilder.RANGE_SMALL
	return mi


static func dress_basilica_spires(
	node: Node3D, s: Solid, cache: Dictionary[String, Material]
) -> void:
	var stone := _std(cache, "_basilica_stone", Color("#d9c29c"), 0.86)
	var gold := _std(cache, "_basilica_gold", Color("#ffb020"), 0.35, Color("#ffd166"))
	var offsets := [[-9.0, -8.0], [9.0, -8.0], [-9.0, 8.0], [9.0, 8.0], [0.0, 0.0]]
	for i in offsets.size():
		var ox: float = offsets[i][0]
		var oz: float = offsets[i][1]
		var tall := 26.0 if i == 4 else 18.0
		var base_r := 2.6 if i == 4 else 1.75
		node.add_child(_cyl(0.45, base_r, tall, 8, stone, Vector3(ox, s.half.y + tall * 0.5, oz)))
		var fin := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.85 if i == 4 else 0.58
		sp.height = sp.radius * 2.2
		fin.mesh = sp
		fin.material_override = gold
		fin.position = Vector3(ox, s.half.y + tall + sp.radius * 0.7, oz)
		node.add_child(fin)


static func dress_trencadis_bench(
	node: Node3D, s: Solid, cache: Dictionary[String, Material]
) -> void:
	for i in 4:
		var tile := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = TRENCADIS_TILE_SIZE
		tile.mesh = box
		var ci := i % TRENCADIS_COLORS.size()
		tile.material_override = _std(cache, "_trencadis_%d" % ci, TRENCADIS_COLORS[ci], 0.32)
		tile.position = Vector3(-0.66 + float(i) * 0.44, s.half.y + 0.14, -0.22)
		node.add_child(tile)


static func _cyl(
	top_r: float, bot_r: float, h: float, segs: int, mat: Material, pos: Vector3
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top_r
	c.bottom_radius = bot_r
	c.height = h
	c.radial_segments = segs
	mi.mesh = c
	mi.material_override = mat
	mi.position = pos
	return mi


static func _std(
	cache: Dictionary[String, Material], key: String, col: Color, rough := 0.75, emit := Color.BLACK
) -> Material:
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		if emit != Color.BLACK:
			m.emission_enabled = true
			m.emission = emit
			m.emission_energy_multiplier = 1.4
		cache[key] = m
	return cache[key]
