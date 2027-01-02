class_name BarcelonaDressing
extends RefCounted
## Stylized toy-town Barcelona materials, sculpted street furniture details and
## diorama tabletop plinth (docs/ART_DIRECTION.md). Decorative child meshes
## never carry GreyboxBuilder.META so LayoutAudit stays exact.

const FACADE_SHADER := preload("res://world/shaders/catalan_facade.gdshader")
const ROAD_SHADER := preload("res://world/shaders/road_asphalt.gdshader")
const FOLIAGE_SHADER := preload("res://world/shaders/foliage_sway.gdshader")
const SAND_SHADER := preload("res://world/shaders/beach_sand.gdshader")
const SEA_SHADER := preload("res://world/shaders/med_sea.gdshader")

const WOOD_COLOR := Color("#9c6b3f")
const PLASTER := Color("#dccfb8")  # under a barri, as the city round it (view/pale_city.gd)
const DIPS: Array[String] = ["bad_sota_", "bad_escales_", "metro_pit_"]  # ground under the streets
const PENNANT_SIZE := Vector3(0.42, 0.48, 0.04)
const CHIMNEY_SIZE := Vector3(0.95, 1.1, 0.75)
const CLOCK_HAND_H := Vector3(0.06, 0.34, 0.04)
const CLOCK_HAND_M := Vector3(0.28, 0.06, 0.04)
const CLOCK_DIAL_POS := Vector3(0.0, 0.0, 1.40)
const CLOCK_H1_POS := Vector3(0.0, 0.14, 1.46)
const CLOCK_H2_POS := Vector3(0.12, 0.0, 1.46)
const RAIL_LEGS := "RailPosts"  # a name the audit knows
const RAIL_POSTS := 1.5  # m from post to post, about


## Returns a stylized Material for `s` in the barri's `style` (cached by
## kind where shared).
static func material_for(
	cache: Dictionary[String, Material], s: Solid, style: BarriStyle = null
) -> Material:
	if style == null:
		style = BarriStyle.new()
	var kid := s.kind.id
	if kid == "ground" and (s.id.begins_with("beach_sand") or s.id.begins_with("sea_water")):
		var bkey := "beach_sand" if s.id.begins_with("beach_sand") else "sea_water"
		if not cache.has(bkey):
			if bkey == "sea_water":
				var sm := ShaderMaterial.new()
				sm.shader = SEA_SHADER
				if s.id.begins_with(ForestFurniture.POND):
					sm.set_shader_parameter("pool_color", ForestFurniture.POND_GREEN)
				cache[bkey] = sm
			else:
				var bm := ShaderMaterial.new()
				bm.shader = SAND_SHADER
				cache[bkey] = bm
		return cache[bkey]
	if kid == "building":
		return style.facade_material(cache, absi(s.id.hash()))
	var pole := StreetFurniture.pole_material(cache, s, style)
	if pole != null:
		return pole
	if cache.has(kid):
		return cache[kid]
	var mat: Material
	match kid:
		"ground", "deck", "sidewalk":
			mat = style.ground_material(kid == "sidewalk")
		"road":
			var sm := ShaderMaterial.new()
			sm.shader = ROAD_SHADER
			sm.set_shader_parameter("grime", style.grime if style != null else 0.5)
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
static func dress_solid(
	node: Node3D,
	s: Solid,
	cache: Dictionary[String, Material],
	style: BarriStyle = null,
	meshes: Dictionary[String, Mesh] = {}
) -> void:
	if style == null:
		style = BarriStyle.new()
	if s.id.begins_with(BeachDressing.VOLLEY):
		if s.kind.id == "lamppost":
			BeachDressing.dress_post(node, s, cache)
		return
	match s.kind.id:
		"building":
			if style == null or style.houses == null:
				_dress_building(node, s, cache)
			elif style.street_art > 0.0:
				WallArt.add(node, s, style, cache)
		"ground":
			if s.id == MarketFurniture.FLOOR:
				MarketFurniture.dress_floor(node, s, cache)
		"tree":
			if BarriTrees.kind_of(s, style) == "oak":
				BarriTrees.oak(node, s, cache, meshes)
			elif BarriTrees.kind_of(s, style) == "cherry":
				var bloom := Seasons.leaf(style.season, s.id, BarriTrees.BLOSSOM)
				BarriTrees.oak(node, s, cache, meshes, bloom)
			elif StreetFurniture.is_sculpted_tree(s, style):
				StreetFurniture.dress(node, s, style, cache)
			else:
				BarriTrees.palm(node, s, cache, meshes)
		"lamppost":
			StreetFurniture.dress(node, s, style, cache)
			if style != null:
				StreetBills.on_post(node, s, style, cache)
		"bench":
			if s.id.begins_with("trencadis_bench"):
				_dress_bench(node, s, cache)
				BarcelonaLandmarks.dress_trencadis_bench(node, s, cache)
		"handrail":
			_dress_rail(node, s, cache[s.kind.id])
		"kiosk", "cafe_table":
			if s.id == "vila_clock_kiosk":
				_dress_clock_tower(node, s, cache)
			else:
				PlazaFurniture.dress(node, s, style, cache)
		"fountain":
			BarcelonaLandmarks.dress_fountain(node, s, cache, SEA_SHADER)
		"deck":
			if s.id == MarketFurniture.ROOF:
				MarketFurniture.dress_roof(node, s, cache)
			elif s.id == SeafrontTown.BRIDGE:
				SeafrontTown.dress_bridge(node, s, cache)
			else:
				GuellFurniture.dress_deck(node, s, cache)
		"garland":
			_dress_garland(node, s, cache)
		"carousel", "candy_cart":
			FairFurniture.dress(node, s, cache)
		"fur-goneta":
			Furgoneta.dress(node, s)
		"bike_dock":
			BikeDocks.dress(node, s, style)
		"trail_post":
			ForestFurniture.dress_post(node, s, cache)
		"pool_deck":
			PoolClub.dress(node, s, cache)
		"dog_sign":
			DogBeach.dress(node, s, cache)
		"potted_palm":
			PortBadalona.dress(node, s, cache, meshes)
		"terrace_box", "arch_post", "leapfrog":
			RamblaFurniture.dress(node, s, cache)
		"hoop", "metro_sign", "park_clock", "park_pond":
			TownSquares.dress(node, s, cache)
		"parasol", "beach_shower":
			CoastFurniture.dress(node, s, cache)


