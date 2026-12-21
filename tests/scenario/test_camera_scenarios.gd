extends TestCase
## The six camera scenario tests from docs/specs/camera.md (Automated tests):
## 1. Circle a pole 5 times: total auto yaw < 90 deg, peak speed < 60 deg/s, jerk < 2000 deg/s^3.
## 2. Whirl 3 s then fling: 0 yaw in whirl, pole+human on screen, flung human on screen < 0.5 s.
## 3. 90-degree corners in a 6 m street: dog hidden <= 0.25 s, >= 97% of 7 points visible.
## 4. Run under balconies: spring arm never below 70% of target length.
## 5. Scooter from behind at 6 m/s: on screen >= 1.5 s before contact.
## 6. Two pairs split and merge: <= 1 split change per 2 s, control frame turn <= 10 deg on merge.

const TIER := "full"  # a few seconds: the fast tier stays under 30 s

const STREET := "res://data/layouts/test_street.json"
const SIDEWALK_Y := 0.15
const ASPECT := 16.0 / 9.0
const FRAME_DT := 1.0 / 60.0
## How far the view turns when the split merges, in test 6.
const MERGE_YAW_JUMP := 0.7  # rad, 40 degrees


func test_1_circle_a_pole_five_times_keeps_yaw_calm() -> void:
	var w := _world(1)
	var lamp := _solid(w, "lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	w.humans[0].start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), [] as Array[Vector3])
	w.dogs[0].position = c + Vector3(0.0, 0.0, 1.0)
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	var total_yaw := 0.0
	var peak_vel := 0.0
	var peak_jerk := 0.0
	var prev_yaw := rig.yaw
	var prev_vel := 0.0
	var prev_acc := 0.0
	var swept := 0.0
	var last_ang := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
	var ticks := 0
	while absf(swept) < TAU * 5.0 and ticks < roundi(14.0 * SimClock.HZ):
		var to := w.dogs[0].position - c
		var flat := Vector2(to.x, to.z)
		var move := (
			(Vector2(-to.z, to.x).normalized() + flat.normalized() * (1.0 - flat.length()) * 2.0)
			. limit_length(1.0)
		)
		w.step([InputFrame.make(move)])
		ticks += 1
		var now_ang := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
		swept += wrapf(now_ang - last_ang, -PI, PI)
		last_ang = now_ang
		if ticks % 2 == 0:
			rig.step_world(w, FRAME_DT)
			var dy := wrapf(rig.yaw - prev_yaw, -PI, PI)
			var vel := dy / FRAME_DT
			var acc := (vel - prev_vel) / FRAME_DT
			var jerk := (acc - prev_acc) / FRAME_DT
			total_yaw += absf(dy)
			peak_vel = maxf(peak_vel, absf(vel))
			if ticks > 6:
				peak_jerk = maxf(peak_jerk, absf(jerk))
			prev_yaw = rig.yaw
			prev_vel = vel
			prev_acc = acc
	check(absf(swept) >= TAU * 4.5, "completed ~5 laps (%.2f)" % (absf(swept) / TAU))
	check(
		rad_to_deg(total_yaw) < 90.0,
		"total auto yaw under 90 deg (%.1f deg)" % rad_to_deg(total_yaw)
	)
	check(
		rad_to_deg(peak_vel) < 60.0,
		"peak auto yaw speed under 60 deg/s (%.1f deg/s)" % rad_to_deg(peak_vel)
	)
	check(
		rad_to_deg(peak_jerk) < 2000.0,
		"peak angular jerk under 2000 deg/s^3 (%.0f)" % rad_to_deg(peak_jerk)
	)


func test_2_whirl_freezes_yaw_and_keeps_pole_and_flung_human_on_screen() -> void:
	var w := _world(1)
	var lamp := _solid(w, "lamp_s1")
	var c := Vector3(lamp.center.x, SIDEWALK_Y, lamp.center.z)
	w.humans[0].start(Vector3(c.x - 3.0, SIDEWALK_Y, c.z + 1.0), [] as Array[Vector3])
	w.dogs[0].position = c + Vector3(0.0, 0.0, 1.0)
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	var swept := 0.0
	var last_ang := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
	var whirl_yaw := 0.0
	var whirl_yaw_ref := NAN
	var whirl_frames := 0
	var both_visible := true
	var flung_seen_delay := INF
	var flung_still_visible := false
	var fling_time := -1.0
	for t in roundi(10.0 * SimClock.HZ):
		var move := Vector2(1.0, 0.0)
		if absf(swept) < TAU * 1.5 and w.whirls[0].state == WhirlSim.State.IDLE:
			var to := w.dogs[0].position - c
			var flat := Vector2(to.x, to.z)
			move = (
				(
					Vector2(-to.z, to.x).normalized()
					+ flat.normalized() * (1.0 - flat.length()) * 2.0
				)
				. limit_length(1.0)
			)
		w.step([InputFrame.make(move)])
		var now_ang := atan2(w.dogs[0].position.z - c.z, w.dogs[0].position.x - c.x)
		swept += wrapf(now_ang - last_ang, -PI, PI)
		last_ang = now_ang
		if t % 2 == 0:
			rig.step_world(w, FRAME_DT)
			if w.whirls[0].state == WhirlSim.State.WHIRLING:
				whirl_frames += 1
				if is_nan(whirl_yaw_ref):
					whirl_yaw_ref = rig.yaw
				whirl_yaw = maxf(whirl_yaw, absf(wrapf(rig.yaw - whirl_yaw_ref, -PI, PI)))
				if not (rig.on_screen(c, ASPECT) and rig.on_screen(w.humans[0].position, ASPECT)):
					both_visible = false
			elif w.whirls[0].state == WhirlSim.State.FLUNG:
				if fling_time < 0.0:
					fling_time = 0.0
				else:
					fling_time += FRAME_DT
				if rig.on_screen(w.humans[0].position, ASPECT):
					flung_seen_delay = minf(flung_seen_delay, fling_time)
					flung_still_visible = true
	check(whirl_frames > 10, "observed whirl frames (%d)" % whirl_frames)
	check(rad_to_deg(whirl_yaw) < 0.5, "no yaw change in whirl (%.2f deg)" % rad_to_deg(whirl_yaw))
	check(both_visible, "human and pole stayed on screen every whirl frame")
	check(flung_seen_delay <= 0.5, "flung human on screen within 0.5 s (%.2f s)" % flung_seen_delay)
	check(flung_still_visible, "flung human remained on screen")


func test_3_ninety_degree_corners_keep_dog_and_seven_points_visible() -> void:
	var w := _world(1)
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	# Walk east down the 6 m street then turn 90 degrees south into the plaza, then west.
	var total_pts := 0
	var visible_pts := 0
	var hidden_run := 0.0
	var max_hidden := 0.0
	for t in roundi(8.0 * SimClock.HZ):
		var move := Vector2(1.0, 0.0)
		if t > 360 and t <= 660:
			move = Vector2(0.0, 1.0)
		elif t > 660:
			move = Vector2(-1.0, 0.0)
		w.step([InputFrame.make(move)])
		if t % 2 == 0:
			rig.step_world(w, FRAME_DT)
			var pts := CameraRig.sample_points(w.dogs[0], w.humans[0], w.ropes[0])
			var dog_vis := (
				rig.on_screen(pts[0], ASPECT)
				and not CameraRig.occluded_by_solid(rig.position, pts[0], w.solids)
			)
			if not dog_vis:
				hidden_run += FRAME_DT
				max_hidden = maxf(max_hidden, hidden_run)
			else:
				hidden_run = 0.0
			for p in pts:
				total_pts += 1
				if (
					rig.on_screen(p, ASPECT)
					and not CameraRig.occluded_by_solid(rig.position, p, w.solids)
				):
					visible_pts += 1
	var vis_ratio := float(visible_pts) / maxf(total_pts, 1.0)
	check(max_hidden <= 0.25, "dog hidden at most 0.25 s (%.2f s)" % max_hidden)
	check(vis_ratio >= 0.97, "at least 97%% of 7 points visible (%.1f%%)" % (vis_ratio * 100.0))


func test_4_running_under_fadeable_balconies_never_collapses_spring_arm() -> void:
	var w := _world(1)
	# Add a fadeable balcony overhead along the sidewalk.
	var k := KindRecord.new()
	k.id = "balcony"
	k.shape = KindRecord.Shape.BOX
	k.body = KindRecord.Body.SOLID
	k.camera_fade = true
	var balcony := Solid.make(
		"balcony_1", k, "test_street", Vector3(12.0, 3.5, 4.5), Vector3(8.0, 0.2, 2.5)
	)
	w.solids.append(balcony)
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	var min_ratio := 1.0
	for t in roundi(4.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2(1.0, 0.0))])
		if t % 2 == 0:
			rig.step_world(w, FRAME_DT)
			if rig.target_distance > 0.1:
				min_ratio = minf(min_ratio, rig.arm_distance / rig.target_distance)
	check(min_ratio >= 0.7, "spring arm stays >= 70%% under balconies (%.2f)" % min_ratio)


