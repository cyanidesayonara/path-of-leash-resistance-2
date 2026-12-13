class_name PlaceLabels
extends Node3D
## 3D Catalan street and plaza nameplates floating cleanly above named POI
## anchors ("plaza_*" and "street_*"), plus nearest-place lookup for the HUD
## banner so players always know which plaza or street they are in.

const PLAZA_Y := 7.0  # m above ground
const STREET_Y := 5.5  # m above ground
const PLAZA_FONT := 38
const STREET_FONT := 28
const PIXEL_SIZE := 0.018
const TEXT_COLOR := Color("#fff8eb")
const OUTLINE_COLOR := Color("#14203d")
const MAX_PLACE_DIST := 42.0  # m for current-place banner lookup

var places: Array[Dictionary] = []


func bind(layout: Layout, show_3d := true) -> void:
	places = places_of(layout)
	if not show_3d:
		return
	for p in places:
		var lbl := Label3D.new()
		var is_plaza: bool = p["is_plaza"]
		lbl.text = p["label"]
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = PLAZA_FONT if is_plaza else STREET_FONT
		lbl.outline_size = 10
		lbl.pixel_size = PIXEL_SIZE
		lbl.modulate = TEXT_COLOR
		lbl.outline_modulate = OUTLINE_COLOR
		lbl.no_depth_test = false
		var pos: Vector3 = p["pos"]
		lbl.position = Vector3(pos.x, layout.ground_y + (PLAZA_Y if is_plaza else STREET_Y), pos.z)
		add_child(lbl)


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
