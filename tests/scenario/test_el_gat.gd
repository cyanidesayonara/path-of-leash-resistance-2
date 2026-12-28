extends TestCase
## El Gat, the bronze cat of the Raval (docs/specs/bosses.md).

const TIER := "bouts"
const BOUT := "res://data/bosses/el_gat.json"
const LONGEST := 130 * SimClock.HZ


func test_a_dog_who_does_nothing_loses() -> void:
	var w := _bout("mutt")
	_idle(w, func() -> bool: return w.mission.state != MissionSim.State.PLAYING)
	check_eq(w.mission.state, MissionSim.State.FAILED, "the phone breaks")


## There is one cat: while he is about, his plinth is empty, for a dog and
## for a leash, and afterwards he is on it again.
func test_the_statue_is_him() -> void:
	var w := _bout("mutt")
	var g := _cat(w)
	var at := w.boss.pos + Vector3(0.0, 0.0, 0.6)
	g.pos.z -= 12.0
	check_eq(_pushed(w, at), at, "nothing stands there")
	g.state = GatSim.State.SETTLED
	g.pos.z += 12.0
	w.step([InputFrame.make(Vector2.ZERO)])
	check(g.bronze, "back up")
	check(_pushed(w, at) != at, "and as solid as ever")
	var lay: Layout = _read()[1]
	var free := SimWorld.new(1, 1, lay)
	check(_pushed(free, at) != at, "another walk's statue never moved")


func test_a_paw_that_misses_is_sore() -> void:
	var w := _bout("mutt")
	var g := _face_off(w, 7.0)
	g.state = GatSim.State.SWAT
	g.timer = 0.0
	g.mark = g.pos + g.facing * GatSim.PAW
	w.dogs[0].position = g.mark + Vector3(0.0, 0.0, 1.8)
	w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.state, GatSim.State.SORE, "he looks at it")
	w.dogs[0].position = g.pos + g.facing * (GatSim.HEAD + 0.6)
	w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.boops, 1, "a nose at his face counts")
	check_eq(g.wear, 1, "and wears him")


## Only a dog on a tight leash takes your human with her.
func test_a_paw_on_the_dog_is_a_yank_at_the_other_end() -> void:
	for tight: bool in [false, true]:
		var w := _bout("mutt")
		var g := _face_off(w, 3.0)
		var far := 5.2 if tight else 3.0
		var d := g.pos + g.facing * GatSim.PAW
		w.humans[0].position = d + Vector3(0.0, 0.0, -far)
		w.dogs[0].position = d
		w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
		w.ropes[0].stretch = 1.0 if tight else 0.6
		g.mark = d
		check(g._strike(w, GatSim.SWAT_R), "she is under it")
		check_eq(g.hits[0], int(tight), "tight %s" % tight)


func test_a_tight_leash_catches_his_tail() -> void:
	for tight: bool in [false, true]:
		var w := _bout("mutt")
		var g := _face_off(w, 6.0)
		var root := g.pos - g.facing * GatSim.RUMP
		g.mark = root
		g.state = GatSim.State.SWEEP
		g.timer = GatSim.SWEEP_TIME
		var across := root - g.facing * 1.8
		_lay(w, across + Vector3(0.0, 0.0, -2.7), across + Vector3(0.0, 0.0, 2.7))
		w.ropes[0].stretch = 1.0 if tight else 0.7
		g._step_sweep(w)
		check_eq(g.tugs, int(tight), "tight %s" % tight)


func test_the_ring_follows_and_then_does_not() -> void:
	var w := _bout("mutt")
	var g := _face_off(w, 6.0)
	g.wear = g.parts()[0]
	g.mark = w.dogs[0].position
	g.state = GatSim.State.CROUCH
	g.timer = GatSim.CROUCH_TIME
	var held := Vector3.ZERO
	while g.state == GatSim.State.CROUCH:
		w.step([InputFrame.make(Vector2(0.0, -1.0), InputFrame.Act.SPRINT)])
		if not g.locked():
			held = g.mark
			check(GatSim._flat(g.mark, w.dogs[0].position) < 1.0, "under her as she runs")
	check(GatSim._flat(g.mark, held) < 0.6, "then he has made up his mind")
	check(GatSim._flat(g.mark, w.dogs[0].position) > GatSim.POUNCE_R, "and she is out of it")


func test_a_palm_stops_a_pounce() -> void:
	var w := _bout("mutt")
	var g := _face_off(w, 6.0)
	g.wear = g.parts()[0]
	var palm: Solid
	for s in w.solids:
		if s.id == "palm_rav_w_5":
			palm = s
	check(palm != null, "there is a palm beside the walk")
	if palm == null:
		return
	g.pos = Vector3(palm.center.x + 6.0, g.pos.y, palm.center.z)
	g.mark = Vector3(palm.center.x + 0.4, g.pos.y, palm.center.z)
	g.state = GatSim.State.CROUCH
	g.timer = 0.0
	for _t in SimClock.HZ:
		w.step([InputFrame.make(Vector2.ZERO)])
	check_eq(g.crashes, 1, "he comes down on it")
	check_eq(g.wear, g.parts()[0] + 1, "and it counts")


