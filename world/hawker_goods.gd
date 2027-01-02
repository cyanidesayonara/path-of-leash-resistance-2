class_name HawkerGoods
extends RefCounted
## What is sold on the ground (docs/specs/street-life.md, Sellers): a white blanket with
## bags, sunglasses, football shirts or fans in rows, a string at each corner to be gone
## with in two seconds; and the cardboard box of a shell game, three cups on it.

const RIM := Vector3(0.008, 0.01, 0.1)  # m, what goes over an ear
const STRIPE := Vector3(0.053, 0.02, 0.36)
const PEA := Vector3(0.2, 0.53, 0.14)
const KINDS: Array[String] = ["manta", "shell_game"]
const WARES: Array[String] = ["bags", "glasses", "shirts", "fans"]
const CLOTH := Color("#ece8dc")
const STRING := Color("#8c8474")
const DARK := Color("#1f2024")
const CARD := Color("#b08a58")
const CUP := Color("#c8402f")
const FELT := Color("#2f6b4a")
const COLORS: Array[Color] = [
	Color("#7a3b2a"),
	Color("#1f2024"),
	Color("#c9a24a"),
	Color("#a8324a"),
	Color("#2f5f9c"),
	Color("#e8e4da"),
	Color("#3f7d6a"),
	Color("#e58aa5")
]


static func mesh_for(
	s: Solid, cache: Dictionary[String, Material], meshes: Dictionary[String, Mesh]
) -> Mesh:
	if not s.kind.id in KINDS:
		return null
	var key := "hawker %s %s" % [s.kind.id, s.variant]
	if not meshes.has(key):
		var t := ToyMesh.new()
		t.frame = Transform3D(Basis.IDENTITY, Vector3.DOWN * s.half.y)
		if s.kind.id == "shell_game":
			_shells(t, cache)
		else:
			_blanket(t, maxi(0, WARES.find(s.variant)), cache)
		meshes[key] = t.mesh()
	return meshes[key]


static func _color(k: int, cache: Dictionary[String, Material]) -> Material:
	var c := posmod(k, COLORS.size())
	return ToyMesh.paint(cache, "_hawk_%d" % c, COLORS[c], 0.55)


static func _blanket(t: ToyMesh, ware: int, cache: Dictionary[String, Material]) -> void:
	var cloth := ToyMesh.paint(cache, "_hawk_cloth", CLOTH, 0.95)
	t.box(cloth, Vector3(1.86, 0.016, 1.26), Vector3.UP * 0.01)  # coord-ok
	var line := ToyMesh.paint(cache, "_hawk_string", STRING, 0.9)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var corner := Vector3(x * 0.9, 0.02, z * 0.6)
			t.tube(
				line,
				[corner, corner * 0.55 + Vector3.UP * 0.012, Vector3(0, 0.022, -0.5)],  # coord-ok
				0.007,
				4
			)
	var across: int = [5, 7, 4, 6][ware]
	var rows: int = [2, 4, 2, 3][ware]
	for i in across:
		for j in rows:
			var at := Vector3(
				((i + 0.5) / across - 0.5) * 1.66, 0.02, ((j + 0.5) / rows - 0.5) * 1.06
			)
			var turn := Basis(Vector3.UP, 0.14 * sin(i * 2.3 + j * 4.1))
			var k := i * 3 + j * 5
			match ware:
				0:
					_bag(t, k, Transform3D(turn, at), cache)
				1:
					_glasses(t, k, Transform3D(turn, at), cache)
				2:
					_shirt(t, k, Transform3D(turn, at), cache)
				_:
					_fan(t, k, Transform3D(turn, at), cache)


