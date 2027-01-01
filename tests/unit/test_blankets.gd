extends TestCase
## The blankets that are gone at a whistle (docs/specs/street-life.md, Sellers).

const MISSION := "res://data/missions/sagrada_walk.json"


func test_everybody_who_sells_on_one_is_known() -> void:
	var w := _walk()
	var b := w.crowd.blankets
	check(b.ids.size() > 3, "%d blankets" % b.ids.size())
	for k in b.ids.size():
		check_eq(w.crowd.role[b.sellers[k]], CrowdParty.Role.VENDOR, "sold by a vendor")
		check(b.ids.find(b.ids[k]) == k, "each by one")


func test_a_bark_has_them_gone_and_then_they_are_back() -> void:
	var w := _walk()
	var b := w.crowd.blankets
	var at := w.crowd.pos[b.sellers[0]]
	w.crowd.blankets.startle(w.crowd, at + Vector3(BlanketSim.BARK + 30.0, 0.0, 0.0))
	check_eq(b.whistles, 0, "a bark streets away is none of their business")
	w.dogs[0].position = at + Vector3(1.0, 0.0, 0.0)
	b.startle(w.crowd, w.dogs[0].position)
	check_eq(b.whistles, 1, "one whistles")
	check(b.away(0), "and theirs is gone")
	b.step(w, SimClock.DT)
	var spot := w.business.spots[BlanketSim._spot_of(w.business, b.ids[0])]
	var act := DogBusiness.Act.SNIFF
	var here := w.business.nearest(0, spot.center, act)
	check(here < 0 or w.business.spots[here] != spot, "nothing there to sniff")
	b.startle(w.crowd, w.dogs[0].position)
	check_eq(b.whistles, 1, "a second bark finds them only standing there")
	for _k in roundi((BlanketSim.AWAY + BlanketSim.ONE_BY_ONE * 8.0) * SimClock.HZ):
		b.step(w, SimClock.DT)
	check(not b.away(0), "later it is out again")
	check_eq(w.business.spots[w.business.nearest(0, spot.center, act)].id, spot.id, "bags and all")


func test_one_whistles_now_and_then_with_no_dog_in_it() -> void:
	var w := _walk()
	for _k in roundi(BlanketSim.EVERY.y * SimClock.HZ) + 1:
		w.crowd.blankets.step(w, SimClock.DT)
	check(w.crowd.blankets.whistles in [1, 2], "%d times" % w.crowd.blankets.whistles)


## The line for an empty hand failed, and took everybody else's cries with it.
func test_whoever_sells_calls_out_and_plays_innocent_when_it_is_gone() -> void:
	var w := _walk()
	var c := w.crowd
	var roles: Array[int] = []
	for i in c.size():
		if StreetCries.CRIES.has(c.role[i]):
			var line := StreetCries.line_of(c, i, i)
			check(line in StreetCries.CRIES[c.role[i]], "role %d says %s" % [c.role[i], line])
			if c.role[i] not in roles:
				roles.append(c.role[i])
	check(roles.size() > 1, "%d kinds of seller here" % roles.size())
	c.blankets.startle(c, c.pos[c.blankets.sellers[0]])
	check(StreetCries.line_of(c, c.blankets.sellers[0], 1) in StreetCries.WHO_ME, "who, me?")


func _walk() -> SimWorld:
	var got := MissionFiles.load_mission(MISSION, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	return w