## Adds a warm wooden diorama tabletop plinth underneath the layout's bounds,
## `drop` lower where a river runs under the streets.
static func add_diorama_plinth(root: Node3D, layout: Layout, b: Rect2, drop := 0.0) -> void:
	var thick := 1.4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = PLASTER
	mat.roughness = 0.85
	var y := layout.ground_y - thick * 0.5 - 0.12 - drop
	var whole: Array[Rect2] = [b]
	for dip in dips(layout):
		whole = Paving.without(whole, dip)
	for piece in whole:
		var plinth := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(piece.size.x, thick, piece.size.y)
		plinth.mesh = box
		plinth.material_override = mat
		plinth.position = Vector3(piece.get_center().x, y, piece.get_center().y)
		plinth.name = "Plinth"
		root.add_child(plinth)


## Where the ground goes down under the streets: the underpasses.
static func dips(layout: Layout) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in layout.solids:
		if DIPS.any(s.id.begins_with):
			out.append(GroundMesh.rect_of(s))
	return out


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


## A handrail's posts, each on its plate: it once floated.
static func _dress_rail(node: Node3D, s: Solid, mat: Material) -> void:
	var t := ToyMesh.new()
	var tall := s.kind.height - s.half.y
	var spans := maxi(1, roundi(s.half.x * 2.0 / RAIL_POSTS))
	for k in spans + 1:
		var x := lerpf(-s.half.x + 0.04, s.half.x - 0.04, k / float(spans))
		t.cylinder(mat, 0.025, 0.025, tall, Vector3(x, -tall * 0.5, 0.0), 8)
		t.cylinder(mat, 0.07, 0.07, 0.02, Vector3(x, 0.01 - tall, 0.0), 10)
	var mi := MeshInstance3D.new()
	mi.name = RAIL_LEGS
	mi.mesh = t.mesh()
	node.add_child(mi)


