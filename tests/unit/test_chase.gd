extends TestCase
## What a chase is made of (docs/specs/chases.md): the way as a line, wet
## soles, bins, the empty dawn streets, and what is drawn and heard of them.

const CHASE := "res://data/chases/la_neteja.json"
const FIRST := SweeperSim.FIRST_ROW
const NARROW := 7.0  # m from the middle of a street to its houses, at most
const CROSSING := 16.0  # m of open ground at a stretch
const CORNERED: Array[Vector3] = [Vector3.ZERO, Vector3(10, 0, 0), Vector3(10, 0, 20)]


func test_the_way_is_meters_along_and_aside() -> void:
	var t := ChaseTrack.new(CORNERED)
	check_near(t.length, 30.0, 0.001, "ten and twenty")
	check_vec_near(t.at(15.0), Vector3(10, 0, 5), 0.001, "round the corner")  # coord-ok: made up
	check_vec_near(t.at(-3.0), Vector3(-3, 0, 0), 0.001, "straight back")  # coord-ok: made up
	check_near(
		t.along(t.at(17.0) + ChaseTrack.aside(t.dir(17.0)) * 2.0, 14.0), 17.0, 0.001, "aside"
	)
	var twice := ChaseTrack.new(_doubled())
	check_eq(twice.at_stop.size(), 4, "a stop for each point, a doubled one too")
	check_near(twice.at_stop[3], 30.0, 0.001, "the last at its end")
	check_near(t.from_corner(13.0), 3.0, 0.001, "from the corner")


## Santtu, 2026-12-25: "It looks good on a narrow street, but why is it chasing
## them on a plaza also?" Every chase keeps to streets with a wall close on
## either side; only a crossing may be open, and not for long.
func test_every_chase_keeps_to_narrow_streets() -> void:
	for file in DirAccess.get_files_at("res://data/chases"):
		var got := MissionFiles.load_mission("res://data/chases/" + file, DataReader.new())
		var m: Mission = got[0]
		var lay: Layout = got[1]
		var way: Array[Vector3] = [m.start_human]
		way.append_array(m.route)
		var t := ChaseTrack.new(way)
		var walls: Array[Solid] = lay.solids.filter(func(b: Solid) -> bool: return b.half.y > 3.0)
		var open := 0.0
		var s := 0.0
		while s < t.length:
			var here := t.at(s) + Vector3.UP
			var side := ChaseTrack.aside(t.dir(s)) * NARROW
			var shut := true
			for to: Vector3 in [here + side, here - side]:
				shut = shut and _walled(here, to, walls)
			open = 0.0 if shut else open + 1.0
			check(open <= CROSSING, "%s is out in the open %d m along" % [file, s])
			if open > CROSSING:
				return
			s += 1.0


func test_the_streets_are_empty() -> void:
	var w := _chase()
	check(w.crowd == null and w.hazards == null, "nobody is up")
	check(_machine(w).junk.size() > 20, "but the bins are out")
	for j in _machine(w).junk.size():
		var p := _machine(w).junk[j]
		var clear := Collide.push_out_near(w.solid_grid, p, SweeperSim.BAG_R, SweeperSim.BIN_TALL)
		check_vec_near(clear, p, 0.001, "bin %d stands clear of the houses" % j)


## Dry, a human pulled as hard as she can goes nowhere fast; wet, they fly.
func test_wet_soles_slide() -> void:
	var fast: Array[float] = []
	for wet: bool in [false, true]:
		var w := _chase()
		var g := _machine(w)
		for j in g.fates.size():
			g.fates[j] = SweeperSim.Fate.GONE
		g.along = -200.0 if not wet else g.along
		var most := 0.0
		var dir := g.track.dir(5.0)
		var on := Vector2(dir.x, dir.z)
		for _t in 5 * SimClock.HZ:
			w.step([InputFrame.make(on, InputFrame.Act.SPRINT)])
			most = maxf(most, w.humans[0].velocity.length())
		check_eq(g.slides(0), wet, "wet: %s" % wet)
		fast.append(most)
	check(fast[0] < 1.5, "dry, a tug (%.1f m/s)" % fast[0])
	check(fast[1] > 4.0, "wet, a tow (%.1f m/s)" % fast[1])


func test_the_leash_pulls_a_bin_over_and_it_chokes() -> void:
	var w := _chase()
	var g := _machine(w)
	for _t in 4 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.ZERO)])
	var j := _bin(g)
	var at := g.junk[j]
	var way := ChaseTrack.aside(g.track.dir(FIRST))
	w.humans[0].position = at + way * 2.4
	w.dogs[0].position = at - way * 2.4
	w.reset_leash(0)
	w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.fates[j], SweeperSim.Fate.DOWN, "over it goes")
	w.humans[0].position = g.track.at(FIRST + 12.0)
	w.dogs[0].position = g.track.at(FIRST + 15.0)
	w.reset_leash(0)
	g.went[0] = FIRST + 12.0
	for _t in 8 * SimClock.HZ:
		if g.fed > 0:
			break
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.fed, 1, "and under the brushes")
	check(g.choke > 0.0, "which do not like it")


