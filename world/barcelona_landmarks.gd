class_name BarcelonaLandmarks
extends RefCounted
## Bespoke sculpted silhouettes for signature Barcelona landmarks (Placa Reial
## fountain, Sagrada Familia basilica spires, Park Guell Trencadis benches).

const TRENCADIS_TILE_SIZE := Vector3(0.42, 0.16, 0.12)
const TRENCADIS_COLORS: Array[Color] = [Color("#ffb020"), Color("#1fc9b7"), Color("#e5487a")]


## The solid's own cylinder is the basin, so what blocks bodies is what is
## drawn; this adds the water filling it to the brim, the stem and the bowl.
static func dress_fountain(
	node: Node3D, s: Solid, cache: Dictionary[String, Material], sea_shader: Shader
) -> void:
	var stone := _std(cache, "_fountain_stone", Color("#d8cdb8"), 0.85)
	var water_mat: Material = cache.get("sea_water", null)
	if water_mat == null:
		var sm := ShaderMaterial.new()
		sm.shader = sea_shader
		cache["sea_water"] = sm
		water_mat = sm
	var pool := s.half.x - 0.35
	var water := _cyl(pool, pool, 0.06, 16, water_mat, Vector3(0.0, s.half.y - 0.02, 0.0))
	var stem := _cyl(0.35, 0.65, 2.8, 8, stone, Vector3(0.0, -s.half.y + 1.8, 0.0))
	var bowl := _cyl(1.15, 0.42, 0.36, 8, stone, Vector3(0.0, -s.half.y + 2.55, 0.0))
	for m: MeshInstance3D in [water, stem, bowl]:
		node.add_child(m)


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
