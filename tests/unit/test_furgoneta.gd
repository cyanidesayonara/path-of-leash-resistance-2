extends TestCase
## The Fur-goneta (docs/specs/furgoneta.md): where it stands, its body inside
## its collider, and what sets it off.

const LAYOUTS: Array[String] = ["gracia_loop", "badalona"]
const FAR := 40.0  # m
const CLOSE := 3.4  # m from her middle, off her nose


func test_it_stands_in_both_barris_with_its_name_on() -> void:
	for id in LAYOUTS:
		var lay := _layout(id)
		var van := _van(lay.solids)
		check(van != null, "%s has one" % id)
		var both := DogBusiness.Act.SNIFF | DogBusiness.Act.MARK
		check_eq(van.kind.business, both, "a dog can sniff it and mark it")
		var root := Node3D.new()
		Furgoneta.dress(root, van)
		check_eq(root.get_child_count(), 2, "a name on each side")
		for c: Label3D in root.get_children():
			check_eq(c.text, Furgoneta.NAME, "it says who it is")
		root.free()


func test_its_body_fills_its_collider_and_stays_in_it() -> void:
	var van := _van(_layout("gracia_loop").solids)
	var cache: Dictionary[String, Material] = {}
	var box := Furgoneta.mesh(van.half, cache).get_aabb()
	var room := AABB(-van.half, van.half * 2.0).grow(0.01)
	check(room.encloses(box), "%s inside %s" % [box, room])
	for axis in 3:
		check(box.size[axis] > van.half[axis] * 2.0 - 0.3, "axis %d is filled: %s" % [axis, box])


func test_it_sleeps_and_wakes_for_a_dog() -> void:
	var w := SimWorld.new(3, 1, _layout("badalona"))
	var at := _van(w.solids).center
	w.dogs[0].position = at + Vector3.BACK * FAR
	var view := _view(w)
	_draw(view, 60)
	check(is_zero_approx(view.vans[0].awake), "asleep with no dog near")
	check(view.vans[0].lids[0].rotation.x > 1.0, "its lids are down")
	check(not view.vans[0].pupils[0].visible, "nothing looks through them")
	w.dogs[0].position = at + Vector3.BACK * CLOSE
	_draw(view, 60)
	check_near(view.vans[0].awake, 1.0, 0.001, "awake beside one")
	check_eq(view.vans[0].honks, 0, "a dog walking up is no reason to honk")
	view.free()


func test_its_eyes_fade_with_its_body() -> void:
	var lay := _layout("badalona")
	var city := GreyboxBuilder.build(lay)
	var fader := OcclusionFader.new()
	fader.bind(city, lay)
	var view := _view(SimWorld.new(3, 1, lay))
	view.fade_with(fader)
	var at := _van(lay.solids).center
	var eyes: Array[Vector3] = [at + Vector3.BACK * 12.0 + Vector3.UP]
	var targets: Array[Vector3] = [at + Vector3.FORWARD * 6.0]
	for _k in 30:
		fader.update_from(eyes, targets, 0.1)
	var pupil: GeometryInstance3D = view.vans[0].pupils[0]
	check_near(pupil.transparency, OcclusionFader.FADED, 0.02, "gone with the rest")
	fader.free()
	view.free()
	city.free()


func test_a_sniff_honks_once_and_so_does_a_near_bark() -> void:
	var w := SimWorld.new(3, 1, _layout("badalona"))
	var van := _van(w.solids)
	var dog := w.dogs[0]
	dog.position = van.center + Vector3.BACK * CLOSE
	var view := _view(w)
	_draw(view, 5)
	w.business.done[0][w.business.spots.find(van)] |= DogBusiness.Act.SNIFF
	_draw(view, 40)
	check_eq(view.vans[0].honks, 1, "once for the sniff")
	dog.barks = true
	_bark(w, view)
	check_eq(view.vans[0].honks, 2, "and once for the bark")
	dog.position = van.center + Vector3.BACK * FAR
	_bark(w, view)
	check_eq(view.vans[0].honks, 2, "not for one across the street")
	view.free()


## The first dog barks, long enough after whatever came before.
static func _bark(w: SimWorld, view: FurgonetaView) -> void:
	w.dogs[0].breath = 0.0
	w.tick += SimClock.HZ * 5
	view.draw(0.0)
	w.dogs[0].woofs += 1
	w.dogs[0].breath = Barking.AGAIN
	_draw(view, 5)


static func _draw(view: FurgonetaView, times: int) -> void:
	for _k in times:
		view.draw(0.0)


static func _view(w: SimWorld) -> FurgonetaView:
	var view := FurgonetaView.new()
	view.bind(w)
	return view


static func _van(solids: Array[Solid]) -> Solid:
	for s in solids:
		if s.kind.id == Furgoneta.KIND:
			return s
	return null


static func _layout(id: String) -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/%s.json" % id, DataReader.new())
