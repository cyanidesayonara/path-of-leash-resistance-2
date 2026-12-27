extends TestCase
## The look button (docs/specs/look-at.md): what is offered, how long a look
## lasts, and that the camera shows both the thing and the dog.

const NIGHT := "res://data/missions/badalona_cremada.json"
const DT := 1.0 / 60.0
const HERE := Vector3(100.0, 0.15, 100.0)


func _layout(name: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % name, DataReader.new())


func _id(look: SightLook) -> String:
	return look.what.get("id", "")


## A world with the pair in the middle of Badalona's beach as the drones fly.
func _beach() -> SimWorld:
	var got := MissionFiles.load_mission(NIGHT, DataReader.new())
	var m: Mission = got[0]
	var lay: Layout = got[1]
	var w := SimWorld.new(1, 1, lay)
	w.start_mission(m)
	w.dogs[0].position = m.route[-1] + Vector3(1.0, 0.0, 1.0)
	w.humans[0].position = m.route[-1]
	w.cremada.step(w, SimClock.DT)
	return w


func test_every_landmark_is_in_a_barri_and_has_its_words() -> void:
	var found: Dictionary[String, bool] = {}
	for file in DirAccess.get_files_at("res://data/layouts"):
		if file.ends_with(".json"):
			for s in _layout(file.get_basename()).solids:
				found[s.id] = true
	for id in Sights.LANDMARKS:
		check(found.has(id), "%s stands somewhere" % id)
		check(Words.table().has(Sights.LANDMARKS[id]), "%s is in every language" % id)


func test_a_landmark_is_offered_once_and_only_near_it() -> void:
	var lay := _layout("gotic")
	var w := SimWorld.new(1, 1, lay)
	var look := SightLook.new()
	look.bind(lay)
	var spot := lay.solid("gotic_cathedral")
	var near := Vector3(spot.center.x, 0.15, spot.center.z + spot.half.z + 6.0)
	look.step(w, near + Vector3(0.0, 0.0, 400.0), DT)
	check(look.what.is_empty(), "nothing out of town")
	look.press()
	check(not look.on, "and no button for it")
	look.step(w, near, DT)
	check_eq(_id(look), "gotic_cathedral", "the cathedral, before it")
	look.press()
	look.release()
	look.step(w, near, DT)
	check(look.on, "a tap stays on it")
	look.press()
	look.step(w, near, DT)
	check(not look.on, "till the next")
	check(_id(look) != "gotic_cathedral", "seen is seen")


func test_held_it_lasts_as_long_as_it_is_held() -> void:
	var w := _beach()
	var look := SightLook.new()
	look.step(w, HERE, DT)
	check_eq(_id(look), "drones", "the show")
	look.press()
	for _k in 90:
		look.step(w, HERE, DT)
	check(look.on and look.eased() > 0.99, "there in a second and a half")
	look.release()
	for _k in 40:
		look.step(w, HERE, DT)
	check_eq(look.eased(), 0.0, "and back as soon as it is let go")


func test_one_thing_leads_to_the_next_and_then_it_is_over() -> void:
	var w := _beach()
	var look := SightLook.new()
	look.step(w, HERE, DT)
	look.press()
	look.release()
	w.cremada.fire = CremadaSim.Fire.BURNS
	look.step(w, HERE, DT)
	check_eq(_id(look), "dimoni", "from the drones to the fire")
	check(look.on, "still looking")
	w.cremada.fire = CremadaSim.Fire.ASHES
	look.step(w, HERE, DT)
	check(not look.on, "and back to the walk by itself")


func test_the_thing_and_the_dog_are_both_in_the_picture() -> void:
	var w := _beach()
	for fire: CremadaSim.Fire in [CremadaSim.Fire.SHOW, CremadaSim.Fire.BURNS]:
		w.cremada.fire = fire
		var cam := FollowCamera.new()
		cam.sight.step(w, w.dogs[0].position, DT)
		cam.snap_world(w)
		cam.sight.step(w, cam.rig.pivot, DT)
		cam.sight.snap(true)
		cam.snap_world(w)
		var at: Vector3 = cam.sight.what["at"]
		for p: Vector3 in [at, w.dogs[0].position, w.humans[0].position]:
			var l := cam.transform.affine_inverse() * p
			var up := absf(rad_to_deg(atan2(l.y, -l.z)))
			var side := absf(rad_to_deg(atan2(l.x, -l.z)))
			check(
				l.z < 0.0 and up < 28.0 and side < 40.0, "%s: %.0f up, %.0f aside" % [p, up, side]
			)
		cam.free()
