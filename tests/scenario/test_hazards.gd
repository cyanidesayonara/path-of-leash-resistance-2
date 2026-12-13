extends TestCase
## Hazards on Placa del Sol (docs/specs/hazards.md): a scooter from behind
## is framed >= 1.5 s before contact (camera.md rule 3), a hit fails the
## mission, and dodging a pass counts a near miss.

const TIER := "full"

const LAP := "res://data/missions/plaza_lap.json"


func _world() -> SimWorld:
	var r := DataReader.new()
	var got := MissionFiles.load_mission(LAP, r)
	check_eq(r.errors, [] as Array[String], "plaza lap loads")
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	var m: Mission = got[0]
	w.start_mission(m)
	return w


func test_scooter_from_behind_is_on_screen_before_contact_and_hit_fails_mission() -> void:
	var w := _world()
	# Place dog on Carrer de Maspons in the scooter's lane (z = 41.2), facing east.
	var dog_at := Vector3(24.0, 0.0, 41.2)
	w.dogs[0].position = dog_at
	w.dogs[0].facing = Vector3(1.0, 0.0, 0.0)
	w.humans[0].start(Vector3(24.0, 0.15, 38.5), [] as Array[Vector3])
	w.reset_leash(0)
	var sc := w.hazards.kinds.find(HazardSim.Kind.SCOOTER)
	check(sc >= 0, "found scooter route")
	w.hazards.pause[sc] = 0.0
	w.hazards.seg[sc] = 0
	w.hazards.pos[sc] = Vector3(6.0, 0.0, 41.2)
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	var first_seen := -1.0
	var hit_at := -1.0
	for t in roundi(3.5 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		rig.step_world(w, SimClock.DT, w.hazards.for_camera(w.dogs, w.humans))
		var sec := t * SimClock.DT
		if first_seen < 0.0 and rig.on_screen(w.hazards.pos[sc], 16.0 / 9.0):
			first_seen = sec
		if w.hazards.hits > 0 and hit_at < 0.0:
			hit_at = sec
			break
	check(first_seen >= 0.0, "scooter appeared on screen")
	check(hit_at > 0.0, "scooter hit the dog")
	check(
		hit_at - first_seen >= 1.5,
		"scooter seen >= 1.5 s before contact (%.2f s)" % (hit_at - first_seen)
	)
	check_eq(w.mission.state, MissionSim.State.FAILED, "hazard hit fails the mission")
