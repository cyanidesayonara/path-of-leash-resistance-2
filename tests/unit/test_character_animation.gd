extends TestCase
## Bodies posed by code (docs/specs/dog-body.md, docs/specs/human-body.md):
## feet on the ground, hands where the leash is, whatever they are up to.


func _street(tests: Callable) -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	tests.call(w, v)
	v.free()


func test_dog_and_human_walk_when_moving() -> void:
	_street(
		func(w: SimWorld, v: CapsuleView) -> void:
			var dog := v._dogs[0]
			var human := v._humans[0]
			var start := Vector2(dog.phase, human.phase)
			for _t in 25:
				v.before_step()
				w.step([InputFrame.make(Vector2(1.0, 0.0), InputFrame.Act.SPRINT)])
				v.draw(1.0)
			check(absf(dog.phase - start.x) > 0.01, "the dog's paws go round")
			check(absf(human.phase - start.y) > 0.01, "the human's feet go round")
	)


func test_the_rope_comes_out_of_the_reel() -> void:
	_street(
		func(w: SimWorld, v: CapsuleView) -> void:
			for t in 180:
				v.before_step()
				var way := Vector2(cos(t * 0.05), sin(t * 0.05))
				w.step([InputFrame.make(way, InputFrame.Act.SPRINT)])
				v.draw(1.0)
				var hand: Node3D = v._humans[0].arms[1][2]
				var at := v._humans[0].transform * (hand.transform * HumanBody.REEL_NOSE)
				check(
					at.distance_to(w.humans[0].hand()) < 0.001, "tick %d: the reel on the rope" % t
				)
	)


func test_every_mood_keeps_the_human_whole() -> void:
	for mood: HumanBody.Mood in HumanBody.Mood.values():
		var body := HumanBody.new()
		body.build(HumanLook.usual(mood % 2), mood % 2)
		body.mood = mood
		body.speed = 1.2
		for _t in 90:
			body.tick(1.0 / 60.0)
		for i in 2:
			var thigh: Node3D = body.legs[i][0]
			var shoe: Node3D = body.legs[i][2]
			var span := thigh.position.distance_to(shoe.position)
			check(span <= HumanBody.THIGH + HumanBody.SHANK + 0.001, "%d: a leg fits" % mood)
			check(shoe.position.y > 0.05, "%d: no foot in the ground" % mood)
			var hand: Node3D = body.arms[i][2]
			check(hand.position.is_finite(), "%d: hand %d is somewhere" % [mood, i])
		body.free()


func test_a_standing_dog_has_her_paws_on_the_ground() -> void:
	for id: String in CapsuleView.BREED_ORDER:
		var dog := DogBody.new()
		dog.build(id, Color.TRANSPARENT)
		for _t in 60:
			dog.tick(1.0 / 60.0, 0.0)
		check_eq(dog.ears.size(), 2, "%s has two ears" % id)
		check_eq(dog.legs.size(), 4, "%s has four legs" % id)
		for parts in dog.legs:
			var paw: Node3D = parts[parts.size() - 1]
			check_near(paw.position.y, DogBody.PAW_Y, 0.02, "%s: a paw is down" % id)
		dog.free()


## Santtu found shards in Millie's eyes: her brows, and tufts combed back
## into them.
func test_no_hair_in_an_eye() -> void:
	for id: String in CapsuleView.BREED_ORDER:
		var b := DogBreeds.breed(id)
		var mesh := DogShapes.head(b, DogBody.EYE_AT)
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var fur: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var near := INF
		for i in index:
			if colors[i].a < 0.99 and fur[i].y > 0.0:
				var p := points[i]
				near = minf(near, Vector3(absf(p.x), p.y, p.z).distance_to(DogBody.EYE_AT))
		check(near < 1.0, "%s has fur on her head" % id)
		check(near > DogBody.EYE_R, "%s: hair %.3f m from an eye's middle" % [id, near])


## Nor may it poke through her collar.
func test_the_collar_lies_over_the_fur() -> void:
	for id: String in CapsuleView.BREED_ORDER:
		var dog := DogBody.new()
		dog.build(id, Color.TRANSPARENT)
		var hoop: MeshInstance3D = dog.collar.find_child("Collar", true, false)
		var band: CylinderMesh = hoop.mesh
		var throat: MeshInstance3D = dog.neck.find_child("Throat", false, false)
		var lies := (hoop.get_parent() as Node3D).transform
		var points: PackedVector3Array = throat.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var most := 0.0
		for p in points:
			var at := lies.affine_inverse() * (throat.transform * p)
			if absf(at.y) < band.height * 0.5:
				most = maxf(most, Vector2(at.x, at.z).length())
		check(most < band.top_radius, "%s: fur to %.3f under the collar" % [id, most])
		dog.free()


## A stride starts and stops, and a head turns, without a jump in between.
func test_a_dog_stops_and_looks_round_without_a_jump() -> void:
	var dog := DogBody.new()
	dog.build("mutt")
	var last: Array[Vector3] = []
	for t in 240:
		dog.speed = 2.0 if t % 80 < 40 else 0.0
		dog.look_at_point = Vector3(-2.0, 0.5, 0.5) if t % 60 < 30 else Vector3.INF
		dog.tick(1.0 / 60.0)
		var now: Array[Vector3] = [dog.head_at(DogBody.MOUTH)]
		for leg in dog.legs:
			var paw: Node3D = leg.back()
			now.append(paw.position)
		for i in last.size():
			var went := now[i].distance_to(last[i])
			check(went < 0.09, "tick %d: part %d goes %.2f m in a frame" % [t, i, went])
		last = now
	dog.free()


func test_a_human_stops_and_sits_without_a_jump() -> void:
	var body := HumanBody.new()
	body.build(HumanLook.usual(0))
	var last: Array[Vector3] = []
	for t in 240:
		body.speed = 1.3 if t % 80 < 40 else 0.0
		body.seated = t % 80 > 60
		body.tick(1.0 / 60.0)
		var now: Array[Vector3] = [body.phone.position]
		for leg in body.legs:
			var shoe: Node3D = leg[2]
			now.append(shoe.position)
		for i in last.size():
			var went := now[i].distance_to(last[i])
			check(went < 0.09, "tick %d: part %d goes %.2f m in a frame" % [t, i, went])
		last = now
	body.free()
