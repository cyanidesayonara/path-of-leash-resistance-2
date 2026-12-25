extends TestCase
## Surveillance mounts for the Gràcia barri (backlog 31): mounts in every plaza
## and street, and a coverage check that some mount within SurveillanceRig.RANGE
## sees every sampled walkable point along the loop and mission routes.

const GRACIA := "res://data/layouts/gracia_loop.json"
const STEP_M := 4.0
const EYE_H := 1.0  # m above ground for line-of-sight check


func test_every_walkable_route_point_is_seen_by_a_surveillance_mount() -> void:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(GRACIA, r)
	check_eq(r.errors, [] as Array[String], "gracia_loop loads")
	var spots := SurveillanceRig.spots_of(lay)
	check(spots.size() >= 15, "mounts cover all five plazas and streets (%d)" % spots.size())
	var uncovered := 0
	var worst_spot := ""
	for prefix: String in ["route", "first_walk", "el_barri", "festa"]:
		var pts := lay.route(prefix)
		for i in range(pts.size() - 1):
			var a := pts[i]
			var b := pts[i + 1]
			var seg_len := a.distance_to(b)
			var steps := maxi(1, ceili(seg_len / STEP_M))
			for s in steps + 1:
				var pt := a.lerp(b, float(s) / float(steps)) + Vector3.UP * EYE_H
				if not _covered(pt, spots, lay.solids):
					uncovered += 1
					if worst_spot == "":
						worst_spot = "%s[%d] %s" % [prefix, i, str(pt)]
	var msg := "every walkable route sample seen by a mount (first miss: %s)" % worst_spot
	check_eq(uncovered, 0, msg)


static func _covered(pt: Vector3, spots: Array[Vector3], solids: Array[Solid]) -> bool:
	for cam in spots:
		if cam.distance_to(pt) <= SurveillanceRig.RANGE:
			if not CameraRig.occluded_by_solid(cam, pt, solids):
				return true
	return false
