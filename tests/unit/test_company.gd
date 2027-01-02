extends TestCase
## Who walks together, and how they get round your human, your dog and the leash between
## them (docs/specs/people.md, Company and The leash in a crowd).

const STREET := "res://data/layouts/test_street.json"
const AT := Vector3(25.0, 0.0, 0.0)


func _loop(half := 1.5) -> Array[Vector3]:
	return [
		Vector3(11.0, 0.0, AT.z + half),
		Vector3(39.0, 0.0, AT.z + half),
		Vector3(39.0, 0.0, AT.z - half),
		Vector3(11.0, 0.0, AT.z - half)
	]


func _world(half := 1.5, wide := true) -> SimWorld:
	var w := SimWorld.new(1, 1, LayoutFiles.load_layout(STREET, DataReader.new()))
	w.crowd = CrowdSim.new(
		[{"route": _loop(half), "loop": "crowd_band_city" if wide else "crowd_pass"}]
	)
	return w


## Dog and human, standing where they are put, and the leash straight between them.
func _hold(w: SimWorld, dog: Vector3, human: Vector3) -> void:
	w.dogs[0].position = dog
	w.dogs[0].velocity = Vector3.ZERO
	w.humans[0].position = human
	var r := w.ropes[0]
	for j in RopeSim.N:
		var p := dog.lerp(human, float(j) / (RopeSim.N - 1)) + Vector3.UP * 0.5
		r.points[j] = p
		r.prev[j] = p
	r.stretch = 1.0


func test_every_party_keeps_together() -> void:
	for what: String in CrowdParty.WAYS:
		var us := CrowdParty.make(what, 3)
		check(us.size() >= 2, "%s is company" % what)
		check_eq(Vector2(us[0].x, us[0].y), Vector2.ZERO, "%s has somebody who leads" % what)
		for i in us.size():
			for j in i:
				var gap := Vector2(us[i].x - us[j].x, us[i].y - us[j].y).length()
				check(gap > 0.38, "%s: %d and %d have room (%.2f m)" % [what, i, j, gap])
				var near := CrowdParty.ring(Vector3.ZERO, Vector3.RIGHT, i, us.size())
				var far := CrowdParty.ring(Vector3.ZERO, Vector3.RIGHT, j, us.size())
				check(what == "tour" or near.distance_to(far) > 0.38, "%s talks in a ring" % what)


func test_parties_stroll_and_stop_to_talk() -> void:
	var w := _world()
	var c := w.crowd
	_hold(w, Vector3(0, 0, -40), Vector3(1, 0, -40))
	check(c.size() > 8, "a street of them (%d)" % c.size())
	var stood := 0
	for t in SimClock.HZ * 50:
		c.step(SimClock.DT, w)
		if t % SimClock.HZ != 0 or t < SimClock.HZ * 3:
			continue
		for k in c.size():
			var s := c.stroll
			if s.lead[k] < 0:
				stood += 1 if s.since[k] > s.talks[k].x else 0
				continue
			var gap := c.pos[k].distance_to(c.pos[s.lead[k]])
			check(gap < 4.6, "%d is with the others (%.1f m)" % [k, gap])
	check(stood > 3, "they stop and talk")


func test_they_make_way_for_your_human() -> void:
	var w := _world(1.0, false)
	var c := w.crowd
	var you := Vector3(AT.x, 0.0, AT.z + 1.1)
	_hold(w, Vector3(20.0, 0, -40), you)
	var passed := 0
	var was := PackedFloat32Array()
	was.resize(c.size())
	for _t in SimClock.HZ * 40:
		for i in c.size():
			was[i] = c.pos[i].x
		c.step(SimClock.DT, w)
		for i in c.size():
			var gap := c.pos[i].distance_to(you)
			check(
				gap > HumanSim.RADIUS + CrowdSim.HUMAN_RADIUS * 0.6,
				"%d walks into them (%.2f m at %s)" % [i, gap, c.pos[i]]
			)
			if was[i] < you.x and c.pos[i].x >= you.x and c.pos[i].z > AT.z:
				passed += 1
	check(passed > 0, "and somebody came by")


