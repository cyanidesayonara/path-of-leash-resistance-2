extends TestCase
## What fills the streets (docs/specs/street-life.md): each thing fills its
## collider and no more, people who stay come back to where they were, and the
## night's lamps are the ones there are.

const RAVAL := "res://data/layouts/raval.json"
const SLACK := 0.12  # m


func test_every_kind_fills_its_collider() -> void:
	var r := DataReader.new()
	var kinds := LayoutFiles.load_registry(r)
	var cache: Dictionary[String, Material] = {}
	var meshes: Dictionary[String, Mesh] = {}
	for id in StreetLife.KINDS:
		var s := Solid.new()
		s.kind = kinds.get_kind(id)
		s.half = s.kind.size * 0.5
		if s.kind.shape == KindRecord.Shape.POLE:
			s.half = Vector3(s.kind.radius, s.kind.height * 0.5, s.kind.radius)
		for n in 24:
			s.id = "%s %d" % [id, n]
			var box := StreetLife.mesh_for(s, cache, meshes).get_aabb()
			var over := box.end.max(-box.position) - s.half
			check(maxf(over.x, maxf(over.y, over.z)) < SLACK, "%s is inside itself %s" % [id, over])
			check(minf(over.x, over.z) > -0.2, "%s fills it %s" % [id, over])


func test_who_stays_comes_back() -> void:
	var spot: Array[Vector3] = [Vector3(5.0, 0.0, 5.0)]
	var c := CrowdSim.new(
		[
			{"route": spot, "still": CrowdSim.Still.STANDS, "face": Vector3.RIGHT},
			{"route": spot, "still": CrowdSim.Still.SITS, "face": Vector3.RIGHT}
		]
	)
	check_eq(c.minds.startle(c, Vector3(6.0, 0.0, 5.0), 3.0), 1, "only who stands jumps at a bark")
	c.pos[0] = Vector3(4.2, 0.0, 5.0)
	c.minds.mind[0] = CrowdMinds.Mind.OWN
	for _t in SimClock.HZ * 2:
		c.step(SimClock.DT)
	check_eq(c.pos[0], spot[0], "back where they stood")
	check_eq(c.facing[0], Vector3.RIGHT, "looking where they looked")
	check_eq(c.pos[1], spot[0], "and who sits never left")
	var bodies: Array[Vector4] = []
	c.append_bodies(bodies)
	check_eq(bodies.size(), 1, "only the standing person adds a rope body, not the sitter")


func test_the_nearest_lamps_are_lit_for_real() -> void:
	var layout := LayoutFiles.load_layout(RAVAL, DataReader.new())
	var root := GreyboxBuilder.build(layout)
	var glow := NightGlow.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(glow)
	glow.bind(root, layout, BarriStyle.load_id(layout.style, DataReader.new()))
	var lamps := layout.solids.filter(func(s: Solid) -> bool: return s.kind.id == "lamppost")
	check(glow.heads.size() >= lamps.size(), "every lamp glows")
	glow.set_strength(1.0)
	glow.update(glow.heads[0])
	var lit := 0
	var nearest := INF
	for n in glow.get_children():
		if n is OmniLight3D:
			var l: OmniLight3D = n
			if l.light_energy > 0.0:
				lit += 1
				nearest = minf(nearest, l.position.distance_to(glow.heads[0]))
	check(lit >= 1 and lit <= NightGlow.REAL, "%d real lights" % lit)
	check(nearest < 0.5, "one of them where the player is")
	glow.set_strength(0.0)
	for n in glow.get_children():
		check(not (n as Node3D).visible, "nothing of it by day")
	glow.free()
	root.free()
