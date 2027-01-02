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
		CrowdBodies.Region.SCREEN,
		CrowdBodies.Region.EYES,
		CrowdBodies.Region.DARK,
	]:
		check(tags[0].has(region), "person region %d" % region)
	for limb in CrowdBodies.Limb.TAIL:
		check(tags[1].has(limb), "person limb %d" % limb)
	for feature in CrowdBodies.Feature.size():
		check(tags[2].has(feature), "person feature %d" % feature)
	var dog := _tags(CrowdBodies.dog_mesh())
	for limb in 6:
		check(dog[1].has(limb), "dog limb %d" % limb)
	for feature in CrowdBodies.DogFeature.size():
		check(dog[2].has(feature), "dog feature %d" % feature)
	var box := person.get_aabb()
	check(
		box.end.y > 1.6 and box.end.y < 1.8, "a person stands 1.6 to 1.8 m, hair and all (%s)" % box
	)
	check(box.position.y > -0.01, "feet on the ground")


func test_outfits_vary_and_walkers_hold_the_leash() -> void:
	var seen: Dictionary[int, int] = {}
	for i in 40:
		var mask := CrowdBodies.outfit_mask(i, false)
		var hair := 0
		for f: int in [
			CrowdBodies.Feature.SHORT_HAIR,
			CrowdBodies.Feature.LONG_HAIR,
			CrowdBodies.Feature.BUN,
			CrowdBodies.Feature.CURLS,
		]:
			hair += 1 if mask & (1 << f) != 0 else 0
		check_eq(hair, 1, "%d: one hairstyle" % i)
		for f in CrowdBodies.Feature.size():
			if mask & (1 << f) != 0:
				seen[f] = seen.get(f, 0) + 1
		var walker := CrowdBodies.outfit_mask(i, true)
		check(walker & (1 << CrowdBodies.Feature.PHONE) == 0, "%d: a dog walker has no phone" % i)
		check(walker & (1 << CrowdBodies.Feature.LEASH) != 0, "%d: but a leash" % i)
	for f: int in [
		CrowdBodies.Feature.SKIRT,
		CrowdBodies.Feature.BAG,
		CrowdBodies.Feature.CAP,
		CrowdBodies.Feature.PHONE,
		CrowdBodies.Feature.BEARD,
		CrowdBodies.Feature.GLASSES,
	]:
		var n: int = seen.get(f, 0)
		check(n >= 3 and n <= 30, "feature %d on some, not all (%d of 40)" % [f, n])


## Santtu, 2027-01-01: "some hair growing in the wrong places".
func test_hair_grows_where_hair_grows() -> void:
	var parts := CrowdBodies.person_mesh().surface_get_arrays(0)
	var at: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	var tags: PackedColorArray = parts[Mesh.ARRAY_COLOR]
	var brow := 0
	for i in at.size():
		var feature := roundi(tags[i].b * 255.0)
		var q := Vector3(absf(at[i].x), at[i].y, at[i].z) - CrowdBodies.NECK
		if feature == CrowdBodies.Feature.BEARD:
			var gap := q.distance_to(CrowdBodies.EYE) - CrowdBodies.EYE_R
			check(gap > 0.012, "a beard keeps off the eyes (%s)" % at[i])
		elif feature == 0 and roundi(tags[i].r * 255.0) == CrowdBodies.Region.HAIR:
			brow += 1
			check(q.z > -0.175 and q.y > 0.26, "a brow lies on the forehead (%s)" % at[i])
	check(brow > 20, "there are brows")


func test_what_they_wear_fits_in_a_half_float() -> void:
	for hair: int in [
		CrowdBodies.Feature.SHORT_HAIR,
		CrowdBodies.Feature.LONG_HAIR,
		CrowdBodies.Feature.BUN,
		CrowdBodies.Feature.CURLS,
	]:
		var seen: Dictionary[int, bool] = {}
		for more in 4:
			var mask := 1 << hair | 1 << CrowdBodies.Feature.BEARD
			mask |= (more & 1) << CrowdBodies.Feature.HAT | (more >> 1) << CrowdBodies.Feature.PACK
			var small := CrowdBodies.folded(mask)
			check(small < 2048, "eleven bits")
			check_eq(_unfolded(small), mask, "and the shader finds it again")
			seen[small] = true
		check_eq(seen.size(), 4, "a hat and a backpack are told apart")


## As crowd_body.gdshader does it.
static func _unfolded(m: int) -> int:
	var which := (m >> 6 & 1) + 2 * (m >> 8 & 1)
	var hair := 1 << (6 if which == 0 else 2 if which == 1 else 7 if which == 2 else 8)
	var more := (m >> 2 & 1) << 11 | (m >> 7 & 1) << 12
	return (m & ~(1 << 2 | 1 << 6 | 1 << 7 | 1 << 8)) | hair | more


func test_gait_follows_the_walk() -> void:
	var lay := LayoutFiles.load_layout(PLAZA, DataReader.new())
	var w := SimWorld.new(1, 1, lay)
	var view := CrowdView.new()
	view.bind(w)
	var mm: MultiMesh = (view.get_child(0) as MultiMeshInstance3D).multimesh
	check_eq(mm.instance_count, w.crowd.size(), "one person per walker")
	check(mm.use_custom_data, "outfits and gait ride on custom data")
	view.draw(1.0)
	_leashes_end_where_they_should(view, w)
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


## The web renderer keeps instance data as half floats, whole up to 2048: a
## phase that grows, or a mask past that, jerks and undresses people there.
func test_what_the_shader_reads_survives_the_web() -> void:
	for i in 60:
		var bow := float(i % 16) / 15.0
		var who := CrowdBodies.seed_of(i, false)
		var c := CrowdBodies.pack(who, CrowdBodies.outfit_mask(i, i % 2 == 0), i * 40.0, 0.5, bow)
		check(c.r >= 0.0 and c.r < TAU, "the phase stays in one turn")
		check(c.b < 2048.0 and c.b == floorf(c.b), "seed and bow fit")
		check(c.a < 2048.0 and c.a == floorf(c.a), "the mask fits")
		check_eq(int(c.b) % CrowdBodies.SEEDS, who, "the seed comes back out")


func _leashes_end_where_they_should(view: CrowdView, w: SimWorld) -> void:
	for k in w.crowd.ropes.size():
		var ends := view.leash_ends(k)
		var sim := w.crowd.ropes[k].points
		check(ends[0].distance_to(sim[0]) < 0.45, "the drawn collar is near the sim's")
		check(ends[1].distance_to(sim[RopeSim.N - 1]) < 0.25, "and the drawn hand near its hand")
