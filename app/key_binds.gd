class_name KeyBinds
extends RefCounted
## The keys and pad buttons a player chose for the dog (docs/specs/controls.md),
## kept in settings.cfg. Only what differs from the defaults (InputSetup) is
## held. They are the first player's keys and everybody's pad buttons; the
## second player at a shared keyboard keeps the arrows and what is by them.

## Keys that open and toggle things (SessionKeys, Look, CameraInput) or are
## the second player's.
const TAKEN: Array[Key] = [
	KEY_ESCAPE,
	KEY_TAB,
	KEY_ENTER,
	KEY_KP_ENTER,
	KEY_T,
	KEY_P,
	KEY_L,
	KEY_K,
	KEY_J,
	KEY_N,
	KEY_C,
	KEY_V,
	KEY_B,
	KEY_R,
	KEY_H,
	KEY_M,
	KEY_G,
	KEY_O,
	KEY_Z,
	KEY_X,
	KEY_LEFT,
	KEY_RIGHT,
	KEY_UP,
	KEY_DOWN,
	KEY_CTRL,
	KEY_COMMA,
	KEY_PERIOD,
	KEY_SLASH,
	KEY_META,
	KEY_MINUS,
	KEY_EQUAL,
	KEY_KP_ADD,
	KEY_KP_SUBTRACT,
]
## The pad buttons on offer; the rest open menus (SessionKeys.PAD).
const PAD_FREE: Array[JoyButton] = [
	JOY_BUTTON_A,
	JOY_BUTTON_B,
	JOY_BUTTON_X,
	JOY_BUTTON_Y,
	JOY_BUTTON_LEFT_SHOULDER,
	JOY_BUTTON_RIGHT_SHOULDER,
	JOY_BUTTON_LEFT_STICK,
	JOY_BUTTON_RIGHT_STICK,
]
## What a pad's maker calls them, in PAD_FREE's order.
const PAD_NAMES: Dictionary[String, Array] = {
	"xbox": ["A", "B", "X", "Y", "LB", "RB", "L3", "R3"],
	"sony": ["Cross", "Circle", "Square", "Triangle", "L1", "R1", "L3", "R3"],
	"nintendo": ["B", "A", "Y", "X", "L", "R", "L3", "R3"],
}

var _keys: Dictionary[String, Key] = {}
var _pads: Dictionary[String, JoyButton] = {}


func key(action: String) -> Key:
	return _keys.get(action, InputSetup.KEYS_P1[action])


func pad(action: String) -> JoyButton:
	return _pads.get(action, InputSetup.PAD_BUTTONS[action])


## Gives `action` a key by where it is (`physical`) and what is on it (`code`).
## The action that had it takes this one's old key. False when the key has a
## job already.
func bind_key(action: String, physical: Key, code: Key = KEY_NONE) -> bool:
	if not InputSetup.KEYS_P1.has(action) or physical == KEY_NONE:
		return false
	if physical in TAKEN or code in TAKEN:
		return false
	var was := key(action)
	for other: String in InputSetup.KEYS_P1:
		if other != action and key(other) == physical:
			_set_key(other, was)
	_set_key(action, physical)
	return true


## The same for a pad button.
func bind_pad(action: String, button: JoyButton) -> bool:
	if not InputSetup.PAD_BUTTONS.has(action) or not button in PAD_FREE:
		return false
	var was := pad(action)
	for other: String in InputSetup.PAD_BUTTONS:
		if other != action and pad(other) == button:
			_set_pad(other, was)
	_set_pad(action, button)
	return true


func reset() -> void:
	_keys.clear()
	_pads.clear()


func is_default() -> bool:
	return _keys.is_empty() and _pads.is_empty()


func write(cfg: ConfigFile) -> void:
	for action in _keys:
		cfg.set_value("keys", action, OS.get_keycode_string(_keys[action]))
	for action in _pads:
		cfg.set_value("pad", action, int(_pads[action]))


## Reads what `write` wrote. A file edited by hand into two actions on one key
## gives the defaults: a dog who cannot stop is worse than a lost choice.
func read(cfg: ConfigFile) -> void:
	reset()
	for action: String in InputSetup.KEYS_P1:
		var v: Variant = cfg.get_value("keys", action, "")
		var code := OS.find_keycode_from_string(str(v)) if typeof(v) == TYPE_STRING else KEY_NONE
		if code != KEY_NONE and not code in TAKEN:
			_set_key(action, code)
	for action: String in InputSetup.PAD_BUTTONS:
		var v: Variant = cfg.get_value("pad", action, -1)
		if typeof(v) == TYPE_INT and PAD_FREE.has(v):
			var button: JoyButton = v
			_set_pad(action, button)
	var used := {}
	for action: String in InputSetup.KEYS_P1:
		used[key(action)] = true
	var held := {}
	for action: String in InputSetup.PAD_BUTTONS:
		held[pad(action)] = true
	if used.size() < InputSetup.KEYS_P1.size():
		_keys.clear()
	if held.size() < InputSetup.PAD_BUTTONS.size():
		_pads.clear()


## A button's name on a pad that calls itself `pad_name`.
static func pad_label(button: JoyButton, pad_name := "") -> String:
	var at := PAD_FREE.find(button)
	if at < 0:
		return ""
	var by := "xbox"
	var said := pad_name.to_lower()
	for word: String in ["sony", "playstation", "dualshock", "dualsense", "ps3", "ps4", "ps5"]:
		if said.contains(word):
			by = "sony"
	for word: String in ["nintendo", "switch", "joy-con"]:
		if said.contains(word):
			by = "nintendo"
	return PAD_NAMES[by][at]


func _set_key(action: String, to: Key) -> void:
	if to == InputSetup.KEYS_P1[action]:
		_keys.erase(action)
	else:
		_keys[action] = to


func _set_pad(action: String, to: JoyButton) -> void:
	if to == InputSetup.PAD_BUTTONS[action]:
		_pads.erase(action)
	else:
		_pads[action] = to
