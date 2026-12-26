class_name PlaceLabels
extends Node3D
## 3D Catalan street and plaza nameplates floating cleanly above named POI
## anchors ("plaza_*" and "street_*"), scaling up above the rooftops when the
## zoomed-out V Overview opens so every plaza and street is legible from above.

const PLAZA_Y := 7.0  # m above ground in play view
const STREET_Y := 5.5  # m above ground in play view
const OVERVIEW_Y := 18.0  # m above ground in zoomed-out overview (above roofs)
const STREETS_OVER := 11.0  # m, a street's name over the plazas', clear of theirs
const PLAZA_FONT := 38
const STREET_FONT := 28
const PLAY_PIXEL_SIZE := 0.018
const OVERVIEW_PIXEL_SIZE := 0.23  # ~9 m tall for plazas, read from above and clear of each other
const TEXT_COLOR := Color("#fff8eb")
const OUTLINE_COLOR := Color("#14203d")
const RAISED := 1.0  # m over the lowest ground, a place is up the hill
const MAX_PLACE_DIST := 42.0  # m for current-place banner lookup

var places: Array[Dictionary] = []
var _labels: Array[Label3D] = []
var _base_y: PackedFloat64Array = []
var _ground_y := 0.0


func bind(layout: Layout, show_3d := true) -> void:
	places = places_of(layout)
	_ground_y = layout.ground_y
	if not show_3d:
		return
	for p in places:
		var lbl := Label3D.new()
		var is_plaza: bool = p["is_plaza"]
		lbl.text = p["label"]
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = PLAZA_FONT if is_plaza else STREET_FONT
		lbl.outline_size = 10
		lbl.pixel_size = PLAY_PIXEL_SIZE
		lbl.modulate = TEXT_COLOR
		lbl.outline_modulate = OUTLINE_COLOR
		lbl.no_depth_test = false
		var pos: Vector3 = p["pos"]
		# over its own ground, where the town climbs (docs/specs/santa-coloma.md)
		var street := pos.y if pos.y > layout.ground_y + RAISED else layout.ground_y
		var by := street + (PLAZA_Y if is_plaza else STREET_Y)
		lbl.position = Vector3(pos.x, by, pos.z)
		add_child(lbl)
		Readable.mark(lbl, "place_label", str(p["id"]))
		_labels.append(lbl)
		_base_y.append(by)


## Scales and lifts 3D labels as `overview_share` blends 0 (play) -> 1 (V overview).
func update(overview_share: float) -> void:
	var s := clampf(overview_share, 0.0, 1.0)
	var px := lerpf(PLAY_PIXEL_SIZE, OVERVIEW_PIXEL_SIZE, s)
	var on_top := s > 0.25
	var top_y := _ground_y + OVERVIEW_Y
	for i in _labels.size():
		var lbl := _labels[i]
		lbl.pixel_size = px
		lbl.no_depth_test = on_top
		var over := STREETS_OVER if lbl.font_size == STREET_FONT else 0.0
		lbl.position.y = lerpf(_base_y[i], top_y + over, s)


## Extracts every named plaza_* and street_* POI anchor from `layout`.
static func places_of(layout: Layout) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array[String] = []
	for id: String in layout.anchors:
		if id.begins_with("plaza_") or id.begins_with("street_"):
			ids.append(id)
	ids.sort()
	for id in ids:
		var label: String = layout.anchor_labels.get(id, id)
		(
			out
			. append(
				{
					"id": id,
					"label": label,
					"pos": layout.anchor(id),
					"is_plaza": id.begins_with("plaza_"),
				}
			)
		)
	return out


## Returns the label of the nearest named plaza or street within MAX_PLACE_DIST.
func nearest_label(at: Vector3) -> String:
	var best_d := MAX_PLACE_DIST
	var best := ""
	for p in places:
		var pos: Vector3 = p["pos"]
		var d := Vector2(at.x - pos.x, at.z - pos.z).length()
		if d < best_d:
			best_d = d
			best = p["label"]
	return best
