class_name CreditsScreen
extends CanvasLayer
## Who made what, and the licences the game must carry (docs/ASSETS.md),
## opened from the settings. Pure ui/.

signal closed

const LINES: Array[String] = [
	"A game by Santtu Nykänen.",
	"Its models, pictures, sounds and music were made for it.",
	"Letters: Bricolage Grotesque by Mathieu Triay, Inter by Rasmus Andersson.",
	"The logo's letters: Open Sans by Steve Matteson.",
	"Made with Godot Engine.",
	"No pigeons were caught.",
]
const FONT_LICENSES: Array[String] = [
	"res://ui/fonts/OFL-BricolageGrotesque.txt", "res://ui/fonts/OFL-Inter.txt"
]

var showing := false
var _root: Control
var _text: RichTextLabel
var _done: Button


func _init() -> void:
	visible = false


func _ready() -> void:
	build()


func build() -> void:
	if _root != null:
		return
	layer = 27
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiFit.wrap(self, _root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UiTheme.NAVY_DEEP, 0.55)
	_root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(_label("CREDITS", "Kicker"))
	box.add_child(_label("Path of Leash Resistance 2", "Heading"))
	for line in LINES:
		var l := _label(line, "Body")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
		box.add_child(l)
	box.add_child(HSeparator.new())
	box.add_child(_label("Licenses", "Subhead"))
	_text = RichTextLabel.new()
	_text.custom_minimum_size = Vector2(0, 220)
	_text.focus_mode = Control.FOCUS_ALL
	_text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_text.add_theme_font_size_override("normal_font_size", 13)
	box.add_child(_text)
	_done = Button.new()
	_done.text = "Done"
	_done.custom_minimum_size = Vector2(140, 0)
	_done.size_flags_horizontal = Control.SIZE_SHRINK_END
	_done.pressed.connect(close)
	box.add_child(_done)
	UiMotion.lean_buttons(_root)


## Every licence text the game ships under: the engine's, what the engine is
## made of, and the typefaces'.
static func licenses() -> String:
	var out := "Godot Engine\n\n" + Engine.get_license_text()
	for path in FONT_LICENSES:
		out += "\n\n\n%s\n\n" % path.get_file().get_basename().trim_prefix("OFL-")
		out += FileAccess.get_file_as_string(path)
	out += "\n\n\nIn Godot Engine\n"
	for part: Dictionary in Engine.get_copyright_info():
		out += "\n%s\n" % str(part["name"])
		var files: Array = part["parts"]
		for f: Dictionary in files:
			for who: String in f["copyright"]:
				out += "    (c) %s\n" % who
			out += "    License: %s\n" % str(f["license"])
	var texts := Engine.get_license_info()
	for id: String in texts:
		out += "\n\n%s\n\n%s\n" % [id, str(texts[id])]
	return out


func open() -> void:
	if _text.text == "":
		_text.text = licenses()
	showing = true
	visible = true
	if is_inside_tree():
		_done.grab_focus()
	UiMotion.enter(_root)


func close() -> void:
	if not showing:
		return
	showing = false
	visible = false
	closed.emit()


func handle_key(code: Key) -> bool:
	if not showing:
		return false
	if code == KEY_ESCAPE:
		close()
	return true


static func _label(text: String, role: String) -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = role
	return l