func test_a_leash_across_the_way_holds_nobody_long() -> void:
	var w := _world(1.0, false)
	var c := w.crowd
	var most := 0.0
	var steps := 0
	var held := PackedFloat32Array()
	held.resize(c.size())
	for _t in SimClock.HZ * 40:
		_hold(w, Vector3(AT.x, 0, AT.z - 2.4), Vector3(AT.x, 0, AT.z + 2.4))
		c.step(SimClock.DT, w)
		var bodies: Array[Vector4] = []
		c.append_bodies(bodies)
		for i in c.size():
			if c.leash.over[i] > CrowdLeash.OVER - 0.001:
				steps += 1
			var near := false
			for b in bodies:
				near = near or (b.x == c.pos[i].x and b.z == c.pos[i].z and absf(b.x - AT.x) < 0.3)
			held[i] = held[i] + SimClock.DT if near else 0.0
			most = maxf(most, held[i])
	check(steps > 0, "they step over it")
	check(most < 1.0, "nobody is in its way for long (%.2f s)" % most)


func test_a_slack_leash_is_nobodys_trouble() -> void:
	var w := _world(1.0, false)
	for _t in SimClock.HZ * 20:
		_hold(w, Vector3(AT.x, 0, AT.z - 2.4), Vector3(AT.x, 0, AT.z + 2.4))
		w.ropes[0].stretch = 0.5
		w.crowd.step(SimClock.DT, w)
		for i in w.crowd.size():
			check(not w.crowd.leash.passes(i), "%d has nothing to step over" % i)


func test_a_leash_whipped_across_their_shins_trips_them() -> void:
	var w := _world(1.0, false)
	var c := w.crowd
	var r := w.ropes[0]
	for t in SimClock.HZ * 12:
		# swept along the street, low and tight
		var x := 13.0 + fmod(t * SimClock.DT, 4.0) * 6.0
		_hold(w, Vector3(x, 0, AT.z - 2.4), Vector3(x, 0, AT.z + 2.4))
		for j in RopeSim.N:
			r.prev[j].x -= 6.0 * SimClock.DT
		c.step(SimClock.DT, w)
	check(c.leash.trips > 0, "somebody fell for it")
	for i in c.size():
		check(c.pos[i].is_finite(), "and is still somewhere")


func test_everybody_has_what_they_are_known_by() -> void:
	for item: int in CrowdKit.Item.values():
		check(CrowdKit.made(item).get_aabb().size.length() > 0.1, "item %d is drawn" % item)
	check_eq(CrowdKit.items(4, CrowdParty.Role.GUIDE), [CrowdKit.Item.FLAG], "a guide has a flag")
	for i in 60:
		var tall := CrowdBodies.stature(i, CrowdParty.Role.LOCAL).y
		check(tall > CrowdBodies.stature(i, CrowdParty.Role.CHILD).y, "a child is smaller")
		var old := CrowdBodies.seed_in(i, CrowdParty.Role.OLD)
		check(old >= CrowdBodies.OLD and old < CrowdBodies.CHILD, "the old look it")
		check(CrowdBodies.seed_in(i, CrowdParty.Role.TOURIST) < CrowdBodies.OLD, "others do not")
		var mask := CrowdBodies.outfit_mask(i, false, CrowdParty.Role.CHILD)
		check_eq(mask & 1 << CrowdBodies.Feature.BEARD, 0, "no child has a beard")


func test_hawkers_are_no_little_old_ladies() -> void:
	var skirts := 0
	var cropped := 0
	for i in 200:
		for role: int in [
			CrowdParty.Role.HAWKER, CrowdParty.Role.VENDOR, CrowdParty.Role.TRICKSTER
		]:
			check(CrowdBodies.seed_in(i, role) < CrowdBodies.OLD, "nobody old")
			var mask := CrowdBodies.outfit_mask(i, false, role)
			skirts += mask >> CrowdBodies.Feature.SKIRT & 1
			cropped += 1 - (mask >> CrowdBodies.Feature.LONG_HAIR & 1)
	check_eq(skirts, 0, "in trousers")
	check(cropped > 480, "nearly all of them men (%d of 600)" % cropped)
