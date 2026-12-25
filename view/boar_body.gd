class_name BoarBody
extends Node3D
## A wild boar of Collserola (docs/specs/collserola.md): all shoulders, a ridge
## of bristles along the back, a wedge of a head with a wet disc at the end of
## it, and legs much too small for the rest. The young are striped. Faces -z.

const COAT := Color("#5a4a3d")
const DARK := Color("#3a302a")
const BRISTLE := Color("#2c2622")
const SNOUT := Color("#c78d82")
const TUSK := Color("#efe6cf")
const HOOF := Color("#241f1c")
const YOUNG_COAT := Color("#a9794a")
const STRIPE := Color("#e2c795")
const EYE := Color("#141210")
const HIP := 0.44  # m, where a leg hangs from
const YOUNG_SIZE := 0.46
const BRISTLES := 13

var head: Node3D
var tail: Node3D
var legs: Array[Node3D] = []


func build(young: bool) -> void:
	var cache: Dictionary[String, Material] = {}
	var coat := ToyMesh.paint(cache, "coat", YOUNG_COAT if young else COAT, 0.95)
	var dark := ToyMesh.paint(cache, "dark", COAT if young else DARK, 0.95)
	var body := ToyMesh.new()
	body.ball(coat, 0.31, Vector3(0.0, 0.62, -0.2), Vector3(0.92, 1.06, 1.12), 16)
	body.ball(coat, 0.27, Vector3(0.0, 0.57, 0.14), Vector3(0.92, 1.0, 1.2), 16)
	body.ball(coat, 0.23, Vector3(0.0, 0.56, 0.38), Vector3(0.9, 0.98, 1.0), 14)
	body.ball(dark, 0.24, Vector3(0.0, 0.46, 0.05), Vector3(0.84, 0.72, 1.7), 14)
	if young:
		_stripes(body, ToyMesh.paint(cache, "stripe", STRIPE, 0.95))
	else:
		_ridge(body, ToyMesh.paint(cache, "bristle", BRISTLE, 1.0))
	_hang(self, body.mesh(), Vector3.ZERO)
	head = _hang(self, _head(cache, coat, dark, young), Vector3(0.0, 0.64, -0.46))
	tail = _hang(self, _tail(dark), Vector3(0.0, 0.66, 0.6))
	for at: Vector2 in [
		Vector2(-0.15, -0.26), Vector2(0.15, -0.26), Vector2(-0.14, 0.38), Vector2(0.14, 0.38)
	]:
		var leg := ToyMesh.new()
		var hoof := ToyMesh.paint(cache, "hoof", HOOF, 0.7)
		var knee := Vector3(0.0, -0.2, 0.02)
		var foot := Vector3.DOWN * (HIP - 0.05)
		leg.ball(coat, 0.12, Vector3.UP * 0.02, Vector3(0.7, 1.2, 1.0), 9)
		leg.tube(dark, PackedVector3Array([Vector3.ZERO, knee, foot]), 0.052, 8)
		leg.cylinder(hoof, 0.045, 0.06, 0.08, foot, 8)
		legs.append(_hang(self, leg.mesh(), Vector3(at.x, HIP, at.y)))
	scale = Vector3.ONE * (YOUNG_SIZE if young else 1.0)


## `t` seconds on, going at `pace` m/s; `down` is how low the head hangs (0 to
## 1, rooting) and `cross` how much she means it (0 to 1).
func pose(t: float, pace: float, down: float, cross: float) -> void:
	var small := scale.x
	var beat := t * TAU * (1.1 + pace * 0.42) / sqrt(small)
	var swing := clampf(pace * 0.32, 0.0, 0.85)
	for k in legs.size():
		var phase := beat + (0.0 if k in [0, 3] else PI)
		if pace > 4.0:  # a gallop: fore legs together, hind legs together
			phase = beat + (0.0 if k < 2 else PI * 0.8)
		legs[k].rotation.x = sin(phase) * swing
	var paw := maxf(sin(t * 17.0), 0.0) * cross
	if pace < 0.1 and not legs.is_empty():
		legs[0].rotation.x = -0.7 * paw
	head.rotation.x = -0.75 * down + 0.09 * sin(t * 7.0) * down - 0.22 * cross
	head.rotation.y = 0.12 * sin(t * 2.3) * (1.0 - cross)
	head.rotation.z = 0.05 * sin(t * 40.0) * cross
	tail.rotation.x = -1.1 * cross + 0.15 * sin(t * 9.0)
	tail.rotation.z = 0.5 * sin(t * 11.0) * (1.0 - cross)


