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
		var dog := DogBody.new()
		dog.build(id)
		var parts := dog.sculpt.pieces["Head"].surface_get_arrays(0)
		var eye := dog.eyes[1].position
		var ball: SphereMesh = (dog.eyes[1].get_node("Ball") as MeshInstance3D).mesh
		var near := INF
		for tip in _tips(parts):
			near = minf(near, Vector3(absf(tip.x), tip.y, tip.z).distance_to(eye))
		check(near < 1.0, "%s has fur on her head" % id)
		check(near > ball.radius, "%s: hair %.3f m from an eye's middle" % [id, near])
		dog.free()


## Halfway along and at the end of every hair of a skin's points, as fur.gdshader lays it.
static func _tips(parts: Array) -> PackedVector3Array:
	var points: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = parts[Mesh.ARRAY_NORMAL]
	var combs: PackedFloat32Array = parts[Mesh.ARRAY_TANGENT]
	var tall: PackedVector2Array = parts[Mesh.ARRAY_TEX_UV2]
	var out := PackedVector3Array()
	for i in points.size():
		if tall[i].y > 0.0:
			var comb := Vector3(combs[i * 4], combs[i * 4 + 1], combs[i * 4 + 2])
			var lie := comb - normals[i] * comb.dot(normals[i])
			for u: float in [0.5, 1.0]:
				var way := normals[i] * u * 0.72 + lie * u * sqrt(u) * 0.95
				out.append(points[i] + way * tall[i].y)
	return out


## Nor may it poke through her collar.
func test_the_collar_lies_over_the_fur() -> void:
	for id: String in CapsuleView.BREED_ORDER:
		var dog := DogBody.new()
		dog.build(id, Color.TRANSPARENT)
		var collar := dog.collar
		var lies := collar._lie(Vector3.ZERO).affine_inverse()
		var over := 0
		var under := 0
		for p in dog.sculpt.throat:
			var at := lies * p
			if absf(at.y) < DogCollar.TALL * 0.5 and at.z < collar.radius * 0.5:
				under += 1
				over += int(Vector2(at.x, at.z).length() > collar.radius)
		check(under > 10, "%s: there is a neck in it" % id)
		check(over <= under * 0.03, "%s: %d of %d tips outside it" % [id, over, under])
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


func test_dark_dogs_get_lift_and_rim_light() -> void:
	for id: String in ["mutt", "bulldog"]:
		var sculpt := DogSculpt.of(id)
		var mat := sculpt.paints["Body"] as ShaderMaterial
		check(mat != null, "%s has a fur shader" % id)
		var rim: float = mat.get_shader_parameter("rim")
		var lift: float = mat.get_shader_parameter("lift")
		check(rim >= 0.5, "%s gets a shade/night rim light (%.2f)" % [id, rim])
		check(lift > 0.2, "%s gets a dark-coat lift (%.2f)" % [id, lift])
	for id: String in ["bichon", "chihuahua"]:
		var sculpt := DogSculpt.of(id)
		var mat := sculpt.paints["Body"] as ShaderMaterial
		var rim: float = mat.get_shader_parameter("rim")
		var lift: float = mat.get_shader_parameter("lift")
		check_eq(rim, 0.0, "%s needs no dark-coat rim" % id)
		check_eq(lift, 0.0, "%s needs no dark-coat lift" % id)


func test_trouble_never_recolors_the_human_top() -> void:
	_street(
		func(w: SimWorld, v: CapsuleView) -> void:
			var human := v._humans[0]
			var start := human.jacket
			for tug_state: TugSim.Conv in [TugSim.Conv.WARN, TugSim.Conv.YANK]:
				w.tugs[0].state = tug_state
				v.before_step()
				v.draw(1.0)
				check_eq(human.jacket, start, "tug %d keeps top color" % tug_state)
			w.tugs[0].state = TugSim.Conv.CALM
			for ap_state: HumanAutopilot.State in [
				HumanAutopilot.State.STUMBLE, HumanAutopilot.State.FALLEN
			]:
				w.autopilots[0].state = ap_state
				v.before_step()
				v.draw(1.0)
				check_eq(human.jacket, start, "autopilot %d keeps top color" % ap_state)
	)


func test_human_moods_separate_in_silhouette() -> void:
	var settled := func(mood: HumanBody.Mood) -> HumanBody:
		var body := HumanBody.new()
		body.build(HumanLook.usual(0), 0)
		body.mood = mood
		for _t in 90:
			body.tick(1.0 / 60.0)
		return body
	var walk: HumanBody = settled.call(HumanBody.Mood.WALK)
	var signal_body: HumanBody = settled.call(HumanBody.Mood.SIGNAL)
	var selfie: HumanBody = settled.call(HumanBody.Mood.SELFIE)
	var warn: HumanBody = settled.call(HumanBody.Mood.WARN)
	var yank: HumanBody = settled.call(HumanBody.Mood.YANK)
	var scold: HumanBody = settled.call(HumanBody.Mood.SCOLD)
	check(signal_body.phone.position.y > walk.phone.position.y + 0.5, "SIGNAL reaches high")
	check(selfie.phone.position.y > walk.phone.position.y + 0.4, "SELFIE holds phone high")
	check(warn.torso.rotation.x > walk.torso.rotation.x + 0.12, "WARN pulls back from WALK")
	check(yank.torso.rotation.x > warn.torso.rotation.x + 0.1, "YANK braces harder than WARN")
	check(yank.torso.position.y < walk.torso.position.y - 0.08, "YANK drops hips into a brace")
	check(scold.torso.rotation.x < walk.torso.rotation.x - 0.18, "SCOLD leans forward")
	for body: HumanBody in [walk, signal_body, selfie, warn, yank, scold]:
		body.free()
