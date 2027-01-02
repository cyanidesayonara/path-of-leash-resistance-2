extends TestCase
## Stone courses on houses with round corners (docs/specs/barri-style.md,
## Corners): they turn with the wall. They once ran on past it into the air.

const BARRIS: Array[String] = ["placa_del_sol", "eixample", "tarragona"]
const SLACK := 0.06  # m, a round course is made of straight pieces


func test_no_course_runs_past_a_round_corner() -> void:
	for barri in BARRIS:
		var lay := LayoutFiles.load_layout("res://data/layouts/%s.json" % barri, DataReader.new())
		var root := GreyboxBuilder.build(lay)
		var most := FacadeDetails.CORNICE[0].y + SLACK
		var seen := 0
		for s in lay.drawn():
			if s.kind.id != "building" or s.bend != null:
				continue
			var node := root.get_node_or_null(NodePath(s.id.validate_node_name()))
			var stones := (
				node.get_node_or_null("Mouldings") as MultiMeshInstance3D if node else null
			)
			if stones == null:
				continue
			for i in stones.multimesh.instance_count:
				var out := _past(s, MeshSpots.at(stones.multimesh, i))
				seen += 1
				if out > most:
					check(false, "%s %s: stone %.2f m off the wall" % [barri, s.id, out])
					break
		check(seen > 20, "%s has courses (%d)" % [barri, seen])
		root.free()


func test_handrails_stand_on_posts_clear_of_the_benches() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/placa_del_sol.json", DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var rails := 0
	for s in lay.solids:
		if s.kind.id != "handrail":
			continue
		rails += 1
		var node: Node3D = root.get_node(NodePath(s.id.validate_node_name()))
		var posts: MeshInstance3D = node.get_node("RailPosts")
		var foot := s.center.y + posts.get_aabb().position.y
		check(absf(foot - 0.15) < 0.02, "%s stands on the paving (%.2f)" % [s.id, foot])
		var along := s.half.x * (Vector3.RIGHT if is_zero_approx(sin(s.yaw)) else Vector3.BACK)
		for b in lay.solids:
			if b.kind.id != "bench":
				continue
			for end: float in [-1.0, 0.0, 1.0]:
				var p := (s.center + along * end - b.center).rotated(Vector3.UP, -b.yaw)
				var inside := absf(p.x) < b.half.x and absf(p.z) < b.half.z
				check(not inside, "%s does not run through %s" % [s.id, b.id])
	check(rails >= 3, "rails looked at (%d)" % rails)
	root.free()


## How far the farthest outer edge of a stone is from the building's wall,
## which is its box with round corners.
func _past(s: Solid, stone: Transform3D) -> float:
	var most := 0.0
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			var p := stone * Vector3(x, 0.0, z)
			var q := Vector2(
				maxf(absf(p.x) - s.half.x + HouseMesh.ROUND, 0.0),
				maxf(absf(p.z) - s.half.z + HouseMesh.ROUND, 0.0)
			)
			most = maxf(most, q.length() - HouseMesh.ROUND)
	return most