static func _dress_bench(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var wood := _std(cache, "_wood", WOOD_COLOR, 0.72)
	var back := MeshInstance3D.new()
	var bbox := BoxMesh.new()
	bbox.size = Vector3(s.half.x * 2.0, 0.42, 0.08)
	back.mesh = bbox
	back.material_override = wood
	back.position = Vector3(0.0, s.half.y + 0.16, -s.half.z + 0.06)
	node.add_child(back)


static func _dress_garland(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	if s.variant == StringLights.VARIANT:
		StringLights.dress(node, s, cache)
		return
	var colors: Array[Color] = [
		Color("#ffb020"),
		Color("#e5484d"),
		Color("#1fc9b7"),
		Color("#f5ead6"),
	]
	var set_of := "_pennant"
	if s.id.begins_with("dimoni_flags"):  # the fiesta's own (docs/specs/badalona.md)
		colors = [Color("#d1241a"), Color("#1f1a1a"), Color("#f5c742")]
		set_of = "_pennant_dimoni"
	var span := s.half.x * 1.8
	for k in 7:
		var flag := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = PENNANT_SIZE
		flag.mesh = pr
		var ci := k % colors.size()
		flag.material_override = _std(cache, "%s_%d" % [set_of, ci], colors[ci], 0.75)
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
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mi: GeometryInstance3D = n
		var mat := mi.material_override
		if (
			mat == null
			and str(mi.get_parent().get_meta(GreyboxBuilder.META, "")) in ["rav_hotel", "pob_torre"]
		):
			mat = RoundHotel.skin_of(mi as MeshInstance3D)
		if mat == null:
			continue
		var iid := mat.get_instance_id()
		if seen.has(iid):
			continue
		seen[iid] = true
		if mat is ShaderMaterial:
			var sm: ShaderMaterial = mat
			if sm.shader in [FACADE_SHADER, RoundHotel.SHADER, MarketFurniture.SHADER]:
				sm.set_shader_parameter("evening", ev)
		elif mat is StandardMaterial3D:
			var std: StandardMaterial3D = mat
			if std.emission_enabled:
				std.emission_energy_multiplier = lerpf(0.7, 3.2, ev)


static func _dress_building(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	# Warm limestone cornice eaves tucked just below the terracotta roof
	var cornice := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(s.half.x * 2.0 + 0.44, 0.30, s.half.z * 2.0 + 0.44)
	cornice.mesh = cbox
	cornice.material_override = _std(cache, "_cornice", Color("#e5d7be"), 0.85)
	cornice.position = Vector3(0.0, s.half.y - 0.24, 0.0)
	node.add_child(cornice)
	# Subtle rooftop terracotta chimney stack
	var h: int = absi(s.id.hash())
	var chim := MeshInstance3D.new()
	var chb := BoxMesh.new()
	chb.size = CHIMNEY_SIZE
	chim.mesh = chb
	chim.material_override = _std(cache, "_chimney", Color("#b86b4a"), 0.85)
	var ox := (float(h % 5) - 2.0) * minf(s.half.x * 0.28, 2.2)
	var oz := (float((h >> 3) % 5) - 2.0) * minf(s.half.z * 0.28, 2.2)
	chim.position = Vector3(ox, s.half.y + 0.52, oz)
	chim.visibility_range_end = 140.0
	node.add_child(chim)


## Vila de Gràcia's iconic 1864 Torre del Rellotge (octagonal clock tower).
static func _dress_clock_tower(node: Node3D, s: Solid, cache: Dictionary[String, Material]) -> void:
	var stone := _std(cache, "_tower_stone", Color("#d9ccb4"), 0.82)
	var trim := _std(cache, "_tower_trim", Color("#b8a88d"), 0.85)
	var iron := _std(cache, "_tower_iron", Color("#2a3136"), 0.45)
	var face_mat := _std(cache, "_clock_face", Color("#fff9ec"), 0.3, Color("#ffe8b8"))
	var bell_mat := _std(cache, "_tower_bell", Color("#b88a3a"), 0.4)
	# Octagonal limestone shaft proportioned for both street view and overview
	var shaft := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 1.25
	sc.bottom_radius = 1.55
	sc.height = 8.2
	sc.radial_segments = 8
	shaft.mesh = sc
	shaft.material_override = stone
	shaft.position = Vector3(0.0, s.half.y + 4.0, 0.0)
	node.add_child(shaft)
	# Cornice rings
	for ry: float in [s.half.y + 5.0, s.half.y + 8.0]:
		var ring := MeshInstance3D.new()
		var rc := CylinderMesh.new()
		rc.top_radius = 1.52
		rc.bottom_radius = 1.52
		rc.height = 0.32
		rc.radial_segments = 8
		ring.mesh = rc
		ring.material_override = trim
		ring.position = Vector3(0.0, ry, 0.0)
		node.add_child(ring)
	# Four illuminated clock faces (N/S/E/W)
	var face_y := s.half.y + 6.5
	for k in 4:
		var ang := float(k) * PI * 0.5
		var pivot := Node3D.new()
		pivot.position = Vector3(0.0, face_y, 0.0)
		pivot.rotation.y = ang
		var dial := MeshInstance3D.new()
		var dc := CylinderMesh.new()
		dc.top_radius = 0.72
		dc.bottom_radius = 0.72
		dc.height = 0.08
		dc.radial_segments = 12
		dial.mesh = dc
		dial.material_override = face_mat
		dial.position = CLOCK_DIAL_POS
		dial.rotation.x = PI * 0.5
		pivot.add_child(dial)
		var h1 := MeshInstance3D.new()
		var b1 := BoxMesh.new()
		b1.size = CLOCK_HAND_H
		h1.mesh = b1
		h1.material_override = iron
		h1.position = CLOCK_H1_POS
		pivot.add_child(h1)
		var h2 := MeshInstance3D.new()
		var b2 := BoxMesh.new()
		b2.size = CLOCK_HAND_M
		h2.mesh = b2
		h2.material_override = iron
		h2.position = CLOCK_H2_POS
		pivot.add_child(h2)
		node.add_child(pivot)
	# Wrought-iron belfry dome + hanging bronze bell
	var belfry := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.25
	bc.bottom_radius = 1.15
	bc.height = 2.4
	bc.radial_segments = 8
	belfry.mesh = bc
	belfry.material_override = iron
	belfry.position = Vector3(0.0, s.half.y + 9.3, 0.0)
	node.add_child(belfry)
	var bell := MeshInstance3D.new()
	var blc := CylinderMesh.new()
	blc.top_radius = 0.28
	blc.bottom_radius = 0.55
	blc.height = 0.75
	blc.radial_segments = 8
	bell.mesh = blc
	bell.material_override = bell_mat
	bell.position = Vector3(0.0, s.half.y + 8.5, 0.0)
	node.add_child(bell)