static func _bag(t: ToyMesh, k: int, at: Transform3D, cache: Dictionary[String, Material]) -> void:
	var skin := _color(k, cache)
	t.box(skin, Vector3(0.24, 0.17, 0.1), at * Vector3(0, 0.085, 0), at.basis)  # coord-ok
	t.box(skin, Vector3(0.245, 0.06, 0.11), at * Vector3(0, 0.15, 0), at.basis)  # coord-ok
	var gold := ToyMesh.paint(cache, "_hawk_gold", Color("#d9b45a"), 0.35, 0.5)
	t.box(gold, Vector3(0.04, 0.03, 0.012), at * Vector3(0, 0.125, 0.058), at.basis)  # coord-ok
	var arc := PackedVector3Array()
	for a in 7:
		var w := PI * a / 6.0
		arc.append(at * Vector3(cos(w) * 0.075, 0.18 + sin(w) * 0.09, 0))
	t.tube(skin, arc, 0.009, 5)


static func _glasses(
	t: ToyMesh, k: int, at: Transform3D, cache: Dictionary[String, Material]
) -> void:
	var rim := _color(k + 1, cache)
	var lens := ToyMesh.paint(cache, "_hawk_lens", DARK, 0.15, 0.3)
	for x: float in [-1.0, 1.0]:
		t.ball(lens, 0.036, at * Vector3(x * 0.042, 0.03, 0), Vector3(1.0, 0.85, 0.3))  # coord-ok
		t.box(rim, RIM, at * Vector3(x * 0.078, 0.034, -0.05), at.basis)
	t.box(rim, Vector3(0.16, 0.012, 0.014), at * Vector3(0, 0.055, 0), at.basis)  # coord-ok


static func _shirt(
	t: ToyMesh, k: int, at: Transform3D, cache: Dictionary[String, Material]
) -> void:
	# two colors in stripes, and nobody's badge
	var a := _color(k, cache)
	var b := _color(k + 4, cache)
	for n in 5:
		var x := (n - 2) * 0.052
		t.box(a if n % 2 == 0 else b, STRIPE, at * Vector3(x, 0.012, 0), at.basis)
	for x: float in [-1.0, 1.0]:
		var sleeve := at.basis * Basis(Vector3.UP, -0.5 * x)
		t.box(a, Vector3(0.12, 0.018, 0.11), at * Vector3(x * 0.17, 0.011, -0.12), sleeve)  # coord-ok


static func _fan(t: ToyMesh, k: int, at: Transform3D, cache: Dictionary[String, Material]) -> void:
	var paper := _color(k, cache)
	var ribs := _color(k + 3, cache)
	for n in 7:
		var turn := at.basis * Basis(Vector3.UP, (n - 3) * 0.33)
		var mid := at.origin + turn * Vector3(0, 0.008 + 0.003 * (n % 2), -0.1)
		t.box(paper if n % 2 == 0 else ribs, Vector3(0.056, 0.006, 0.17), mid, turn)  # coord-ok


static func _shells(t: ToyMesh, cache: Dictionary[String, Material]) -> void:
	var card := ToyMesh.paint(cache, "_hawk_card", CARD, 0.95)
	t.box(card, Vector3(0.42, 0.5, 0.34), Vector3(0, 0.25, 0))  # coord-ok
	t.box(
		ToyMesh.paint(cache, "_hawk_tape", Color("#d8c9a6"), 0.5),
		Vector3(0.424, 0.505, 0.05),  # coord-ok
		Vector3(0, 0.25, 0)  # coord-ok
	)
	t.box(
		ToyMesh.paint(cache, "_hawk_felt", FELT, 0.95),
		Vector3(0.5, 0.012, 0.4),  # coord-ok
		Vector3(0, 0.508, 0)  # coord-ok
	)
	var cup := ToyMesh.paint(cache, "_hawk_cup", CUP, 0.4)
	for n in 3:
		var at := Vector3((n - 1) * 0.15, 0.56, 0.03 * sin(n * 2.0))
		t.cylinder(cup, 0.045, 0.034, 0.09, at, 10)
	t.ball(ToyMesh.paint(cache, "_hawk_pea", Color("#f0c530"), 0.5), 0.016, PEA)
