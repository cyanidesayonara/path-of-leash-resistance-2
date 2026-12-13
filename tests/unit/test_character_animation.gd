extends TestCase
## Animated character gaits (backlog 36 procedural pass): dog four-leg trot and
## ear bounce, plus human walking stride and arm swing.


func test_dog_and_human_limbs_animate_when_moving() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/test_street.json", DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var v := CapsuleView.new()
	v.bind(w)
	check_eq(v._dog_legs[0].size(), 4, "dog has four pivoted legs")
	check_eq(v._dog_ears[0].size(), 2, "dog has two animated ears")
	check_eq(v._human_legs[0].size(), 2, "human has two pivoted legs")
	check_eq(v._human_arms[0].size(), 2, "human has two pivoted arms")
	# Step while dog runs east and human walks along route
	var dog_swung := false
	var human_swung := false
	for _t in 25:
		v.before_step()
		w.step([InputFrame.make(Vector2(1.0, 0.0), InputFrame.Act.SPRINT)])
		v.draw(1.0)
		var dleg: Node3D = v._dog_legs[0][0]
		var hleg: Node3D = v._human_legs[0][0]
		if absf(dleg.rotation.x) > 0.1:
			dog_swung = true
		if absf(hleg.rotation.x) > 0.05:
			human_swung = true
	check(dog_swung, "dog legs swing while running")
	check(human_swung, "human legs swing while walking")
	v.free()
