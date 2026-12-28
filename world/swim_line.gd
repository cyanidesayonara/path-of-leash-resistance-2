class_name SwimLine
extends RefCounted
## The floats that say how far one may swim (docs/specs/swimming.md): a cord from
## a stake on the sand, out, along the sea and in again, round each part of it that
## is open (SwimSea.zones). Drawing only: it is the sim that holds a body inside.

const AFLOAT := preload("res://world/shaders/afloat.gdshader")
const EVERY := 1.25  # m between floats
const BUOY_EVERY := 12.0
const FLOAT := Vector3(0.11, 0.1, 0.17)
const RED := Color("#d2452f")
const WHITE := Color("#f3eee2")
const YELLOW := Color("#e8b02e")
const CORD := Color("#e9dfc6")
const STAKE := Color("#8a6844")


static func add(root: Node3D, sea: SwimSea) -> void:
	var floats: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
	var turned := PackedInt32Array()
	var buoys := PackedVector3Array()
	var still := ToyMesh.new()
	var cache: Dictionary[String, Material] = {}
	var cord := ToyMesh.paint(cache, "cord", CORD, 0.9)
	var wood := ToyMesh.paint(cache, "stake", STAKE, 0.95)
	for zone in sea.zones:
		var corners: Array[Vector2] = [
			Vector2(zone.x, sea.shore),
			Vector2(zone.x, sea.far),
			Vector2(zone.y, sea.far),
			Vector2(zone.y, sea.shore)
		]
		var line := PackedVector3Array()
		for k in 3:
			var from := corners[k]
			var to := corners[k + 1]
			var n := roundi(from.distance_to(to) / EVERY)
			for j in n:
				var at := from.lerp(to, float(j) / n)
				var bed := sea.bed(at.x, at.y)
				var on := Vector3(at.x, maxf(bed, sea.level) + 0.02, at.y)
				line.append(on)
				if bed < sea.level - 0.08:
					floats[turned.size() % 2].append(on)
					turned.append(1 if k == 1 else 0)
			if k == 1:
				var many := maxi(1, roundi(from.distance_to(to) / BUOY_EVERY))
				for j in many + 1:
					var at := from.lerp(to, float(j) / many)
					buoys.append(Vector3(at.x, sea.level, at.y))
		line.append(Vector3(zone.y, sea.sand + 0.02, sea.shore))
		still.tube(cord, line, 0.018, 4)
		for x: float in [zone.x, zone.y]:
			still.cylinder(wood, 0.05, 0.04, 0.8, Vector3(x, sea.sand + 0.4, sea.shore), 7)
	var mi := MeshInstance3D.new()
	mi.name = "SwimCord"
	mi.mesh = still.mesh()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	for tint in 2:
		var ball := ToyMesh.new()
		ball.ball(_paint(RED if tint == 0 else WHITE), 1.0, Vector3.ZERO, FLOAT, 8)
		root.add_child(_many("Floats%d" % tint, ball.mesh(), floats[tint], turned, tint))
	var buoy := ToyMesh.new()
	buoy.ball(_paint(YELLOW), 0.3, Vector3.UP * 0.1, Vector3.ONE, 12)
	buoy.cylinder(_paint(YELLOW), 0.1, 0.07, 0.26, Vector3.UP * 0.46, 8)
	root.add_child(_many("Buoys", buoy.mesh(), buoys, PackedInt32Array(), 0))


## `mesh` at every one of `at`; `turned` says which lie along x, two colors in turn.
static func _many(
	label: String, mesh: Mesh, at: PackedVector3Array, turned: PackedInt32Array, tint: int
) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for k in at.size():
		var i := k * 2 + tint
		var along := i < turned.size() and turned[i] == 1
		MeshSpots.put(mm, k, Transform3D(Basis(Vector3.UP, PI * 0.5 if along else 0.0), at[k]))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = label
	mmi.multimesh = mm
	return mmi


static func _paint(col: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = AFLOAT
	m.set_shader_parameter("paint", col)
	m.set_shader_parameter("heave", 0.03)
	return m
