extends TestCase
## Badalona's squares, its park and the dogs' green (docs/specs/badalona.md):
## a dog gets everywhere on her own feet, and the people and dogs there keep to
## their places.

const FROM := Vector3(94.0, 0.15, 30.0)  # Carrer del Mar
## Both ends of every street across, the park's corners and its far path.
const ENDS := {
	"the first side street, west": Vector2(-80.0, 27.8),
	"the first side street, east": Vector2(181.0, 27.8),
	"the second side street, west": Vector2(-80.0, 50.2),
	"the second side street, east": Vector2(181.0, 50.2),
	"the upper street, west": Vector2(-80.0, 3.5),
	"the passage": Vector2(6.0, 66.0),
	"the pines": Vector2(209.0, -30.0),
	"the park's far path": Vector2(209.0, 86.0),
	"the pond": Vector2(196.0, 57.6),
	"the foot of the metro's steps": Vector2(126.0, 33.8),
	"the basketball court": Vector2(-71.0, 16.5),
	"the dogs' green": Vector2(-72.0, 96.0),
}


func _layout() -> Layout:
	return LayoutFiles.load_layout("res://data/layouts/badalona.json", DataReader.new())


func test_everywhere_can_be_walked_to() -> void:
	var lay := _layout()
	var grid := SolidGrid.new(lay.solids)
	var nav := BotNav.new(lay, grid)
	for name: String in ENDS:
		var at: Vector2 = ENDS[name]
		var to := Vector3(at.x, 0.15, at.y)
		to.y = Collide.floor_near(grid, to, 0.15)
		check(not nav.path(FROM, to).is_empty(), "no way to %s" % name)


func test_dogs_on_the_green_stay_on_it_and_dry() -> void:
	var lay := _layout()
	var dogs := LooseDogs.new(LooseDogs.PLACES[1])
	dogs.bind(SimWorld.new(3, 1, lay), lay, [] as Array[String])
	check(dogs.visible, "there are some")
	var on := (lay.anchor("green_play_a") + lay.anchor("green_play_b")) * 0.5
	var green := GroundMesh.rect_of(lay.solid("dogs_green"))
	for k in 60 * 40:
		dogs.draw(1.0 / 60.0, PackedVector3Array([on]))
		for i in 2:
			var p := dogs._at[i]
			if not green.has_point(Vector2(p.x, p.z)) or absf(p.y - on.y) > 0.01:
				check(false, "off the green at %s" % p)
	check_eq(dogs._bodies[0].water, 0.0, "no water there")
	dogs.free()


func test_the_sardana_goes_round_and_lets_her_in() -> void:
	var lay := _layout()
	var ring := SardanaView.new()
	ring.bind(SimWorld.new(3, 1, lay), lay)
	var far := lay.anchor("sardana") + Vector3.RIGHT * 9.0
	ring.draw(0.1, PackedVector3Array([far]))
	var first := ring.at[0]
	var moved := 0.0
	for k in 60 * 40:
		ring.draw(1.0 / 60.0, PackedVector3Array([far]))
		moved = maxf(moved, ring.at[0].distance_to(first))
		var hands := ring.at[0].distance_to(ring.at[1])
		check(hands > 0.95 and hands < 1.15, "hands meet (%.2f m apart)" % hands)
	check(moved > 0.4, "they go round (%.2f m)" % moved)
	var dog := ring.at[3]
	for k in 60:
		ring.draw(1.0 / 60.0, PackedVector3Array([dog]))
	for p in ring.at:
		check(Vector2(p.x - dog.x, p.z - dog.z).length() > 0.7, "they step aside for her")
	ring.free()


## The lines are painted from the first hoop to the other, on the court.
func test_the_hoops_face_each_other_on_the_court() -> void:
	var lay := _layout()
	var court := GroundMesh.rect_of(lay.solid("bad_court"))
	var a := lay.solid("hoop_0")
	var b := lay.solid("hoop_1")
	check_near(b.center.x - a.center.x, TownSquares.COURT.x, 0.01, "as far apart as the lines")
	check(court.size.y > TownSquares.COURT.y, "the court is wide enough")
	check((TownSquares._faces(a) * Vector3.BACK).x > 0.9, "one looks east")
	check((TownSquares._faces(b) * Vector3.BACK).x < -0.9, "the other west")
	for s: Solid in [a, b]:
		check(court.has_point(Vector2(s.center.x, s.center.z)), "%s stands on it" % s.id)


func test_led_to_the_last_square_and_done_they_finish_there() -> void:
	# found by the bots: led through the whole list early, they set off for a
	# corner far behind and walked into a house until the time ran out
	var r := DataReader.new()
	var got := MissionFiles.load_mission("res://data/missions/badalona_places.json", r)
	var mission: Mission = got[0]
	var w := SimWorld.new(1, 1, LayoutFiles.load_layout("res://data/layouts/badalona.json", r))
	w.start_mission(mission)
	var human := w.humans[0]
	var eyes := WayRound.new(w.solid_grid)
	human.position = Vector3(-47.0, human.position.y, 19.0)
	human.next = 9
	for k in WayRound.LOST * 2:
		eyes.step(human, WayRound.EVERY * k, true)
	check(human.next >= human.route.size() - 3, "on to a corner of the square (%d)" % human.next)


func test_a_snapped_leash_takes_nobody_under_the_steps() -> void:
	# found by the bots: 1.3 m in one tick up the underpass, and their feet
	# skipped three steps and stayed on the floor under the promenade for good
	var w := SimWorld.new(1, 1, _layout())
	var foot := Vector3(94.0, -2.51, 109.8)
	var up := Vector3.BACK * 1.4
	w.humans[0].position = foot
	w._cap_body(null, w.humans[0], up, 1.4)
	w.dogs[0].position = foot
	w._cap_body(w.dogs[0], null, up, 1.4)
	for at: Vector3 in [w.humans[0].position, w.dogs[0].position]:
		check(at.z > 110.8, "pulled up the steps (%.2f)" % at.z)
		check(Collide.buried(w.solids, at) < 0.01, "and on top of them (%.2f)" % at.y)
