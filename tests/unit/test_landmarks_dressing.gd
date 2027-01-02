extends TestCase
## Sculpted Barcelona landmark dressing: Plaça Reial fountain, Sagrada Família
## basilica spires, and Park Güell Trencadis mosaic benches.


func test_sculpted_fountain_spires_and_trencadis_benches() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var built := GreyboxBuilder.build(lay)
	var fountain_children := 0
	for c in built.get_children():
		if c.has_meta(GreyboxBuilder.META) and c.get_meta(GreyboxBuilder.META) == "reial_fountain":
			fountain_children = c.get_child_count()
	check(
		fountain_children >= 5, "Plaça Reial fountain: basin solid, water, stem, bowl and collider"
	)
	built.free()
	var cache: Dictionary[String, Material] = {}
	var bench := Solid.new()
	bench.id = "trencadis_bench_1"
	bench.half = Vector3(0.9, 0.42, 0.3)
	var tnode := Node3D.new()
	BarcelonaLandmarks.dress_trencadis_bench(tnode, bench, cache)
	check(tnode.get_child_count() >= 4, "Trencadis bench dressed with mosaic tiles")
	tnode.free()


## The basilica stands in three parcels, each a sculpted part that stays
## inside its own ground where a body walks (world/layout_audit.gd), and its
## towers stand far over the roofs round them.
func test_the_basilica_is_three_sculpted_parts() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/sagrada_familia.json", DataReader.new())
	var cache: Dictionary[String, Material] = {}
	var tops: Array[float] = []
	for id: String in ["basilica_temple", "basilica_apse", "basilica_nave"]:
		var s := lay.solid(id)
		check(s != null, "%s stands in the barri" % id)
		if s == null:
			return
		var box := Basilica.mesh(s, cache).get_aabb()
		tops.append(s.center.y + box.end.y)
	check(tops[0] > 70.0, "the tallest tower over the crossing (%.0f m)" % tops[0])
	check(tops[0] > tops[1] and tops[0] > tops[2], "over the apse and the nave")


## Every side a walk passes has its windows: three of the cathedral's four once
## were bare slabs, and the cloister's panes sat behind its own wall.
func test_the_cathedral_is_finished_all_round() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gotic.json", DataReader.new())
	var cache: Dictionary[String, Material] = {}
	var church := lay.solid(GoticTown.CHURCH)
	var seen: Dictionary[Vector3, int] = {}
	var built := GoticTown.mesh(church, cache)
	for k in GoticTown.LEADED.size():
		for n in _facing(built, cache["_got_pane%d" % k]):
			seen[n] = seen.get(n, 0) + 1
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var corners: int = seen.get(way, 0)
		check(corners >= 20, "stained glass looks out toward %s" % way)
	var cloister := lay.solid(GoticTown.CLOISTER)
	var out := 0.0
	var mesh := GoticTown.mesh(cloister, cache)
	for i in mesh.get_surface_count():
		if mesh.surface_get_material(i) == cache["_got_hole"]:
			var verts: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in verts:
				out = maxf(out, v.z)
	check(out > cloister.half.z - GoticTown.SILL, "the cloister's windows are in front of its wall")


## The straight-on ways the faces of `mat` look, one for each corner.
func _facing(mesh: ArrayMesh, mat: Material) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for i in mesh.get_surface_count():
		if mat != null and mesh.surface_get_material(i) == mat:
			var norms: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_NORMAL]
			for n in norms:
				if n.dot(n.round()) > 0.999:  # a mesh keeps its normals roughly
					out.append(n.round() + Vector3.ZERO)
	return out
