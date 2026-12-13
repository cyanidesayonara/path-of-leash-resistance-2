class_name BarcelonaDressing
extends RefCounted
## Stylized toy-town Barcelona materials, sculpted street furniture details and
## diorama tabletop plinth (docs/ART_DIRECTION.md). Decorative child meshes
## never carry GreyboxBuilder.META so LayoutAudit stays exact.

const PANOT_SHADER := preload("res://world/shaders/panot_paving.gdshader")
const FACADE_SHADER := preload("res://world/shaders/catalan_facade.gdshader")
const ROAD_SHADER := preload("res://world/shaders/road_asphalt.gdshader")
const FOLIAGE_SHADER := preload("res://world/shaders/foliage_sway.gdshader")

## Warm Gracia stucco palette (ART_DIRECTION.md: warm stone, terracotta, ochre, cream)
const BUILDING_PALETTE: Array[Color] = [
	Color("#e2c59f"),
	Color("#d9a97c"),
	Color("#e7d3b3"),
	Color("#cf966e"),
	Color("#dcc29c"),
	Color("#d4b496"),
]
const SHUTTER_PALETTE: Array[Color] = [
	Color("#355c42"),
	Color("#3e664b"),
	Color("#2f4e3c"),
	Color("#5a4a3a"),
]
const IRON_COLOR := Color("#23292e")
const LANTERN_GLOW := Color("#ffe6a3")
const WOOD_COLOR := Color("#9c6b3f")
const AWNING_COLOR := Color("#ffb020")
const TERRACOTTA := Color("#b85d3b")
const PLINTH_WOOD := Color("#6e4f35")
const TREE_PIT_SIZE := Vector3(1.15, 0.08, 1.15)
const PENNANT_SIZE := Vector3(0.42, 0.48, 0.04)
const FLOWER_COLORS: Array[Color] = [Color("#e5487a"), Color("#ffb020"), Color("#f4f1ea")]


## Returns a stylized Material for `s` (cached by kind where shared).
static func material_for(cache: Dictionary[String, Material], s: Solid) -> Material:
	var kid := s.kind.id
	if kid == "building":
		var h: int = absi(s.id.hash())
		var idx := h % BUILDING_PALETTE.size()
		var key := "building_%d" % idx
		if not cache.has(key):
			var sm := ShaderMaterial.new()
			sm.shader = FACADE_SHADER
			sm.set_shader_parameter("wall_color", BUILDING_PALETTE[idx])
			sm.set_shader_parameter("shutter_color", SHUTTER_PALETTE[h % SHUTTER_PALETTE.size()])
			cache[key] = sm
		return cache[key]
	if cache.has(kid):
		return cache[kid]
	var mat: Material
	match kid:
		"ground", "sidewalk":
			var sm := ShaderMaterial.new()
			sm.shader = PANOT_SHADER
			if kid == "sidewalk":
				sm.set_shader_parameter("base_color", Color("#cfc3ae"))
			mat = sm
		"road":
			var sm := ShaderMaterial.new()
			sm.shader = ROAD_SHADER
			mat = sm
		_:
			var std := StandardMaterial3D.new()
			std.albedo_color = s.kind.color
			std.roughness = 0.55 if kid in ["lamppost", "bollard", "hydrant"] else 0.82
			if kid in ["lamppost", "bollard", "handrail"]:
				std.metallic = 0.35
			mat = std
	cache[kid] = mat
	return mat


