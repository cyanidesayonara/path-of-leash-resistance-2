extends TestCase
## The dogs you can be (DogBreeds; B key, --dog=): PoLR 1's seven, a corgi
## and a bichon. Looks only, zero sim changes.


func test_polr1s_seven_are_here_by_name() -> void:
	var names: Array[String] = []
	for id in DogBreeds.ORDER:
		names.append(DogBreeds.title(id))
	check_eq(DogBreeds.ORDER.size(), DogBreeds.BREEDS.size(), "every dog can be picked")
	for who: String in ["Millie", "Pipa", "Mochi", "Bruna", "Tito", "Perla", "Duna"]:
		check(names.has(who), "%s is here" % who)


func test_breed_switcher_cycles_them_all() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	check_eq(v.breed_name, "mutt", "starts as Millie")
	for i in range(1, DogBreeds.ORDER.size()):
		check_eq(v.cycle_breed(), DogBreeds.ORDER[i], "B takes the next")
	check_eq(v.cycle_breed(), "mutt", "wraps back to Millie")
	var mutt := v._dogs[0].trunk.position.y
	v.set_breed("corgi")
	check(v._dogs[0].trunk.position.y < mutt * 0.85, "a corgi rides low")
	v.free()


func test_coop_dog_breeds_cycle_independently() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var w := SimWorld.new(1, 2, lay)
	var v := CapsuleView.new()
	v.bind(w)
	v.set_breed("mutt", 0)
	v.set_breed("bichon", 1)
	check_eq(v.cycle_breed(1), "mutt", "P2 cycles from bichon to Millie")
	check_eq(v.breed_names[0], "mutt", "P1 stays mutt when P2 cycles")
	check_eq(v.cycle_breed(0), "galgo", "P1 cycles independently to galgo")
	check_eq(v.breed_names[1], "mutt", "P2 stays Millie when P1 cycles")
	v.free()


## The rope was drawn to Millie's collar height whatever the dog.
func test_the_leash_ends_at_every_dogs_own_collar() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	for id in DogBreeds.ORDER:
		var w := SimWorld.new(1, 1, lay)
		var v := CapsuleView.new()
		v.bind(w)
		v.set_breed(id)
		var r := RopeView.new()
		r.bind(w, v)
		for _t in 40:
			v.before_step()
			r.before_step()
			w.step([InputFrame.make(Vector2(1.0, 0.0), 0)])
			v.draw(1.0)
			r.draw(1.0)
		var hoop: Node3D = v._dogs[0].neck.find_child("Collar", false, false)
		var at := Transform3D.IDENTITY
		var n: Node3D = hoop
		while n != v:
			at = n.transform * at
			n = n.get_parent()
		check(r._ctl[0].distance_to(at.origin) < 0.001, "%s: the leash is on her collar" % id)
		r.free()
		v.free()


## Mochi had a hole in her face: blunt ends were turned inside out.
func test_every_muzzle_faces_forward() -> void:
	for id in DogBreeds.ORDER:
		var arrays := DogShapes.head(DogBreeds.breed(id), DogBody.EYE_AT).surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tip := 0.0
		for p in points:
			tip = minf(tip, p.z)
		var wrong := 0
		for i in points.size():
			if points[i].z < tip + 0.002 and normals[i].z > 0.1:
				wrong += 1
		check_eq(wrong, 0, "%s: no skin inside out round her nose" % id)


## Fur was most of a walk's triangles, drawn again in every shadow cascade.
func test_fur_casts_no_shadow_and_thins_far_off() -> void:
	for id in DogBreeds.ORDER:
		var dog := DogBody.new()
		dog.build(id)
		var furry := 0
		for n in dog.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n
			if mi.mesh.has_meta("skin"):
				furry += 1
				var off := mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				check(off, "%s: %s's fur casts none" % [id, mi.name])
				check(mi.has_node("Shade"), "%s: %s's skin does" % [id, mi.name])
		check(furry > 8, "%s is furry" % id)
		dog.free()
	var skull := DogShapes.head(DogBreeds.breed("mutt"), DogBody.EYE_AT)
	var tag := RenderingServer.mesh_get_surface(skull.get_rid(), 0)
	if tag.has("lods"):  # a headless renderer keeps none
		var lods: Array = tag["lods"]
		check_eq(lods.size(), 3, "three lesser levels of a furry head")
