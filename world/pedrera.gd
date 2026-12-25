class_name Pedrera
extends RefCounted
## The stone quarry on the Passeig de Gràcia (docs/specs/eixample.md): a cliff
## of pale limestone round a corner, every floor a wave of its own, windows
## worn into it, seaweed of black iron for balconies, a whiter attic set back
## and the hooded chimneys keeping watch from the roof. Modelled facing +z.

const LIME := Color("#c6b99f")
const PALE := Color("#dcd2bc")
const GLASS := Color("#3b4750")
const BLIND := Color("#8d8b84")
const IRON := Color("#292a2b")
const CELL := 0.4  # m, a square of the cliff
const ROUND := 6.0  # m, its corners
const STREET := 4.4  # m, up to the first floor
const STOREY := 3.0
const FLOORS := 5
const WALL := STREET + STOREY * FLOORS  # m, where the stone ends
const SWELL := 0.7  # m, how far a wave stands out
const ATTIC := 2.2  # m
const EVERY := 3.6  # m, one window to the next
const KEEP := 0.45  # m, how far the cliff stands inside its parcel


static func add(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var lime := ToyMesh.paint(cache, "pd_lime", LIME, 0.95)
	var plan := _plan(half - Vector3(KEEP, 0.0, KEEP), CELL)
	_cliff(t, plan, cache)
	_balconies(t, plan, cache)
	# what stands behind the cliff, and the floor of its roof
	var core := Vector3(half.x * 2.0 - 7.5, WALL - 0.4, half.z * 2.0 - 4.0)
	t.box(lime, core, Vector3(0.0, core.y * 0.5, -2.0))
	_attic(t, half, cache)
	_roof(t, half, cache)


## The street line, from the back of its left side round to the back of its
## right: x, z and the way out as z, w.
static func _plan(half: Vector3, step: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	var side := half.z * 2.0 - ROUND
	var front := half.x * 2.0 - ROUND * 2.0
	var bend := ROUND * PI * 0.5
	var full := side * 2.0 + front + bend * 2.0
	var count := roundi(full / step)
	for k in count + 1:
		var s := full * k / count
		if s < side:
			out.append(Vector4(-half.x, -half.z + s, -1.0, 0.0))
		elif s < side + bend:
			out.append(_corner(-half.x + ROUND, half.z - ROUND, -PI * 0.5, (s - side) / ROUND))
		elif s < side + bend + front:
			out.append(Vector4(-half.x + ROUND + s - side - bend, half.z, 0.0, 1.0))
		elif s < side + bend * 2.0 + front:
			var a := (s - side - bend - front) / ROUND
			out.append(_corner(half.x - ROUND, half.z - ROUND, 0.0, a))
		else:
			out.append(Vector4(half.x, half.z - ROUND - (s - side - bend * 2.0 - front), 1.0, 0.0))
	return out


static func _corner(x: float, z: float, from: float, a: float) -> Vector4:
	var n := Vector2(sin(from + a), cos(from + a))
	return Vector4(x + n.x * ROUND, z + n.y * ROUND, n.x, n.y)


## How far the cliff stands out `s` along the street and `y` up: a slow
## roll shared by all floors, and a brow over each that dips and lifts.
static func _swell(s: float, y: float) -> float:
	var out := sin(s * 0.42) * 0.5 + sin(s * 0.23 + y * 0.13) * 0.25
	out *= lerpf(0.35, 1.0, smoothstep(1.8, STREET, y))  # its feet keep to the line
	if y < STREET - 0.7:
		return out + 0.3 * smoothstep(1.6, 0.0, y)
	var lift := y - STREET - _lift(s, floori((y - STREET) / STOREY))
	var f := fposmod(lift / STOREY, 1.0)
	var brow := pow(absf(f - 0.5) * 2.0, 3.0)
	return out + SWELL * brow


static func _lift(s: float, level: int) -> float:
	return 0.42 * sin(s * 0.5 + level * 1.7)


## Which kind of window, if any, fills the square at column `c`, `y` up:
## 0 stone, 1 glass, 2 a blind half down.
static func _opening(s: float, y: float) -> int:
	var nth := floori(s / EVERY)
	var along := s - nth * EVERY
	if y < STREET:
		return 1 if y > 0.35 and y < 3.1 and along > 0.75 and along < 3.0 else 0
	var level := floori((y - STREET) / STOREY)
	if level >= FLOORS:
		return 0
	var up := y - STREET - level * STOREY
	var wide := 2.4 if (nth + level) % 3 == 0 else 1.6
	if up < 0.75 or up > 2.35 or along < 0.8 or along > 0.8 + wide:
		return 0
	return 2 if (nth * 7 + level * 3) % 5 == 0 and up > 1.4 else 1


static func _cliff(
	t: ToyMesh, plan: PackedVector4Array, cache: Dictionary[String, Material]
) -> void:
	var mats: Array[Material] = [
		ToyMesh.paint(cache, "pd_lime", LIME, 0.95),
		ToyMesh.paint(cache, "pd_glass", GLASS, 0.2),
		ToyMesh.paint(cache, "pd_blind", BLIND, 0.85)
	]
	var rows := roundi(WALL / CELL)
	var points := PackedVector3Array()
	var pick := PackedInt32Array()
	for r in rows + 2:
		var y := minf(WALL * r / rows, WALL)
		for c in plan.size():
			var p := plan[c]
			var s := c * CELL
			var up := y
			var out := _swell(s, y)
			if r >= rows:  # the lip dips and lifts, then turns in
				up += 0.45 * sin(s * 0.33) + 0.3
				out = _swell(s, WALL - 0.05) - (3.2 if r > rows else 0.0)
			var deep := false
			for near: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				var at := near * CELL * 0.5
				deep = deep or _opening(s + at.x, y + at.y) > 0
			if deep:
				out -= 0.45
			points.append(Vector3(p.x + p.z * out, up, p.y + p.w * out))
			if c > 0 and r > 0:
				var mid := minf(y, WALL) - CELL * 0.5
				pick.append(_opening(s - CELL * 0.5, mid) if r < rows else 0)
	t.skin(points, plan.size(), mats, pick)


## Wrought iron like weed washed up along the ledges: three loose strands
## and a fringe of leaves.
static func _balconies(
	t: ToyMesh, plan: PackedVector4Array, cache: Dictionary[String, Material]
) -> void:
	var iron := ToyMesh.paint(cache, "pd_iron", IRON, 0.5, 0.4)
	var each := roundi(EVERY / CELL)
	for level in FLOORS:
		for nth in floori((plan.size() - 1) / float(each)) - 1:
			if (nth * 2 + level * 3) % 5 > 1:
				continue
			for strand in 3:
				var line := PackedVector3Array()
				for k in each + 2:
					var c := nth * each + k
					var p := plan[mini(c, plan.size() - 1)]
					var y := STREET + level * STOREY + 0.22 + strand * 0.3
					var loose := sin(k * 1.9 + strand * 2.1 + nth)
					var out := 0.75 + 0.16 * loose + (0.1 if k % 2 == 0 else 0.0)
					y += 0.16 * sin(k * 2.7 + strand * 1.3 + level)
					line.append(Vector3(p.x + p.z * out, y, p.y + p.w * out))
				t.tube(iron, line, 0.08, 3)
				if strand == 1:
					for k in range(0, line.size(), 2):
						t.ball(iron, 0.24, line[k], Vector3(1.0, 1.25, 1.0), 4)  # coord-ok: a size


## Paler, smoother and set back: a wave of its own with arrow slits.
static func _attic(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var mats: Array[Material] = [
		ToyMesh.paint(cache, "pd_pale", PALE, 0.9), ToyMesh.paint(cache, "pd_glass", GLASS, 0.2)
	]
	var plan := _plan(half - Vector3(KEEP + 1.5, 0.0, KEEP + 1.5), 0.6)
	var points := PackedVector3Array()
	var pick := PackedInt32Array()
	for r in 8:
		for c in plan.size():
			var p := plan[c]
			var top := ATTIC + 0.9 * sin(c * 0.17) + 0.4 * sin(c * 0.41)
			var f := minf(r / 6.0, 1.0)
			var out := -0.9 * f * f - (3.4 if r > 6 else 0.0)
			points.append(Vector3(p.x + p.z * out, WALL - 0.1 + top * f, p.y + p.w * out))
			if c > 0 and r > 0:
				pick.append(1 if (r == 3 and c % 4 == 0) or (r == 5 and c % 6 == 2) else 0)
	t.skin(points, plan.size(), mats, pick)
	var lid := Vector3(half.x * 2.0 - 8.0, ATTIC, half.z * 2.0 - 8.0)
	t.box(mats[0], lid, Vector3.UP * (WALL + ATTIC * 0.5))


## The watch on the roof: two twisted stair heads with crosses, one wrapped
## in broken white tiles, and the chimneys in their helmets, in twos and threes.
static func _roof(t: ToyMesh, half: Vector3, cache: Dictionary[String, Material]) -> void:
	var pale := ToyMesh.paint(cache, "pd_pale", PALE, 0.9)
	var white := BrokenTiles.paint(cache, "white")
	var foot := WALL + ATTIC - 0.2
	var in_front := half.z - 6.0
	for k in 4:
		var x: float = half.x * [-0.66, -0.2, 0.26, 0.68][k]
		var at := Vector3(x, foot, in_front - (k % 2) * 3.0)
		_stair_head(t, at, 1.0 + 0.12 * (k % 3), white if k in [1, 2] else pale)
	for k in 4:
		var x: float = half.x * [-0.44, 0.03, 0.47, 0.86][k]
		var at := Vector3(x, foot, in_front + 0.6 - (k % 2) * 1.8)
		for each in 1 + k % 3:
			_warrior(t, at + Vector3(each * 0.85, 0.0, (each % 2) * 0.7), k * 0.7 + each, pale)


## A stair head: a fat cone wound round itself, a waist, and a cross.
static func _stair_head(t: ToyMesh, at: Vector3, size: float, mat: Material) -> void:
	for k in 9:
		var f := k / 8.0
		var r := lerpf(1.55, 0.45, f) * size
		var turn := Basis(Vector3.UP, f * 2.2)
		var lump := PackedVector2Array(
			[Vector2(r * 0.9, 0.0), Vector2(r * 1.08, 0.22), Vector2(r * 0.86, 0.5)]
		)
		t.lathe(mat, lump, at + Vector3.UP * f * 3.2 * size, 5, turn)
	var top := at + Vector3.UP * (3.2 * size + 0.4)
	t.ball(mat, 0.5 * size, top + Vector3.UP * 0.3, Vector3(1.0, 1.2, 1.0), 9)  # coord-ok: a size
	for arm: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.BACK, Vector3.FORWARD, Vector3.UP]:
		var reach := Vector3.ONE * 0.8 + arm.abs() * 0.7
		t.ball(mat, 0.34 * size, top + Vector3.UP * 1.1 + arm * 0.36 * size, reach, 7)


## One chimney: a twisted stalk under a helmet with two dark eyes.
static func _warrior(t: ToyMesh, at: Vector3, turn: float, mat: Material) -> void:
	var rot := Basis(Vector3.UP, turn)
	for k in 4:
		var part := Basis(Vector3.UP, turn + k * 0.35)
		t.cylinder(mat, 0.36, 0.33, 0.5, at + Vector3.UP * (0.25 + k * 0.48), 5, part)
	var helm := PackedVector2Array(
		[
			Vector2(0.3, 0.0),
			Vector2(0.52, 0.14),
			Vector2(0.5, 0.62),
			Vector2(0.3, 0.98),
			Vector2(0.0, 1.12)
		]
	)
	t.lathe(mat, helm, at + Vector3.UP * 1.95, 9, rot)