func test_5_scooter_from_behind_is_on_screen_at_least_1_5_s_before_contact() -> void:
	var w := _world(1)
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	# Scooter starts 18 m west of the dog, approaching east at 6 m/s (3 s to contact).
	var scooter := w.dogs[0].position + Vector3(-18.0, 0.5, 0.0)
	var scooter_vel := Vector3(6.0, 0.0, 0.0)
	var first_seen := -1.0
	var contact_time := -1.0
	for f in roundi(4.0 / FRAME_DT):
		var t := f * FRAME_DT
		scooter += scooter_vel * FRAME_DT
		var to_dog := w.dogs[0].position - scooter
		var dist := Vector2(to_dog.x, to_dog.z).length()
		var ttc := dist / scooter_vel.length()
		var hazards: Array[Vector4] = []
		if dist < 15.0 and ttc < 2.5:
			hazards.append(Vector4(scooter.x, scooter.y, scooter.z, ttc))
		rig.step_world(w, FRAME_DT, hazards)
		if first_seen < 0.0 and rig.on_screen(scooter, ASPECT):
			first_seen = t
		if contact_time < 0.0 and dist < 0.6:
			contact_time = t
			break
	check(first_seen >= 0.0 and contact_time > first_seen, "scooter seen before contact")
	var warning := contact_time - first_seen
	check(warning >= 1.5, "scooter on screen %.2f s before contact (>= 1.5 s)" % warning)


