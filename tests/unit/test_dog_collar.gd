extends TestCase
## The collar and the leash stay on the outside of a dog (docs/specs/dog-body.md,
## The collar): Millie's sank into her shoulders when she looked up.

const DEEP := 0.01  # m, as far as fur gives
const SHAGGIER := 0.006  # m more for each of `shaggy`


func _deepest(dog: DogBody, neck: Transform3D) -> float:
	var most := -1.0
	for i in 24:
		most = maxf(most, dog.collar.back.into(neck * dog.collar.rim(TAU * i / 24.0)))
	return most


func test_no_collar_sinks_into_its_dog_however_she_looks() -> void:
	for id: String in CapsuleView.BREED_ORDER:
		var dog := DogBody.new()
		dog.build(id)
		var worst := -1.0
		var where := Vector2.ZERO
		var highest := 0.0
		for pitch in range(-14, 11):
			# nose to the ground she looks no farther round than this
			var most_yaw := 7 if pitch > -8 else 2
			for yaw in range(-most_yaw, most_yaw + 1):
				var turned := Basis.from_euler(Vector3(pitch * 0.1, yaw * 0.1, 0.0))
				var neck := Transform3D(turned, dog.neck.position)
				dog.collar.settle(neck, 1.0)
				var deep := _deepest(dog, neck)
				highest = maxf(highest, dog.collar._lies.z)
				if deep > worst:
					worst = deep
					where = Vector2(pitch, yaw) * 0.1
		var shaggy: float = DogBreeds.breed(id).get("shaggy", 0.0)
		check(
			worst < DEEP + SHAGGIER * shaggy,
			"%s: %.3f m in at %s (up %.3f)" % [id, worst, where, highest]
		)
		dog.free()


func test_the_leash_leaves_from_the_side_it_pulls_to_and_lies_on_her() -> void:
	for id: String in CapsuleView.BREED_ORDER:
		var dog := DogBody.new()
		dog.build(id)
		for way: float in [0.0, 1.3, 2.4, 3.6, 5.0]:
			var middle := dog.neck_at()
			var to := middle + Vector3(sin(way), 0.0, cos(way)) * 1.5
			for _k in 40:
				dog.clip_leash(to)
				dog.tick(1.0 / 60.0)
			var at := dog.clip_leash(to)
			var off := (at - middle) * Vector3(1.0, 0.0, 1.0)
			check(off.normalized().dot((to - middle).normalized()) > 0.85, "%s: %s" % [id, off])
			var line := PackedVector3Array()
			for k in 30:
				line.append(at.lerp(Vector3(0.0, 0.2, 0.9), k / 29.0))
			dog.wear_leash(line, 0.018)
			var inside := (dog.trunk.get_parent() as Node3D).transform * dog.trunk.transform
			for p in line:
				check(
					dog.collar.back.into(inside.affine_inverse() * p) < 0.0, "%s: through her" % id
				)
		dog.free()


## A slack leash folded in zigzags; what touches nothing lies in curves.
func test_a_slack_leash_lies_in_curves_and_stays_round_what_it_touches() -> void:
	var line := PackedVector3Array()
	var touch := PackedInt32Array()
	for i in 12:
		line.append(Vector3(i * 0.1, 0.0, 0.1 * (i % 2)))
		touch.append(4 if i == 9 else -1)
	var was := line.duplicate()
	RopeView.ease_free(line, touch)
	check_eq(line[0], was[0], "the ends stay")
	check_eq(line[11], was[11], "both of them")
	check_eq(line[9], was[9], "and where it is round something")
	for i in range(2, 7):
		check(absf(line[i].z - line[i + 1].z) < 0.035, "no more zigzag at %d" % i)
