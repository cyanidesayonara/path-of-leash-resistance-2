extends TestCase
## The crowd is people, not capsules (backlog 47, docs/specs/people.md, How
## they look): every part of the person and dog meshes is tagged for the
## shader, outfits vary, dog walkers hold the leash and not a phone, and a
## walker's gait advances with the distance walked and stops when they do.

const PLAZA := "res://data/layouts/placa_del_sol.json"


func test_every_part_is_tagged() -> void:
	var person := CrowdBodies.person_mesh()
	var tags := _tags(person)
	for region: int in [
		CrowdBodies.Region.TOP,
		CrowdBodies.Region.BOTTOM,
		CrowdBodies.Region.SKIN,
		CrowdBodies.Region.HAIR,
		CrowdBodies.Region.SHOES,
		CrowdBodies.Region.ACCENT,
		CrowdBodies.Region.LOWER_LEG,
		CrowdBodies.Region.SCREEN,
	]:
		check(tags[0].has(region), "person region %d" % region)
	for limb in 8:
		if limb != CrowdBodies.Limb.TAIL:
			check(tags[1].has(limb), "person limb %d" % limb)
	for feature in 7:
		check(tags[2].has(feature), "person feature %d" % feature)
	var dog := _tags(CrowdBodies.dog_mesh())
	for limb in 6:
		check(dog[1].has(limb), "dog limb %d" % limb)
	var box := person.get_aabb()
	check(box.end.y > 1.7 and box.end.y < 1.8, "a person stands 1.7 to 1.8 m (%s)" % box)
	check(box.position.y > -0.01, "feet on the ground")


func test_outfits_vary_and_walkers_hold_the_leash() -> void:
	var seen: Dictionary[int, int] = {}
	for i in 40:
		var mask := CrowdBodies.outfit_mask(i, false)
		var long := mask & (1 << CrowdBodies.Feature.LONG_HAIR) != 0
		var short := mask & (1 << CrowdBodies.Feature.SHORT_HAIR) != 0
		check(long != short, "%d: one hairstyle" % i)
		for f in 7:
			if mask & (1 << f) != 0:
				seen[f] = seen.get(f, 0) + 1
		var walker := CrowdBodies.outfit_mask(i, true)
		check(walker & (1 << CrowdBodies.Feature.PHONE) == 0, "%d: a dog walker has no phone" % i)
	for f: int in [
		CrowdBodies.Feature.SKIRT,
		CrowdBodies.Feature.BAG,
		CrowdBodies.Feature.CAP,
		CrowdBodies.Feature.PHONE,
	]:
		var n: int = seen.get(f, 0)
		check(n >= 3 and n <= 30, "feature %d on some, not all (%d of 40)" % [f, n])


func test_gait_follows_the_walk() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var view := CrowdView.new()
	view.bind(w)
	var mm: MultiMesh = (view.get_child(0) as MultiMeshInstance3D).multimesh
	check_eq(mm.instance_count, w.crowd.size(), "one person per walker")
	check(mm.use_custom_data, "outfits and gait ride on custom data")
	var start := view.gait_of(0)
	for _t in 30:
		view.before_step()
		w.crowd.step(SimClock.DT)
		view.draw(1.0)
	var walking := view.gait_of(0)
	check(walking.x > start.x + 1.0, "the phase advanced (%s)" % walking)
	check(walking.y > 0.2, "the limbs swing (%s)" % walking)
	for _t in 30:
		view.before_step()
		view.draw(1.0)
	var stopped := view.gait_of(0)
	check(stopped.y < 0.01, "standing still, the limbs settle (%s)" % stopped)
	check_eq(stopped.x, walking.x, "standing still, the stride holds")
	view.free()


## [regions, limbs, features] used by a mesh's vertex colours.
func _tags(m: ArrayMesh) -> Array[Dictionary]:
	var arrays := m.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out: Array[Dictionary] = [{}, {}, {}]
	for c in colors:
		out[0][roundi(c.r * 255.0)] = true
		out[1][roundi(c.g * 255.0)] = true
		out[2][roundi(c.b * 255.0)] = true
	return out


func test_a_walkers_shadow_is_cheap() -> void:
	for dog: bool in [false, true]:
		var full := CrowdBodies.dog_mesh() if dog else CrowdBodies.person_mesh()
		var shade := CrowdBodies.shade_mesh(dog)
		var share := (
			float(shade.surface_get_array_index_len(0)) / full.surface_get_array_index_len(0)
		)
		check(share < 0.4, "a shadow at %.2f of the body's triangles" % share)
		var a := full.get_aabb().size
		var b := shade.get_aabb().size
		check(a.distance_to(b) < 0.06, "and as tall and wide as the body")