## Adds decorative sculpted details (no solid_id meta) to a built solid node.
static func dress_solid(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	match s.kind.id:
		"tree":
			_dress_tree(node, s, cache)
		"lamppost":
			_dress_lamppost(node, s, cache)
		"bench":
			_dress_bench(node, s, cache)
		"kiosk":
			_dress_kiosk(node, s, cache)
		"bollard":
			_dress_bollard(node, s, cache)
		"hydrant":
			_dress_hydrant(node, s, cache)
		"flower_bed":
			_dress_flower_bed(node, s, cache)
		"cafe_table":
			_dress_cafe_table(node, s, cache)
		"garland":
			_dress_garland(node, s, cache)


## Adds a warm wooden diorama tabletop plinth underneath the layout's bounds.
static func add_diorama_plinth(root: Node3D, layout: Layout) -> void:
	var b := layout.world_bounds
	var pad := 1.6
	var thick := 1.4
	var plinth := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(b.size.x + pad * 2.0, thick, b.size.y + pad * 2.0)
	plinth.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PLINTH_WOOD
	mat.roughness = 0.85
	plinth.material_override = mat
	plinth.position = Vector3(
		b.position.x + b.size.x * 0.5,
		layout.ground_y - thick * 0.5 - 0.12,
		b.position.y + b.size.y * 0.5
	)
	root.add_child(plinth)


static func _foliage_mat(cache: Dictionary[String, Material]) -> Material:
	if not cache.has("_foliage"):
		var sm := ShaderMaterial.new()
		sm.shader = FOLIAGE_SHADER
		cache["_foliage"] = sm
	return cache["_foliage"]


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


static func _dress_tree(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var fmat := _foliage_mat(cache)
	var top_y := s.half.y
	var puffs := [
		[Vector3(0.0, top_y + 0.1, 0.0), 1.45],
		[Vector3(0.65, top_y - 0.35, 0.45), 1.05],
		[Vector3(-0.6, top_y - 0.3, -0.4), 1.1],
	]
	for pf: Array in puffs:
		var mi := MeshInstance3D.new()
		var sp := SphereMesh.new()
		var r: float = pf[1]
		var at: Vector3 = pf[0]
		sp.radius = r
		sp.height = r * 1.65
		sp.radial_segments = 10
		sp.rings = 6
		mi.mesh = sp
		mi.material_override = fmat
		mi.position = at
		node.add_child(mi)
	# Recessed dark stone pit curb at tree base
	var pit := MeshInstance3D.new()
	var pbox := BoxMesh.new()
	pbox.size = TREE_PIT_SIZE
	pit.mesh = pbox
	pit.material_override = _std(cache, "_soil", Color("#59432f"), 0.95)
	pit.position = Vector3(0.0, -s.half.y + 0.04, 0.0)
	node.add_child(pit)


static func _dress_lamppost(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var iron := _std(cache, "_iron", IRON_COLOR, 0.45)
	var base := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.11
	bc.bottom_radius = 0.18
	bc.height = 0.55
	bc.radial_segments = 10
	base.mesh = bc
	base.material_override = iron
	base.position = Vector3(0.0, -s.half.y + 0.275, 0.0)
	node.add_child(base)
	var globe := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.22
	sp.height = 0.44
	sp.radial_segments = 10
	sp.rings = 6
	globe.mesh = sp
	globe.material_override = _std(cache, "_lantern", LANTERN_GLOW, 0.2, LANTERN_GLOW)
	globe.position = Vector3(0.0, s.half.y + 0.18, 0.0)
	node.add_child(globe)


static func _dress_bench(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var wood := _std(cache, "_wood", WOOD_COLOR, 0.72)
	var back := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(s.half.x * 2.0, 0.42, 0.08)
	back.mesh = bbox
	back.material_override = wood
	back.position = Vector3(0.0, s.half.y + 0.16, -s.half.z + 0.06)
	node.add_child(back)


static func _dress_kiosk(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var awning := MeshInstance3D.new()
	var abox := BoxMesh.new()
	abox.size = Vector3(s.half.x * 2.25, 0.16, s.half.z * 2.3)
	awning.mesh = abox
	awning.material_override = _std(cache, "_awning", AWNING_COLOR, 0.78)
	awning.position = Vector3(0.0, s.half.y + 0.06, 0.0)
	node.add_child(awning)


static func _dress_bollard(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var cap := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = s.radius() * 1.05
	sp.height = s.radius() * 2.0
	sp.radial_segments = 8
	sp.rings = 5
	cap.mesh = sp
	cap.material_override = _std(cache, "_iron", IRON_COLOR, 0.45)
	cap.position = Vector3(0.0, s.half.y, 0.0)
	node.add_child(cap)


static func _dress_hydrant(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var cap := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = s.radius() * 1.05
	sp.height = s.radius() * 1.8
	sp.radial_segments = 8
	sp.rings = 5
	cap.mesh = sp
	cap.material_override = _std(cache, "_hydrant_cap", Color("#c93c32"), 0.4)
	cap.position = Vector3(0.0, s.half.y, 0.0)
	node.add_child(cap)


static func _dress_flower_bed(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	for k in 5:
		var tuft := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.18
		sp.height = 0.28
		sp.radial_segments = 6
		sp.rings = 4
		tuft.mesh = sp
		var col := FLOWER_COLORS[k % FLOWER_COLORS.size()]
		tuft.material_override = _std(cache, "_flw_%d" % (k % 3), col, 0.7)
		var ox := -s.half.x * 0.7 + float(k) * (s.half.x * 1.4 / 4.0)
		var oz := 0.16 if (k % 2 == 0) else -0.16
		tuft.position = Vector3(ox, s.half.y + 0.1, oz)
		node.add_child(tuft)


static func _dress_cafe_table(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var h: int = absi(s.id.hash())
	if h % 2 != 0:
		return
	var pole := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 0.03
	pc.bottom_radius = 0.03
	pc.height = 1.65
	pole.mesh = pc
	pole.material_override = _std(cache, "_umb_pole", Color("#5e4430"), 0.8)
	pole.position = Vector3(0.0, s.half.y + 0.82, 0.0)
	pole.visibility_range_end = 75.0
	node.add_child(pole)
	var canopy := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.06
	cc.bottom_radius = 1.05
	cc.height = 0.36
	cc.radial_segments = 8
	canopy.mesh = cc
	var palette: Array[Color] = [Color("#f2e4c8"), Color("#c95d3e"), Color("#3c6e5c")]
	var idx: int = h % palette.size()
	canopy.material_override = _std(cache, "_umb_%d" % idx, palette[idx], 0.85)
	canopy.position = Vector3(0.0, s.half.y + 1.62, 0.0)
	canopy.visibility_range_end = 75.0
	node.add_child(canopy)


static func _dress_garland(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var colors: Array[Color] = [
		Color("#ffb020"),
		Color("#e5484d"),
		Color("#1fc9b7"),
		Color("#f5ead6"),
	]
	var span := s.half.x * 1.8
	for k in 7:
		var flag := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = PENNANT_SIZE
		flag.mesh = pr
		var ci := k % colors.size()
		flag.material_override = _std(cache, "_pennant_%d" % ci, colors[ci], 0.75)
		var ox := -span * 0.5 + float(k) * (span / 6.0)
		flag.position = Vector3(ox, s.half.y - 0.32, 0.0)
		flag.rotation.z = PI
		flag.visibility_range_end = 120.0
		node.add_child(flag)


## Syncs warm lit apartment windows and streetlamp globe glow to evening t [0..1].
static func set_evening(root: Node3D, t: float) -> void:
	if root == null:
		return
	var ev := clampf(t, 0.0, 1.0)
	var seen: Dictionary[int, bool] = {}
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		var mat := mi.material_override
		if mat == null:
			continue
		var iid := mat.get_instance_id()
		if seen.has(iid):
			continue
		seen[iid] = true
		if mat is ShaderMaterial:
			var sm: ShaderMaterial = mat
			if sm.shader == FACADE_SHADER:
				sm.set_shader_parameter("evening", ev)
		elif mat is StandardMaterial3D:
			var std: StandardMaterial3D = mat
			if std.emission_enabled:
				std.emission_energy_multiplier = lerpf(0.7, 3.2, ev)
