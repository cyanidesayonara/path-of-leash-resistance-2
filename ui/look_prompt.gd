class_name LookPrompt
extends CanvasLayer
## "Look at the drones", with the key for it (docs/specs/look-at.md): up while
## there is something worth a look and nobody is looking yet. Drawn with HudKit.

const SHOWN := 7.0  # s for one thing, and then it is let be

var _panel: PanelContainer
var _key: HudKit.KeyCap
var _words: Label
var _id := ""
var _left := 0.0


func _ready() -> void:
	_panel = HudKit.panel()
	_panel.visible = false
	add_child(_panel)
	var row := HudKit.row(9)
	_panel.add_child(row)
	_key = HudKit.KeyCap.new("")
	row.add_child(_key)
	_words = HudKit.label("Subhead")
	row.add_child(_words)
	HudSpots.pin(_panel, HudSpots.LOOK)


## `what` is worth a look (Sights), {} for nothing; `key` turns to it.
func show_sight(what: Dictionary, key: String, dt: float) -> void:
	var id: String = what.get("id", "")
	if id != _id:
		_id = id
		_left = SHOWN
		if id != "":
			_words.text = what["words"]
			HudKit.pop(_panel, 1.15)
	_left -= dt
	_key.letter.text = key
	_panel.visible = id != "" and _left > 0.0 and key != ""


func showing() -> bool:
	return _panel != null and _panel.visible
