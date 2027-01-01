extends TestCase
## Backlog T15: what is drawn matches what blocks, both ways, for every
## prop kind in every barri style, not only the props today's layouts
## happen to place (LayoutAudit.dressing_inside, LayoutAudit.collider_drawn).

const STREET := "res://data/layouts/test_street.json"
## Props are not yawed and barriers run along x: the rules measure in each
## solid's own frame, so a turn changes nothing they read.
## Props built only for some ids or variants (BarcelonaDressing,
## StreetFurniture, BarriTrees): each is placed once per style as well.
const SPECIAL_IDS: Dictionary[String, Array] = {
	"bench": ["trencadis_bench_t"], "kiosk": ["vila_clock_kiosk"]
}
const SPACING := 8.0  # m between props in the test row
## A low fence and a wall taller than a standing human.
const BARRIER_HEIGHTS: Array[float] = [1.0, 2.4]


func test_every_layout_draws_what_blocks_both_ways() -> void:
	for f in DirAccess.get_files_at("res://data/layouts"):
		var lay := LayoutFiles.load_layout("res://data/layouts/" + f, DataReader.new())
		var root := GreyboxBuilder.build(lay)
		check_eq(LayoutAudit.dressing_inside(lay, root), [] as Array[String], "%s: inside" % f)
		check_eq(LayoutAudit.collider_drawn(lay, root), [] as Array[String], "%s: drawn" % f)
		root.free()


func test_every_kind_and_variant_in_every_style_draws_what_blocks() -> void:
	var r := DataReader.new()
	var reg := LayoutFiles.load_registry(r)
	check_eq(r.errors, [] as Array[String], "the registry reads")
	var styles := DirAccess.get_files_at(BarriStyle.DIR)
	check(styles.size() >= 7, "every barri style is tried")
	var kinds_seen: Dictionary[String, bool] = {}
	for style_file in styles:
		var style_id := style_file.get_basename()
		var doc := _row(reg, style_id)
		var lr := DataReader.new()
		var lay := Layout.from_dict(doc, reg, lr)
		check_eq(lr.errors, [] as Array[String], "%s: the test row reads" % style_id)
		var root := GreyboxBuilder.build(lay)
		check_eq(LayoutAudit.dressing_inside(lay, root), [] as Array[String], style_id)
		check_eq(LayoutAudit.collider_drawn(lay, root), [] as Array[String], style_id)
		for s in lay.solids:
			kinds_seen[s.kind.id] = true
		root.free()
	for kind: KindRecord in reg.kinds.values():
		if kind.is_solid() and kind.shape != KindRecord.Shape.GROUND and kind.id != "building":
			check(kinds_seen.has(kind.id), "kind %s is in the test row" % kind.id)


func test_a_post_drawn_thinner_than_its_collider_is_caught() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, root), [] as Array[String], "the street is clean first")
	var bin: Node3D = root.get_node("bin_1")
	for c in bin.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).scale = Vector3(0.2, 1.0, 0.2)
	var problems := LayoutAudit.audit(lay, root)
	check(
		_any(problems, "bin_1 (bin): its collider reaches"), "a bin drawn a fifth as wide is caught"
	)
	root.free()


func test_the_solids_own_mesh_counts_as_dressing() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var bin: Node3D = root.get_node("bin_1")
	for c in bin.get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):
			(c as MeshInstance3D).scale = Vector3(3.0, 1.0, 3.0)
	var problems := LayoutAudit.dressing_inside(lay, root)
	check(_any(problems, "bin_1 (bin): dressing"), "a bin's own mesh drawn wide is caught")
	root.free()


