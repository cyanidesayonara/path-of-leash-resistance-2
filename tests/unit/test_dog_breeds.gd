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


## The sculptor works out her joints for itself (tools/sculpt/dog.py): moved in one place
## and not the other, her coat would tear.
func test_every_sculpt_has_the_joints_of_its_dog() -> void:
	for id in DogBreeds.ORDER:
		var b := DogBreeds.breed(id)
		var dog := DogBody.new()
		dog.build(id)
		var rest: Array[Vector3] = []
		for r in dog.sculpt._rests:
			rest.append(r.origin)
		var k: float = b["leg"]
		var long: float = b["length"]
		var far := Vector3(1.0, 1.0, long)
		check_near(rest[0].y, dog._trunk_y(), 0.001, "%s: her trunk" % id)
		var neck := rest[0] + DogBody.NECK_AT * far
		check(rest[1].distance_to(neck) < 0.001, "%s: her neck" % id)
		for i in 4:
			var at := 2 + i * 3 + maxi(0, i - 2)
			var front := i < 2
			var root := DogBody.SHOULDER if front else DogBody.HIP
			var hip := rest[0] + root * Vector3(-1.0 if i % 2 == 0 else 1.0, 1.0, long)
			check(rest[at].distance_to(hip) < 0.001, "%s: leg %d is where it hangs" % [id, i])
			var upper := (DogBody.UPPER if front else DogBody.THIGH) * k
			var lower := (DogBody.LOWER if front else DogBody.SHANK) * k
			check_near(rest[at].distance_to(rest[at + 1]), upper, 0.002, "%s: upper %d" % [id, i])
			check_near(
				rest[at + 1].distance_to(rest[at + 2]), lower, 0.002, "%s: lower %d" % [id, i]
			)
		var tail := rest[0] + DogBody.TAIL_AT * far
		check(rest[16].distance_to(tail) < 0.001, "%s: her tail" % id)
		var spans: Array = DogBody.TAILS[b["tail"]]
		for i in spans.size() - 1:
			var span: float = spans[i]
			check_near(rest[16 + i].distance_to(rest[17 + i]), span, 0.001, "%s: link %d" % [id, i])
		dog.free()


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
		check(furry > 4, "%s is furry" % id)
		dog.free()
	var skull := DogSculpt.of("mutt").pieces["Head"]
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
		var lid := (eye.find_child("Lid", true, false) as Node3D).get_parent_node_3d()
		eye.look(Vector2.ZERO, 1.0)
		var open := lid.rotation.x
		eye.look(Vector2.ZERO, 0.0)
		check(open - lid.rotation.x > 0.8, "%s: it comes down" % id)
		d.free()
