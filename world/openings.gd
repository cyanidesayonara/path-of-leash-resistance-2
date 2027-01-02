class_name Openings
extends RefCounted
## Windows and doors for sculpted buildings (docs/specs/barri-style.md, Houses),
## in a wall that faces +z: glass behind bars and doors with leaves, never a
## dark hole. `foot` is the middle of the sill or the step, on the wall.

const GLASS := Color("#5b7488")
const FRAME := Color("#e9e4d6")
const WOOD := Color("#74503a")
const HANDLE := Color("#d8b048")
const BAR := 0.08  # m
const PANE := 1.05  # m from bar to bar, about
const DEEP := 0.06  # m the glass stands out of the wall
const HEAD := 10  # facets of a round head


static func glass(cache: Dictionary[String, Material]) -> Material:
	return ToyMesh.paint(cache, "_open_glass", GLASS, 0.2, 0.1)


## A window `size` wide and tall, a half circle on top of that if it is `rounded`.
static func window(
	t: ToyMesh,
	foot: Vector3,
	size: Vector2,
	cache: Dictionary[String, Material],
	rounded := false,
	frame: Color = FRAME
) -> void:
	var bars := ToyMesh.paint(cache, "_open_%s" % frame.to_html(false), frame, 0.7)
	_pane(t, glass(cache), foot + Vector3.BACK * DEEP, size, rounded)
	var high := size.y + (size.x * 0.5 if rounded else 0.0)
	var out := foot + Vector3.BACK * DEEP
	for side: float in [-1.0, 1.0]:
		var x := side * (size.x - BAR) * 0.5
		t.box(bars, Vector3(BAR, size.y, BAR), out + Vector3(x, size.y * 0.5, 0.0))
	for k in range(1, maxi(2, roundi(size.x / PANE))):
		var x := (k / float(maxi(2, roundi(size.x / PANE))) - 0.5) * size.x
		var up := size.y
		if rounded:
			up += sqrt(maxf(size.x * size.x * 0.25 - x * x, 0.0))
		t.box(bars, Vector3(BAR, up, BAR), out + Vector3(x, up * 0.5, 0.0))
	var rows := maxi(1, roundi(size.y / PANE))
	for k in rows + 1:
		t.box(bars, Vector3(size.x, BAR, BAR), out + Vector3.UP * size.y * k / rows)
	if not rounded:
		t.box(bars, Vector3(size.x, BAR, BAR), out + Vector3.UP * high)


## Two leaves of wood, glass in their upper half, a light over them.
static func door(
	t: ToyMesh,
	foot: Vector3,
	size: Vector2,
	cache: Dictionary[String, Material],
	rounded := false,
	wood: Color = WOOD
) -> void:
	var mat := ToyMesh.paint(cache, "_open_%s" % wood.to_html(false), wood, 0.75)
	var gold := ToyMesh.paint(cache, "_open_handle", HANDLE, 0.4, 0.4)
	_pane(t, mat, foot + Vector3.BACK * DEEP, size, rounded)
	var out := foot + Vector3.BACK * (DEEP + 0.02)
	var leaf := size.x * 0.5
	var top := size.y if rounded else size.y * 0.8
	for side: float in [-1.0, 1.0]:
		var mid := out + Vector3(side * leaf * 0.5, 0.0, 0.0)
		_pane(
			t,
			glass(cache),
			mid + Vector3.UP * top * 0.42,
			Vector2(leaf * 0.66, top * 0.5),
			false,
		)
		var panel := Vector3(leaf * 0.66, top * 0.28, 0.05)
		t.box(mat, panel, mid + Vector3.UP * top * 0.2)
		var grip := Vector3(side * 0.12, top * 0.46, 0.05)
		t.box(gold, Vector3(0.05, 0.34, 0.07), out + grip)  # coord-ok: sculpted
	t.box(mat, Vector3(0.05, top, 0.05), out + Vector3.UP * top * 0.5)
	if rounded:
		var fan := Vector2(size.x * 0.8, 0.02)
		_pane(t, glass(cache), out + Vector3.UP * (size.y + 0.06), fan, true)
		for k in range(1, 4):  # the spokes of the fan light
			var turn := Basis(Vector3.BACK, PI * (k / 4.0 - 0.5))
			var spoke := turn * (Vector3.UP * size.x * 0.2)
			t.box(mat, Vector3(0.05, size.x * 0.4, 0.05), out + Vector3.UP * size.y + spoke, turn)
	else:
		var light := Vector2(size.x * 0.88, size.y * 0.12)
		_pane(t, glass(cache), out + Vector3.UP * size.y * 0.84, light, false)


## A flat sheet in the shape of the opening.
static func _pane(t: ToyMesh, mat: Material, foot: Vector3, size: Vector2, rounded: bool) -> void:
	var r := size.x * 0.5
	var body: Array[Vector3] = [
		foot + Vector3.LEFT * r,
		foot + Vector3.RIGHT * r,
		foot + Vector3(r, size.y, 0.0),
		foot + Vector3(-r, size.y, 0.0)
	]
	t.sheet(mat, body, Vector3.BACK)
	if not rounded:
		return
	var hub := foot + Vector3.UP * size.y
	for k in HEAD:
		var a := PI * k / HEAD
		var b := PI * (k + 1) / HEAD
		var slice: Array[Vector3] = [
			hub, hub + Vector3(cos(a), sin(a), 0.0) * r, hub + Vector3(cos(b), sin(b), 0.0) * r, hub
		]
		t.sheet(mat, slice, Vector3.BACK)
