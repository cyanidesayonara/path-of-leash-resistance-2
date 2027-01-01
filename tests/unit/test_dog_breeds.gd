extends TestCase
## The dogs you can be (DogBreeds; B key, --dog=): PoLR 1's seven, a corgi
## and a bichon. Looks only, zero sim changes.


func test_polr1s_seven_are_here_by_name() -> void:
	var names: Array[String] = []
	for id in DogBreeds.ORDER:
		names.append(DogBreeds.title(id))
	check_eq(DogBreeds.ORDER.size(), DogBreeds.BREEDS.size(), "every dog can be picked")
	for who: String in ["Millie", "Pipa", "Mochi", "Bruna", "Tito", "Perla", "Duna", "Pep", "Lola"]:
		check(names.has(who), "%s is here" % who)


func test_a_walking_dog_can_become_any_other() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var v := CapsuleView.new()
	v.bind(SimWorld.new(1, 2, lay))
	check_eq(v.breed_name, "mutt", "starts as Millie")
	var mutt := v._dogs[0].trunk.position.y
	check_eq(v.set_breed("corgi"), "corgi", "now Pep")
	check(v._dogs[0].trunk.position.y < mutt * 0.85, "a corgi rides low")
	v.set_breed("gos", 1)
	check_eq(v.breed_names[0], "corgi", "the first dog stays when the second changes")
	check_eq(v.breed_names[1], "gos", "and the second is Bruna")
	check_eq(v.set_breed("wolf"), "mutt", "a dog nobody knows is Millie")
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
		var hoop: Node3D = v._dogs[0].collar.find_child("Collar", true, false)
		var at := Transform3D.IDENTITY
		var n: Node3D = hoop
		while n != v:
			at = n.transform * at
			n = n.get_parent()
		var off := at.affine_inverse() * r._ctl[0]
		var out := Vector2(off.x, off.z).length() / v._dogs[0].collar.radius
		check(absf(off.y) < 0.02, "%s: the leash is at her collar's height" % id)
		check(out > 0.99 and out < 1.6, "%s: and clipped to the outside of it (%.2f)" % [id, out])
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


## Eight of them stared: only Millie had lids.
func test_every_dog_can_shut_its_eyes() -> void:
	for id in DogBreeds.ORDER:
		var d := DogBody.new()
		d.build(id)
		check_eq(d.eyes.size(), 2, "%s has two eyes" % id)
		var eye := d.eyes[1]
		if id != "mutt":
			var lids := eye.find_children("Lid*", "MeshInstance3D", true, false)
			check_eq(lids.size(), 2, "%s: an upper and a lower lid" % id)
			var lid := (lids[0] as Node3D).get_parent_node_3d()
			eye.look(Vector2.ZERO, 1.0)
			var open := lid.rotation.x
			eye.look(Vector2.ZERO, 0.0)
			check(open - lid.rotation.x > 0.8, "%s: it comes down" % id)
		d.free()
