extends TestCase
## Neighbors on their balconies (view/neighbors.gd, docs/specs/street-life.md):
## on a real balcony you can see, one at a time, in again after, never in the rain.

const DT := 1.0 / 30.0


func test_somebody_comes_out_and_goes_in_again() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var city := GreyboxBuilder.build(lay)
	var n := Neighbors.new()
	n.bind(lay, city)
	check(n.balconies.size() > 100, "Gràcia has balconies (%d)" % n.balconies.size())
	var dog := SimWorld.new(1, 1, lay).dogs[0].position
	var dogs := PackedVector3Array([dog])
	var seen: Dictionary[Neighbors.Act, bool] = {}
	var out := 0
	var most := 0
	var was := false
	for _k in roundi(180.0 / DT):
		n.update(DT, dogs)
		var now := 0
		for one in n.people:
			now += int(one.visible)
		most = maxi(most, now)
		if now > 0 and not was:
			out += 1
			seen[n.act] = true
			var away := Vector2(n.at.origin.x - dog.x, n.at.origin.z - dog.z).length()
			check(away >= Neighbors.NEAR.x and away <= Neighbors.NEAR.y, "near the dog")
			check(n._street < n.at.origin.y - 2.0, "over the street")
		was = now > 0
	check(out >= 8 and out <= 20, "every ten seconds or so (%d in three minutes)" % out)
	check_eq(most, 1, "one at a time")
	check_eq(seen.size(), Neighbors.Act.size(), "and not always the same thing")
	n.t = -1.0
	n.wait = 0.0
	for _k in 60:
		n.update(DT, dogs, true)
	check(n.t < 0.0, "nobody comes out in the rain")
	n.free()
	city.free()


func test_what_falls_lands_in_the_street() -> void:
	var lay := LayoutFiles.load_layout("res://data/layouts/gracia_loop.json", DataReader.new())
	var city := GreyboxBuilder.build(lay)
	var n := Neighbors.new()
	n.bind(lay, city)
	var dogs := PackedVector3Array([SimWorld.new(1, 1, lay).dogs[0].position])
	n.update(DT, dogs)
	n.begin(n.balconies[0], Neighbors.Act.WATER)
	var lowest := INF
	for _k in roundi(3.0 / DT):
		n.update(DT, dogs)
		for i in Neighbors.DROPS:
			if not n._drops.visible:
				break
			var drop := MeshSpots.at(n._drops.multimesh, i)
			if drop.basis.get_scale().y > 0.5:
				lowest = minf(lowest, drop.origin.y)
	check(lowest < n.at.origin.y - 1.5 and lowest >= n._street, "drops fall as far as the street")
	check(n._patch.visible, "and leave it wet")
	check_near(n._patch.position.y, n._street, 0.05, "on the ground")
	var one := n.people[n.who]
	check(one.leash_hand.z < -0.2, "the can is held out over the rail")
	n.free()
	city.free()
