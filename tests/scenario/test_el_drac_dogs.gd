extends TestCase
## El Drac against every dog in the cast (docs/specs/bosses.md, rule 7); apart
## from test_el_drac.gd so the two play side by side.

const TIER := "bouts"
const BOUT := "res://data/bosses/el_drac.json"
const LONGEST := 130 * SimClock.HZ
const KINDS: Array[String] = [
	"mutt", "bulldog", "chihuahua", "galgo", "gos", "podenco", "ratonero", "corgi", "bichon"
]


func test_every_dog_with_a_body_of_its_own_can_win() -> void:
	for kind in KINDS:
		var w := _bout(kind)
		var bot := DracBot.new(w)
		while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
			w.step([bot.next()])
		var g: DracSim = w.boss
		check_eq(w.mission.state, MissionSim.State.FINISHED, "%s gets them home" % kind)
		check_eq(w.mission.stars(), 3, "%s does all three parts" % kind)
		check(g.boops >= 2, "%s boops him (%d)" % [kind, g.boops])
		check(g.knots >= 2, "%s ties him in two knots" % kind)


func _bout(kind: String) -> SimWorld:
	var got := MissionFiles.load_mission(BOUT, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	w.set_dog(0, kind)
	return w
