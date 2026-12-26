extends TestCase
## El Gegant against every dog with a body of its own, a file of its own so it
## runs beside the rest of him (docs/specs/bosses.md).

const TIER := "bouts"
const BOUT := "res://data/bosses/el_gegant.json"
const LONGEST := 130 * SimClock.HZ


func test_every_dog_with_a_body_of_its_own_can_win() -> void:
	for kind: String in [
		"mutt", "bulldog", "chihuahua", "galgo", "gos", "podenco", "ratonero", "corgi", "bichon"
	]:
		var w := _bout(kind)
		var bot := GegantBossBot.new(w)
		while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
			w.step([bot.next()])
		var g := _giant(w)
		check_eq(w.mission.state, MissionSim.State.FINISHED, "%s gets them home" % kind)
		check_eq(w.mission.stars(), 3, "%s does all three parts" % kind)
		check(g.trips >= 1, "tripped by the leash (%d)" % g.trips)
		check(g.dances >= 2, "and out-danced (%d)" % g.dances)


func _giant(w: SimWorld) -> GegantBossSim:
	return w.boss


func _bout(kind: String, players := 1, part := 1) -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(BOUT, r)
	check(r.errors.is_empty(), "the bout loads: %s" % str(r.errors))
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	w.set_dog(0, kind)
	w.start_mission(m, part)
	return w