func test_it_is_drawn_and_heard() -> void:
	var w := _chase()
	var v := SweeperView.new()
	v.bind(w)
	check_eq(v._junk.size(), _machine(w).junk.size(), "every bin and sack")
	var ears := SweeperAudio.new()
	ears.bind(w)
	for _t in 14 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.ZERO)])
		if w.tick % 4 == 0:
			v._draw(4.0 / SimClock.HZ)
			ears.update(4.0 / SimClock.HZ)
	check(ears.played.has("scrub"), "someone goes through the brushes: %s" % [ears.played])
	check(ears.played.has("crack"), "and their phone")
	check_near(v._machine.position.distance_to(_machine(w).pos), 0.0, 0.7, "where it is")
	ears.free()
	v.free()


## Santtu, 2026-12-25: "the Human should probably have some kind of slipping
## animation. Slipping and sliding. And not just standing still."
func test_a_human_who_slides_never_holds_still() -> void:
	var body := HumanBody.new()
	body.build(HumanLook.usual(0))
	body.mood = HumanBody.Mood.SLIDE
	var least := INF
	var apart := 0.0
	var kick := 0.0
	var moved := 0.0
	var last := body.slide.feet[0]
	for t in 8 * 60:
		body.slide.step(1.0 / 60.0, 5.0, 0.0)
		body.tick(1.0 / 60.0, 0.0)
		var feet := body.slide.feet
		least = minf(least, minf(feet[0].y, feet[1].y))
		apart = maxf(apart, feet[0].distance_to(feet[1]))
		kick = maxf(kick, maxf(feet[0].y, feet[1].y))
		moved += feet[0].distance_to(last)
		last = feet[0]
		if t % 60 == 59:
			check(moved > 0.25, "a shoe went %.2f m in second %d" % [moved, t / 60.0])
			moved = 0.0
	check(least > 0.05, "never through the street: %.2f m" % least)
	check(apart > 0.75, "a split: %.2f m" % apart)
	check(kick > 0.35, "a leg goes up: %.2f m" % kick)
	body.free()


## Santtu, 2026-12-25: "the sweeper could probably be a little bit bigger, more
## imposing looking". Near twice their height, and drawn where it sweeps.
func test_the_machine_towers_over_them() -> void:
	var box := Sweeper.body({}).get_aabb()
	var tall := box.end.y * Sweeper.BIG
	check(tall > HumanSim.HEIGHT * 1.8, "%.1f m tall" % tall)
	var brushes := (Sweeper.DISC.x + Sweeper.DISC_R) * Sweeper.BIG
	check(absf(brushes - SweeperSim.HALF) < 0.35, "as wide as it reaches: %.1f m" % brushes)
	var front := (Sweeper.DISC.z + Sweeper.DISC_R) * Sweeper.BIG
	check(absf(front - SweeperSim.NOSE) < 0.35, "and as long: %.1f m" % front)


## The camera stands in the street, in front of them, and sees them both.
func test_the_camera_backs_away_down_the_street() -> void:
	var w := _chase()
	var g := _machine(w)
	var rig := ChaseRig.new()
	for s: float in [20.0, 55.0, 90.0, 150.0, 205.0]:
		w.humans[0].position = g.track.at(s)
		w.dogs[0].position = g.track.at(s + 5.0)
		g.went[0] = s
		rig.snap(w)
		var ahead := (rig.position - w.dogs[0].position).dot(g.track.heading(s + 6.0, 5.0))
		check(ahead > 4.0, "in front of her at %d m: %.1f" % [s, ahead])
		for p: Vector3 in [w.dogs[0].position, w.humans[0].position]:
			var eye := p + Vector3.UP * 0.8
			check(not _walled(rig.position, eye, _houses(w)), "seen at %d m" % s)


## A house between the two: CameraRig.occluded_by_solid passes over houses,
## which fade for the walking camera.
static func _walled(from: Vector3, to: Vector3, houses: Array[Solid]) -> bool:
	return houses.any(
		func(h: Solid) -> bool: return CameraRig._segment_hits_solid(from, to, h) < 1.0
	)


static func _houses(w: SimWorld) -> Array[Solid]:
	return w.solids.filter(func(b: Solid) -> bool: return b.half.y > 3.0)


static func _bin(g: SweeperSim) -> int:
	for j in g.junk.size():
		if g.kinds[j] == SweeperSim.Junk.BIN:
			return j
	return -1


static func _chase() -> SimWorld:
	var got := MissionFiles.load_mission(CHASE, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	return w


static func _machine(w: SimWorld) -> SweeperSim:
	return w.boss as SweeperSim


static func _doubled() -> Array[Vector3]:
	var out: Array[Vector3] = [Vector3.ZERO]
	out.append_array(CORNERED)
	return out