## One district in `style_id` with every solid kind once, every variant and
## special id of it once more: props in a row, barriers and bars beside it.
func _row(reg: Registry, style_id: String) -> Dictionary:
	var props: Array = []
	var barriers: Array = []
	var x := 4.0
	for kind: KindRecord in reg.kinds.values():
		if not kind.is_solid() or kind.shape == KindRecord.Shape.GROUND or kind.id == "building":
			continue
		var variants: Array[String] = []
		match kind.id:
			"tree":
				variants.append_array(BarriStyle.TREES)
			"lamppost":
				variants.append("gaudi")
			"container":
				for stream: String in StreetFurniture.STREAMS:
					variants.append(stream)
		## [id, variant]: the plain kind, each variant, each special id.
		## Two plain ids: dressing picks some parts by the id's hash (a cafe
		## table's umbrella, a lamp's arm).
		var entries: Array[Array] = [["%s_0" % kind.id, ""], ["%s_b" % kind.id, ""]]
		for i in variants.size():
			entries.append(["%s_%d" % [kind.id, i + 1], variants[i]])
		for id: Variant in SPECIAL_IDS.get(kind.id, []):
			entries.append([str(id), ""])
		for entry in entries:
			var pid: String = entry[0]
			var variant: String = entry[1]
			var p := {"id": pid, "kind": kind.id, "x": x, "z": 0.0}
			if variant != "":
				p["variant"] = variant
			match kind.shape:
				KindRecord.Shape.BAR:
					p["to"] = [x + 3.0, 0.0]
					props.append(p)
				KindRecord.Shape.BOX when kind.size == Vector3.ZERO:
					for h: float in BARRIER_HEIGHTS:
						barriers.append(
							{
								"id": "%s_%.1f" % [pid, h],
								"kind": kind.id,
								"points": [[x, 6.0], [x + 4.0, 6.0]],
								"height": h
							}
						)
						x += SPACING
				_:
					props.append(p)
			x += SPACING
	var bounds := {"x0": 0, "x1": x + SPACING, "z0": -10, "z1": 10}
	return {
		"manifest":
		{
			"version": 2,
			"units": "meters",
			"worldBounds": bounds,
			"seaLevel": -2,
			"groundY": 0,
			"style": style_id,
			"tracks": [],
			"districtRefs": []
		},
		"districts":
		[
			{
				"id": "row",
				"label": "Every kind",
				"bounds": bounds,
				"surfaces": [],
				"roads": [],
				"parcels": [],
				"barriers": barriers,
				"crossings": [],
				"props": props,
				"anchors": []
			}
		]
	}


func _any(lines: Array[String], needle: String) -> bool:
	for line in lines:
		if line.contains(needle):
			return true
	return false


func test_a_drawing_off_to_one_side_is_caught() -> void:
	var lay := LayoutFiles.load_layout(STREET, DataReader.new())
	var root := GreyboxBuilder.build(lay)
	var bench: Node3D = root.get_node("bench_plaza")
	for c in bench.get_children():
		if c is MeshInstance3D:
			var mi: MeshInstance3D = c
			mi.scale = Vector3(0.5, 1.0, 1.0)
			mi.position.x += 0.45
	var problems := LayoutAudit.collider_drawn(lay, root)
	check(
		_any(problems, "bench_plaza (bench): its collider reaches"),
		"a bench drawn on one half of its collider is caught"
	)
	root.free()


## Bars were skipped before T15: a handrail drawn short of its collider and
## one drawn past it are both caught, and so is a collider built upright.
func test_a_bar_is_checked_both_ways() -> void:
	var r := DataReader.new()
	var reg := LayoutFiles.load_registry(r)
	var doc := _row(reg, "gracia")
	var lay := Layout.from_dict(doc, reg, r)
	var root := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, root), [] as Array[String], "the row is clean first")
	var rail: Node3D = root.get_node("handrail_0")
	var mesh: MeshInstance3D = null
	for c in rail.get_children():
		if c is MeshInstance3D and c.has_meta(GreyboxBuilder.META):  # not its posts
			mesh = c
	mesh.scale = Vector3(1.0, 0.5, 1.0)
	check(
		_any(LayoutAudit.collider_drawn(lay, root), "handrail_0 (handrail): its collider reaches"),
		"a handrail drawn half its length"
	)
	mesh.scale = Vector3(1.0, 1.5, 1.0)
	check(
		_any(LayoutAudit.dressing_inside(lay, root), "handrail_0 (handrail): dressing"),
		"a handrail drawn past its ends"
	)
	mesh.scale = Vector3.ONE
	for c in rail.get_children():
		if c is StaticBody3D:
			for cs in c.get_children():
				(cs as CollisionShape3D).transform = Transform3D.IDENTITY
	check(
		_any(LayoutAudit.collider_drawn(lay, root), "handrail_0 (handrail): its built collider"),
		"a bar's collider left upright"
	)
	root.free()
