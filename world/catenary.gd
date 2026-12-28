class_name Catenary
extends RefCounted
## The wires a coast line's trains run under (docs/specs/badalona.md): a dark
## mast every so often on the town's side of the walls, an arm out over both
## tracks, and a contact wire hung from the one that carries it. Inside the
## line's own walls, so nobody can walk into any of it.

const LINE := ["bank_", "deck_"]  # the solids the line is made of
const EVERY := 27.0  # m
const FIRST := 9.0  # m in from the line's end
const MAST := Vector2(0.12, 6.3)  # m
const ARM := 5.7  # m up
const WIRE := 4.55  # m over the ground: over the trains, under the footbridge
const CARRIER := 5.35
const SAG := 0.55
const PAST := 100.0  # m the wires run on for, out into the haze
const DROPS := 5  # between two masts
const CLEAR := 1.5  # m from a footbridge
const DARK := Color("#3a3f48")
const PALE := Color("#c8beb0")


static func add(root: Node3D, layout: Layout) -> void:
	var line := Rect2()
	for s in layout.solids:
		if LINE.any(s.id.begins_with) and s.kind.id.begins_with("rail_"):
			var at := GreyboxBuilder.footprint(s)
			line = at if not line.has_area() else line.merge(at)
	if not line.has_area():
		return
	var over: Array[Rect2] = []
	for s in layout.solids:
		if s.kind.id == "deck":
			over.append(GreyboxBuilder.footprint(s).grow(CLEAR))
	var masts := PackedFloat64Array()
	var n := maxi(2, roundi((line.size.x - FIRST * 2.0) / EVERY) + 1)
	for k in n:
		var x := lerpf(line.position.x + FIRST, line.end.x - FIRST, k / float(n - 1))
		for r in over:
			if r.has_point(Vector2(x, line.get_center().y)):
				x = r.end.x
		masts.append(x)
	root.add_child(_node("CatenaryMasts", _masts(masts, line), layout.ground_y, true))
	root.add_child(_node("CatenaryWires", _wires(masts, line), layout.ground_y, false))


static func _node(named: String, mesh: Mesh, y: float, shades: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = named
	mi.mesh = mesh
	mi.position.y = y
	if not shades:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _masts(at: PackedFloat64Array, line: Rect2) -> ArrayMesh:
	var t := ToyMesh.new()
	var iron := ToyMesh.paint({}, "iron", DARK, 0.55, 0.4)
	var clay := ToyMesh.paint({}, "clay", PALE, 0.4)
	var z := line.position.y + CoastFurniture.LINE_WALL + MAST.x
	var mid := line.get_center().y
	for x in at:
		t.box(iron, Vector3(MAST.x, MAST.y, MAST.x * 1.8), Vector3(x, MAST.y * 0.5, z))
		var far := mid + CoastFurniture.TRACKS[1]
		var end := Vector3(x, ARM, far + 0.3)
		t.tube(iron, PackedVector3Array([Vector3(x, ARM, z), end]), 0.045, 5)
		t.tube(iron, PackedVector3Array([Vector3(x, MAST.y - 0.05, z), end]), 0.025, 4)
		for track in CoastFurniture.TRACKS:
			var hung := Vector3(x, CARRIER, mid + track)
			t.tube(iron, PackedVector3Array([Vector3(x, ARM, mid + track), hung]), 0.03, 4)
			t.cylinder(clay, 0.07, 0.05, 0.2, Vector3(x, CARRIER + 0.18, mid + track), 6)
			t.tube(iron, PackedVector3Array([hung, Vector3(x, WIRE, mid + track)]), 0.02, 4)
		t.box(iron, Vector3(0.24, 0.9, 0.24), Vector3(x + 0.26, 3.4, z))  # its weights  # coord-ok
	return t.mesh()


static func _wires(at: PackedFloat64Array, line: Rect2) -> ArrayMesh:
	var t := ToyMesh.new()
	var iron := ToyMesh.paint({}, "wire", DARK, 0.6, 0.3)
	var mid := line.get_center().y
	var spots := PackedFloat64Array([line.position.x - PAST])
	spots.append_array(at)
	spots.append(line.end.x + PAST)
	for track in CoastFurniture.TRACKS:
		var z := mid + track
		var from := Vector3(spots[0], WIRE, z)
		t.tube(iron, PackedVector3Array([from, Vector3(spots[-1], WIRE, z)]), 0.016, 3)
		for i in range(1, spots.size()):
			var carrier := PackedVector3Array()
			for k in DROPS + 2:
				var u := k / float(DROPS + 1)
				var y := CARRIER - SAG * 4.0 * u * (1.0 - u)
				carrier.append(Vector3(lerpf(spots[i - 1], spots[i], u), y, z))
			t.tube(iron, carrier, 0.013, 3)
			for k in range(1, DROPS + 1):
				var low := Vector3(carrier[k].x, WIRE, z)
				t.tube(iron, PackedVector3Array([carrier[k], low]), 0.008, 3)
	return t.mesh()
