extends TestCase
## Windows and doors of the buildings that are only themselves
## (docs/specs/barri-style.md, Houses): glass and leaves, never a dark hole.

const SCULPTED: Array[Array] = [
	["barceloneta", "barc_palau_mar"],
	["barceloneta", "barc_rellotge"],
	["barceloneta", "barc_torre_mar"],
	["barceloneta", "barc_mercat"],
	["raval", "rav_hosp_e"],
	["raval", "rav_hosp_sw"],
	["badalona", "bad_works"],
	["sitges", "sitges_porch_w"],
	["sagrada_familia", "basilica_temple"],
	["sagrada_familia", "basilica_nave"],
	["park_guell", "guell_house_w"],
	["park_guell", "guell_house_e"],
	["park_guell", "guell_casa_gaudi"],
	["park_guell", "guell_casa_trias"],
]


func test_every_sculpted_building_has_glass_and_a_door() -> void:
	var lays: Dictionary[String, Layout] = {}
	for one in SCULPTED:
		var barri: String = one[0]
		var id: String = one[1]
		if not lays.has(barri):
			lays[barri] = LayoutFiles.load_layout(
				"res://data/layouts/%s.json" % barri, DataReader.new()
			)
		var s := lays[barri].solid(id)
		check(s != null, "%s stands in %s" % [id, barri])
		if s == null:
			continue
		var cache: Dictionary[String, Material] = {}
		var mesh := _sculpt(s, cache)
		check(_corners(mesh, cache, "_open_glass") > 0, "%s has windows" % id)
		check(_corners(mesh, cache, "_open_handle") > 0, "%s has a door to open" % id)


## The facade shader fits a church's rows of windows under its eaves, so the
## mesh has to say how high the wall is.
func test_a_landmark_says_how_high_its_wall_is() -> void:
	var said := 0
	for barri: String in ["barceloneta", "poblenou"]:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % barri, DataReader.new())
		var style := BarriStyle.load_id(barri, DataReader.new())
		for id: String in style.houses.landmarks:
			var s := lay.solid(id)
			if s == null or PortTown.is_part(id):
				continue
			var most := 0.0
			var mesh := HouseMesh.build(s, style)
			for i in mesh.get_surface_count():
				var codes: PackedVector2Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV2]
				for c in codes:
					most = maxf(most, floorf(c.x / 256.0) * 0.25)
			check(most > 3.0, "%s gives its wall's height (%.2f m)" % [id, most])
			check(most < s.half.y * 2.0 + 8.0, "%s: no higher than it stands" % id)
			said += 1
	check(said >= 5, "churches and works looked at (%d)" % said)


func _sculpt(s: Solid, cache: Dictionary[String, Material]) -> ArrayMesh:
	if PortTown.is_part(s.id):
		return PortTown.mesh(s, cache)
	if RavalTown.is_part(s.id):
		return RavalTown.mesh(s, cache)
	if SeafrontTown.is_part(s.id):
		return SeafrontTown.mesh(s, cache)
	if SitgesTown.is_part(s.id):
		return SitgesTown.mesh(s, cache)
	return Basilica.mesh(s, cache) if Basilica.is_part(s.id) else GuellLodges.mesh(s, cache)


func _corners(mesh: ArrayMesh, cache: Dictionary[String, Material], key: String) -> int:
	var mat: Material = cache[key] if cache.has(key) else null
	var n := 0
	for i in mesh.get_surface_count():
		if mat != null and mesh.surface_get_material(i) == mat:
			n += mesh.surface_get_array_len(i)
	return n
