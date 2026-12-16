extends TestCase
## Millie wears her red collar with its yellow tag (docs/SERIES.md); a
## second player's dog wears that player's colour, as their leash does.


func test_millie_wears_red_with_a_yellow_tag_and_the_second_dog_its_players_colour() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 2, lay)
	var v := CapsuleView.new()
	v.bind(w)
	check_eq(_colour(v._dogs[0], "Collar"), Color("#b82924"), "Millie's collar is her red")
	check_eq(_colour(v._dogs[0], "Tag"), DogCollar.TAG, "with the yellow tag")
	check_eq(_colour(v._dogs[1], "Collar"), DogCollar.SECOND, "the second dog's in its colour")
	check_eq(_colour(v._dogs[1], "Tag"), DogCollar.TAG, "and the same tag")
	check_eq(DogCollar.SECOND, RopeView.COLORS[1], "the second collar matches its leash")
	v.cycle_breed()
	check_eq(_colour(v._dogs[0], "Collar"), DogCollar.MILLIE, "a breed change keeps it red")
	var tag: MeshInstance3D = v._dogs[0].find_child("Tag", true, false)
	var disc: CylinderMesh = tag.mesh
	var p := tag.position
	# The body is a capsule along z at the collar's height; the head a ball.
	var r := CapsuleView.DOG_RADIUS
	var cap_end := Vector3(0.0, r + 0.14, -(CapsuleView.DOG_LENGTH * 0.5 - r))
	check(p.distance_to(cap_end) > r + disc.top_radius, "the tag hangs outside the body")
	check(p.distance_to(Vector3(0.0, 0.52, -0.38)) > r * 0.85 + disc.top_radius, "and the head")
	check(p.z < cap_end.z - r * 0.5, "in front of the chest, where it can be seen")
	v.free()


static func _colour(dog: Node3D, part: String) -> Color:
	var m: MeshInstance3D = dog.find_child(part, true, false)
	if m == null:
		return Color.TRANSPARENT
	var mat: StandardMaterial3D = m.material_override
	return mat.albedo_color