## He once stuck between a palm and a lamppost on his way home, for good.
func test_he_gets_home_from_anywhere() -> void:
	var w := _bout("mutt", 1, 3)
	var g := _cat(w)
	var home := w.boss.pos
	var y := GatSim.YARD
	for x in range(int(y.position.x), int(y.end.x), 2):
		for z in range(int(y.position.y), int(y.end.y), 2):
			g.pos = home + Vector3(x, 0.0, z)
			g._look(g._bearing(home))
			g._walk(w, Vector3.ZERO)
			g._go(GatSim.State.HOME, 0.0)
			var n := 0
			while g.state == GatSim.State.HOME and n < 15 * SimClock.HZ:
				g.step(w, SimClock.DT)
				n += 1
			check_eq(g.state, GatSim.State.SULK, "home from %d, %d" % [x, z])
			g.leave(w)
			g.place(w)


## He came home over a leash once and held half on either side of him, and
## the dog could not move again.
func test_a_leash_he_sits_down_on_lets_the_dog_go() -> void:
	var w := _bout("bichon", 1, 3)
	var g := _cat(w)
	g._look(0.0)
	g._sulk(w)
	_lay(w, g.pos + Vector3(-0.4, 0.0, -2.0), g.pos + Vector3(-0.4, 0.0, 2.0))
	var from := w.dogs[0].position
	for i in 2 * SimClock.HZ:
		w.step([InputFrame.make(Vector2.RIGHT)])
	check(w.dogs[0].position.x - from.x > 2.0, "she gets past his shoulder")


func test_the_leash_is_free_of_him_afterwards() -> void:
	var w := _bout("mutt", 1, 3)
	var g := _cat(w)
	var bot := GatBot.new(w)
	while not g.settled() and w.tick < LONGEST:
		w.step([bot.next()])
	check(g.settled(), "settled")
	for _t in 2 * SimClock.HZ:
		w.step([bot.next()])
	check_eq(w.ropes[0].contacts, 0, "nothing holds the leash")
	check(g.bronze, "and he is a statue")


func test_a_bout_replays_to_the_same_end() -> void:
	var a := _bout("mutt")
	var bot := GatBot.new(a)
	var said: Array[InputFrame] = []
	while a.mission.state == MissionSim.State.PLAYING and a.tick < LONGEST:
		said.append(bot.next())
		a.step([said[-1]])
	var b := _bout("mutt")
	for f in said:
		b.step([f])
	check_eq(b.state_hash(), a.state_hash(), "tick for tick")


func test_a_lost_fight_goes_on_from_its_part() -> void:
	var w := _bout("mutt", 1, 2)
	check_eq(w.boss.part(), 2, "part two")
	var bot := GatBot.new(w)
	var first := GatSim.State.WAKE
	while w.mission.state == MissionSim.State.PLAYING and w.tick < LONGEST:
		w.step([bot.next()])
		if first == GatSim.State.WAKE and w.boss.warning() > 0.0:
			first = _cat(w).state
	check_eq(first, GatSim.State.CROUCH, "straight to the pounce")
	check_eq(w.mission.stars(), 3, "and home")


func test_two_pairs_and_wild_input_hold_together() -> void:
	var w := _bout("mutt", 2)
	var r := SimRng.for_system(5, "test-input")
	var inputs: Array[InputFrame] = []
	for t in 60 * SimClock.HZ:
		if t % 40 == 0:
			inputs = []
			for _p in 2:
				var m := Vector2(r.range_float(-1, 1), r.range_float(-1, 1))
				inputs.append(InputFrame.make(m, r.range_int(0, 3)))
		w.step(inputs)
		for h in w.humans:
			if not h.position.is_finite():
				check(false, "a human at %s, tick %d" % [h.position, t])
				return
	check(w.boss.pos.is_finite(), "nobody left the world")


func test_every_state_has_something_to_say() -> void:
	var g := _cat(_bout("mutt"))
	for s: GatSim.State in GatSim.State.values():
		g.state = s
		var quiet := s in [GatSim.State.PROWL, GatSim.State.REST]
		check_eq(BossBanner.gat_hint(g) == "", quiet, "state %d" % s)


## Him at rest, looking west, with your human `off` meters ahead of him.
func _face_off(w: SimWorld, off: float) -> GatSim:
	var g := _cat(w)
	g._look(PI)
	g.pos = Vector3(77.0, g.pos.y, 178.0)
	w.humans[0].start(g.pos + g.facing * off, [] as Array[Vector3])  # stands still
	w.dogs[0].position = w.humans[0].position + Vector3(0.0, 0.0, 1.5)
	w.autopilots[0].enabled = false
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	return g


func _lay(w: SimWorld, a: Vector3, b: Vector3) -> void:
	w.humans[0].position = a
	w.dogs[0].position = b
	var points := w.ropes[0].points
	for k in points.size():
		points[k] = a.lerp(b, float(k) / (points.size() - 1)) + Vector3.UP * 0.6
	w.ropes[0].points = points


static func _pushed(w: SimWorld, at: Vector3) -> Vector3:
	return Collide.push_out_near(w.solid_grid, at, DogSim.RADIUS, DogSim.HEIGHT)


func _idle(w: SimWorld, done: Callable) -> void:
	while not done.call() and w.tick < LONGEST:
		w.step([InputFrame.make(Vector2.ZERO)])


func _cat(w: SimWorld) -> GatSim:
	return w.boss


func _read() -> Array:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(BOUT, r)
	check(r.errors.is_empty(), "the bout loads: %s" % str(r.errors))
	return got


func _bout(kind: String, players := 1, part := 1) -> SimWorld:
	var got := _read()
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, players, lay)
	w.set_dog(0, kind)
	w.start_mission(m, part)
	return w