static func _head(
	cache: Dictionary[String, Material], coat: Material, dark: Material, young: bool
) -> Mesh:
	var t := ToyMesh.new()
	var snout := ToyMesh.paint(cache, "snout", SNOUT, 0.45)
	var eye := ToyMesh.paint(cache, "eye", EYE, 0.2)
	t.ball(coat, 0.21, Vector3(0.0, 0.0, -0.02), Vector3(0.88, 1.0, 1.05), 14)
	var wedge := PackedVector2Array(
		[Vector2(0.17, 0.0), Vector2(0.135, 0.14), Vector2(0.095, 0.3), Vector2(0.075, 0.36)]
	)
	t.frame = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5 - 0.3), Vector3(0.0, -0.03, -0.1))
	t.lathe(coat, wedge, Vector3.ZERO, 14)
	t.cylinder(snout, 0.078, 0.082, 0.035, Vector3.UP * 0.37, 14)
	for side: float in [-1.0, 1.0]:
		t.ball(eye, 0.017, Vector3(side * 0.03, 0.39, 0.0), Vector3(0.8, 0.5, 1.2), 7)
	t.frame = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		t.ball(eye, 0.024, Vector3(side * 0.125, 0.05, -0.17), Vector3.ONE, 9)
		var root := Vector3(side * 0.12, 0.15, 0.02)
		var tip := root + Vector3(side * 0.09, 0.15, 0.03)
		t.tube(dark, PackedVector3Array([root, root.lerp(tip, 0.6)]), 0.055, 7)
		t.tube(dark, PackedVector3Array([root.lerp(tip, 0.5), tip]), 0.028, 6)
		if not young:
			var tusk := ToyMesh.paint(cache, "tusk", TUSK, 0.4)
			var gum := Vector3(side * 0.085, -0.13, -0.3)
			var bend := gum + Vector3(side * 0.05, 0.02, -0.02)
			t.tube(tusk, PackedVector3Array([gum, bend, bend + Vector3.UP * 0.08]), 0.014, 6)
	return t.mesh()


static func _tail(dark: Material) -> Mesh:
	var t := ToyMesh.new()
	var end := Vector3(0.0, -0.2, 0.06)
	t.tube(dark, PackedVector3Array([Vector3.ZERO, Vector3(0.0, -0.07, 0.06), end]), 0.016, 5)
	t.ball(dark, 0.03, end, Vector3(0.7, 1.5, 0.7), 6)
	return t.mesh()


## Bristles standing along the spine, highest over the shoulders.
static func _ridge(t: ToyMesh, mat: Material) -> void:
	for k in BRISTLES:
		var f := float(k) / (BRISTLES - 1)
		var z := lerpf(-0.44, 0.46, f)
		var y := 0.93 - 0.2 * f * f - 0.32 * maxf(0.12 - f, 0.0)
		var tall := 0.13 * (1.0 - 0.6 * f)
		for side: float in [-1.0, 0.0, 1.0]:
			var root := Vector3(side * 0.05, y - 0.05 - 0.02 * absf(side), z)
			var tip := root + Vector3(side * 0.03, tall, 0.07)
			t.tube(mat, PackedVector3Array([root, root.lerp(tip, 0.6)]), 0.026, 5)
			t.tube(mat, PackedVector3Array([root.lerp(tip, 0.55), tip]), 0.011, 4)


static func _stripes(t: ToyMesh, mat: Material) -> void:
	for side: float in [-1.0, 1.0]:
		for k in 3:
			var a := 0.35 + 0.42 * k
			var line := PackedVector3Array()
			for j in 7:
				var f := j / 6.0
				var r := 0.285 - 0.05 * f + 0.02 * sin(f * PI)
				var mid := Vector3(0.0, lerpf(0.62, 0.57, f), lerpf(-0.36, 0.46, f))
				line.append(mid + Vector3(side * sin(a) * r * 0.95, cos(a) * r * 1.08, 0.0))
			t.tube(mat, line, 0.021, 5)


static func _hang(on: Node3D, mesh: Mesh, at: Vector3) -> Node3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = at
	on.add_child(mi)
	return mi