func test_6_two_pairs_split_and_merge_stays_calm() -> void:
	var w := _world(2)
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.STREET)
	rig.snap_world(w)
	var cf0 := ControlFrame.new()
	var cf1 := ControlFrame.new()
	var prev_split := rig.split
	var last_change := -10.0
	var min_gap := INF
	var changes := 0
	var max_merge_turn := 0.0
	for f in roundi(12.0 / FRAME_DT):
		var t := f * FRAME_DT
		# Oscillate pair 1's separation across the 22 m split boundary (18 m <-> 27 m).
		var sep := 22.5 + sin(t * 1.4) * 5.0
		w.dogs[0].position = Vector3(10.0, SIDEWALK_Y, 4.5)
		w.humans[0].position = Vector3(8.0, SIDEWALK_Y, 4.5)
		w.dogs[1].position = Vector3(10.0 + sep, SIDEWALK_Y, 4.5)
		w.humans[1].position = Vector3(8.0 + sep, SIDEWALK_Y, 4.5)
		var yaw0_before := cf0.current_yaw()
		var yaw1_before := cf1.current_yaw()
		rig.step_world(w, FRAME_DT)
		if prev_split and not rig.split:
			# The halves' yaw is not the shared camera's: merging turns the view,
			# and a held stick must keep its direction through it.
			rig.yaw = wrapf(rig.yaw + MERGE_YAW_JUMP, -PI, PI)
		cf0.to_world(Vector2(1.0, 0.0), rig.yaw, FRAME_DT)
		cf1.to_world(Vector2(-1.0, 0.0), rig.yaw, FRAME_DT)
		if rig.split != prev_split:
			changes += 1
			min_gap = minf(min_gap, t - last_change)
			last_change = t
			if not rig.split:
				max_merge_turn = maxf(
					max_merge_turn, absf(wrapf(cf0.current_yaw() - yaw0_before, -PI, PI))
				)
				max_merge_turn = maxf(
					max_merge_turn, absf(wrapf(cf1.current_yaw() - yaw1_before, -PI, PI))
				)
			prev_split = rig.split
	check(changes >= 2, "exercised real split and merge (%d changes)" % changes)
	check(min_gap >= 2.0, "at most one split change per 2 s (min gap %.2f s)" % min_gap)
	check(
		rad_to_deg(max_merge_turn) <= 10.0,
		"control frame turns <= 10 deg on merge (%.2f deg)" % rad_to_deg(max_merge_turn)
	)


