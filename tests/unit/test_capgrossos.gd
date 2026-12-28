extends TestCase
## The big-heads of the Festa Major (docs/specs/festa-de-gracia.md).

const FESTA := "res://data/missions/festa_de_gracia.json"


func _festa() -> SimWorld:
	var got := MissionFiles.load_mission(FESTA, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	check(w.capgrossos == null, "none on an ordinary day")
	w.start_mission(m)
	return w


## Everybody out of their way, so that only the big-heads move.
func _far(w: SimWorld) -> void:
	w.dogs[0].position = w.gegant.pos + Vector3(60.0, 0.0, 0.0)
	w.humans[0].position = w.gegant.pos + Vector3(62.0, 0.0, 0.0)


func _run(w: SimWorld, seconds: float) -> void:
	for _t in roundi(seconds * SimClock.HZ):
		w.gegant.step(w.dogs, w.humans, [] as Array[RopeSim], SimClock.DT)
		w.capgrossos.step(w, SimClock.DT)


func test_they_skip_round_the_giants_and_through_nobody() -> void:
	var w := _festa()
	_far(w)
	var c := w.capgrossos
	var worst := INF
	var farthest := 0.0
	var went := 0.0
	var in_wall := ""
	for _k in 240:
		var was := c.at[0]
		_run(w, 0.25)
		went += CapgrosSim._flat(was, c.at[0])
		for i in CapgrosSim.COUNT:
			farthest = maxf(farthest, CapgrosSim._flat(c.at[i], w.gegant.pos))
			for whom: Vector3 in [w.gegant.pos, w.gegant.partner]:
				worst = minf(worst, CapgrosSim._flat(c.at[i], whom) - GegantSim.SKIRT_RADIUS)
			for one in w.gegant.band:
				worst = minf(worst, CapgrosSim._flat(c.at[i], one) - GegantSim.PLAYER.x)
			var out := Collide.push_out(w.solid_grid.solids, c.at[i], 0.0, CapgrosSim.TALL)
			if out != c.at[i]:
				in_wall = "%s" % c.at[i]
	check(went > 90.0, "a minute of skipping (%.0f m)" % went)
	check(worst > 0.0, "clear of the skirts and the band (%.2f m)" % worst)
	check(farthest < 8.0, "and never far from them (%.1f m)" % farthest)
	check_eq(in_wall, "", "nor through a wall")


func test_one_goes_after_a_dog_and_a_dog_can_run_away() -> void:
	var w := _festa()
	_far(w)
	var c := w.capgrossos
	w.dogs[0].position = c.at[0] + Vector3(0.0, 0.0, 3.0)
	_run(w, 0.05)
	check_eq(Array(c.state).count(CapgrosSim.State.CHASE), 1, "one broom to a dog")
	_run(w, 2.0)
	check_eq(c.swats[0], 1, "who stands still gets the broom")
	check_eq(Array(c.state).count(CapgrosSim.State.CHASE), 0, "and that is enough of it")
	check(CapgrosSim.CHASE_SPEED < DogSim.SPEED, "but a dog who runs gets away")
	_run(w, 0.5)
	check_eq(c.swats[0], 1, "she is left alone a while")


func test_a_taut_leash_sits_one_down() -> void:
	var w := _festa()
	_far(w)
	var c := w.capgrossos
	var rope := w.ropes[0]
	var across := c.at[1]
	for k in rope.points.size():
		rope.points[k] = across + Vector3(0.3 * (k - 5), 0.4, 0.05)
	rope.stretch = 0.5
	c.step(w, SimClock.DT)
	check_eq(c.tumbles[0], 0, "a slack one does not")
	rope.stretch = 1.0
	c.step(w, SimClock.DT)
	check_eq(c.state[1], CapgrosSim.State.SIT, "a taut one across the shins does")
	check_eq(c.tumbles[0], 1, "once")
	var bodies: Array[Vector4] = []
	c.append_bodies(bodies)
	check_eq(bodies.size(), CapgrosSim.COUNT - 1, "and runs free over the one it sat down")
	w.combos[0].step(w, SimClock.DT)
	check_eq(Array(w.combos[0].tricks), [ComboSim.Trick.TUMBLE], "it is a trick")
	rope.stretch = 0.5
	_run(w, CapgrosSim.SIT_TIME + 0.1)
	check_eq(c.state[1], CapgrosSim.State.SKIP, "up and off again")
	var before := w.state_hash()
	c.tumbles[0] += 1
	check(w.state_hash() != before, "and all of it is in the hash")


func test_the_head_goes_round_when_one_sits_down() -> void:
	var w := _festa()
	_far(w)
	var c := w.capgrossos
	var view := CapgrosView.new()
	view.bind(c)
	check_eq(view.heads.size(), CapgrosSim.COUNT, "a big head each")
	for _k in 60:
		view.before_step(c)
		_run(w, SimClock.DT)
		view.draw(c, 1.0, SimClock.DT)
	for i in CapgrosSim.COUNT:
		check(view.players[i].position.y >= c.at[i].y, "they hop, they do not sink")
		check(absf(view.heads[i].rotation.y) < 0.01, "and look where they go")
	c.state[2] = CapgrosSim.State.SIT
	c.left[2] = 10.0
	for _k in 240:
		view.before_step(c)
		view.draw(c, 1.0, SimClock.DT)
	check(absf(view.heads[2].rotation.y) > 2.5, "back to front")
	check(absf(view.heads[0].rotation.y) < 0.01, "only that one")
	view.free()
