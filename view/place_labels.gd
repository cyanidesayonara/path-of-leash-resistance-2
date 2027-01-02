class_name PlaceLabels
extends Node3D
## The names of squares and streets (anchors "plaza_*", "street_*" and "place_*"):
## in the zoomed-out view (V) a plate like the barri's own comes up over each, and in
## play the HUD says which the dog is in (StreetMap). What hangs on the walls is StreetPlaques.

## What a street is called; every other place is a square or a sight.
const STREETS: Array[String] = [
	"Carrer",
	"Passeig",
	"Avinguda",
	"Travessera",
	"Carretera",
	"Passatge",
	"Rambla",
	"La Rambla",
	"El Call"
]
const RAISED := 1.0  # m over the lowest ground, a place is up the hill

const STONE := Color("#f4f1ea")  # of a street's plate, zoomed out (ui/, UiTheme.STONE)
const NAVY := Color("#14203d")

const PLAZA_CAP := 4.4  # m
const STREET_CAP := 3.3  # m
const PIN_Y := Vector2(25.0, 23.0)  # m over the ground, the foot of a square's and a street's
const POLE := 0.35  # m
const PIN_FROM := 0.2  # of the zoom, before the first comes up
const PIN_EACH := 0.35  # of the zoom, from the first to the last

var places: Array[Dictionary] = []
var pins: Array[Node3D] = []
var _spots: Array[PinSpots.Pin] = []  # of the pins
var _barri := ""  # its name
var _ground_y := 0.0
var _down := false  # the plates, as in play


func bind(layout: Layout, show_3d := true, enamel: Material = null) -> void:
	places = places_of(layout)
	_ground_y = layout.ground_y
	if not show_3d or places.is_empty():
		return
	if enamel == null:
		enamel = Plaque.painted(Color("#faf2e0"), 0.5)
	var around := BarriAround.of(layout.style, DataReader.new())
	var paint := around.plate
	_barri = around.text
	var red := Plaque.painted(paint.darkened(1.0 - BarriSign.NOON))
	var stone := Plaque.painted(STONE)
	var ink := Plaque.painted(NAVY)
	for p in places:
		var label: String = p["label"]
		var is_plaza: bool = p["is_plaza"]
		if is_plaza:
			_pin(p, Plaque.named(label, PLAZA_CAP, red, enamel), PIN_Y.x, ink)
		else:
			_pin(p, Plaque.named(label, STREET_CAP, stone, ink), PIN_Y.y, ink)


func follow(camera: FollowCamera) -> void:
	if _down and camera.overview.share() > 0.0 and not pins.is_empty():
		var to := camera.zoomed_out()
		arrange(to[0], to[1], camera.rig.fov_deg)
	update(camera.overview.share(), camera.overview.yaw, camera.position)


## Finds room for every plate in the picture from `eye` toward `look`, `fov` degrees tall.
func arrange(eye: Vector3, look: Vector3, fov: float) -> void:
	PinSpots.arrange(_spots, eye, look, fov)
	for i in pins.size():
		var high := _spots[i].high + _spots[i].up
		var stick: Node3D = pins[i].get_child(0)
		stick.scale.y = high / _spots[i].high
		stick.position.y = high * 0.5
		var board: Node3D = pins[i].get_child(1)
		board.position.y = high


## Raises the plates as `share` goes 0 (play) to 1 (the V view, from side `yaw`
## and from `eye`), one after another, out of the ground each of them names.
func update(share: float, yaw := 0.0, eye := Vector3.INF) -> void:
	if share <= 0.0 and _down:
		return
	_down = share <= 0.0
	var near := PinSpots.nearest(_spots, eye)
	for i in pins.size():
		var from := PIN_FROM + PIN_EACH * i / pins.size()
		var up := clampf((share - from) / (1.0 - PIN_FROM - PIN_EACH), 0.0, 1.0)
		up = 1.0 - pow(1.0 - up, 3.0)
		pins[i].visible = up > 0.0 and _spots[i].shown
		pins[i].rotation.y = yaw
		if eye.is_finite():
			up *= PinSpots.scale_of(pins[i].position, eye, near)
		pins[i].scale = Vector3.ONE * maxf(up, 0.001)


## A plate on a pole, leaning back to face the camera up there.
func _pin(p: Dictionary, plate: Plaque.Named, high: float, ink: Material) -> void:
	var pos: Vector3 = p["pos"]
	# over its own ground, where the town climbs (docs/specs/santa-coloma.md)
	var foot := pos.y if pos.y > _ground_y + RAISED else _ground_y
	var pin := Node3D.new()
	pin.name = "Pin_%s" % p["id"]
	pin.position = Vector3(pos.x, foot, pos.z)
	pin.visible = false
	add_child(pin)
	pins.append(pin)
	var spot := PinSpots.Pin.new()
	spot.foot = pin.position
	spot.high = high
	spot.size = plate.size
	var label: String = p["label"]
	spot.rank = 0 if is_square(label) else (1 if p["is_plaza"] else 2)
	if label.to_upper() == _barri.to_upper():  # its sign says so already
		spot.rank = PinSpots.NEVER
		spot.shown = false
	_spots.append(spot)
	var pole := CylinderMesh.new()
	pole.top_radius = POLE
	pole.bottom_radius = POLE
	pole.height = high
	pole.radial_segments = 10
	var stick := MeshInstance3D.new()
	stick.mesh = pole
	stick.material_override = ink
	stick.position.y = high * 0.5
	pin.add_child(stick)
	var board := MeshInstance3D.new()
	board.mesh = plate.mesh
	board.position.y = high
	board.rotation.x = -deg_to_rad(BarriSign.LEAN)
	pin.add_child(board)
	var line := Node3D.new()  # what is measured: the name's own line
	line.position.y = plate.middle
	board.add_child(line)
	Readable.mark(line, "place_label", str(p["id"]))
	var cap := PLAZA_CAP if p["is_plaza"] else STREET_CAP
	line.set_meta(Readable.LINE, Vector2(plate.wide, cap / Plaque.CAP))


## Whether `label` is a square's: "Plaça del Sol", "Pla de la Seu".
static func is_square(label: String) -> bool:
	return label.begins_with("Pla") and not label.begins_with("Platja")


## Every named place of `layout`, squares and sights (`is_plaza`) and streets.
static func places_of(layout: Layout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array[String] = []
	for id: String in layout.anchors:
		if (
			id.begins_with("plaza_")
			or id.begins_with("street_")
			or layout.anchor_kinds[id] == "place"
		):
			ids.append(id)
	ids.sort()
	for id in ids:
		var label: String = layout.anchor_labels.get(id, id)
		var street := STREETS.any(func(s: String) -> bool: return label.begins_with(s))
		var place := {
			"id": id,
			"label": label,
			"pos": layout.anchor(id),
			"is_plaza": not street,
		}
		out.append(place)
	return out