## Soak seed 9, one pair, tick 10845: a bollard behind the pivot crossed the
## arm's first meter, the arm pulled in to 1.5 m and the dog left the frame.
func test_a_bollard_by_the_pivot_never_pulls_the_arm_in() -> void:
	var w := _world(1)
	var b := _solid(w, "bollard_1")
	var dog := Vector3(b.center.x - 0.6, SIDEWALK_Y, b.center.z - 0.35)
	w.dogs[0].position = dog
	w.humans[0].start(
		Vector3(b.center.x + 0.8, SIDEWALK_Y, b.center.z - 0.35), [] as Array[Vector3]
	)
	w.ropes[0].reset(w.dogs[0].collar(), w.humans[0].hand())
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.FOLLOW)
	rig.snap_world(w)
	var min_ratio := INF
	var off := 0
	for t in roundi(1.0 * SimClock.HZ):
		w.step([InputFrame.make(Vector2.ZERO)])
		if t % 2 == 0:
			rig.step_world(w, FRAME_DT)
			min_ratio = minf(min_ratio, rig.arm_distance / rig.target_distance)
			if not rig.on_screen(w.dogs[0].position, ASPECT):
				off += 1
	check(min_ratio >= 0.95, "the arm goes over the bollard (%.2f of its length)" % min_ratio)
	check_eq(off, 0, "the dog stays on screen")


## Soak seed 47, two pairs, tick 11613: one dog walking off down the view,
## the street camera's zoom fitted a ground circle and the near dog dropped
## below the frame.
func test_the_shared_street_camera_frames_pairs_apart_along_the_view() -> void:
	var w := _world(2)
	var spots: Array[Vector3] = [
		Vector3(26.2, SIDEWALK_Y, -5.7),
		Vector3(22.2, SIDEWALK_Y, 7.0),
		Vector3(25.5, 0.0, -4.0),
		Vector3(22.5, 0.0, 6.5),
	]
	for i in 2:
		w.dogs[i].position = spots[i]
		w.humans[i].start(spots[2 + i], [] as Array[Vector3])
		w.ropes[i].reset(w.dogs[i].collar(), w.humans[i].hand())
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.STREET)
	rig.snap_world(w)
	var off := 0
	# Dog 1 walks on down the view, towards the camera, until 19 m apart.
	var inputs: Array[InputFrame] = [
		InputFrame.make(Vector2.ZERO), InputFrame.make(Vector2(0.0, 0.3))
	]
	for t in roundi(4.0 * SimClock.HZ):
		if w.dogs[1].position.z > w.dogs[0].position.z + 19.0:
			inputs[1] = InputFrame.make(Vector2.ZERO)
		w.step(inputs)
		if t % 2 == 0:
			rig.step_world(w, FRAME_DT)
			for d in w.dogs:
				if not rig.on_screen(d.position, ASPECT):
					off += 1
	check(not rig.split, "one shared screen")
	check_eq(off, 0, "both dogs on screen")


## Review of the soak branch: the shared camera read pair 0 only, so pair 1's
## whirl and fling never framed the pole or the flung human.
func test_the_shared_camera_frames_the_second_pair_whirl_and_fling() -> void:
	var w := _world(2)
	var lamp := _solid(w, "lamp_s1")
	var pole := -1
	for k in w.rope_obstacles.size():
		var o := w.rope_obstacles.center[k]
		if o.distance_to(Vector2(lamp.center.x, lamp.center.z)) < 0.05:
			pole = k
	check(pole >= 0, "the lamppost is a rope obstacle")
	var rig := CameraRig.new()
	rig.set_mode(CameraRig.Mode.STREET)
	rig.snap_world(w)
	w.whirls[1].state = WhirlSim.State.WHIRLING
	w.whirls[1].pole_id = pole
	var info := rig._detect_pole_mode(w)
	var active: bool = info["active"]
	var whirling: bool = info["whirling"]
	check(active and whirling, "pair 1's whirl is pole mode")
	var at: Vector3 = info["pole"]
	check(Vector2(at.x, at.z).distance_to(w.rope_obstacles.center[pole]) < 1e-4, "round its pole")
	w.whirls[1].state = WhirlSim.State.FLUNG
	rig._step_fling_weights(w, FRAME_DT)
	check(rig._fling_weights[1] == 1.0, "pair 1's flung human weighs in")
	check(rig._fling_weights[0] == 0.0, "pair 0's does not")


func _solid(w: SimWorld, id: String) -> Solid:
	for s in w.solids:
		if s.id == id:
			return s
	return null


func _world(players: int) -> SimWorld:
	var r := DataReader.new()
	var lay := LayoutFiles.load_layout(STREET, r)
	check_eq(r.errors, [] as Array[String], "layout loads")
	return SimWorld.new(1, players, lay)
