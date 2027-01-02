class_name InputSetup
extends RefCounted
## Builds the InputMap from code: named actions per player (p1_, p2_).
## The sim never sees devices, only these action names (ARCHITECTURE.md rule 2).
##
## Alone, player 1 has the whole keyboard (WASD or the arrows, either Shift,
## Space, E Q F for dog business) and every pad. Two at one keyboard: player
## 1 keeps WASD, left Shift, Space and E Q F; player 2 takes the arrows,
## right Shift, right Ctrl and . , / (docs/specs/dog-business.md, Keys). Pads go
## to players in order of connection, and with one pad it is player 2's, so
## the one on the keyboard keeps the keys (`pads_for`).

## Turns the camera to what is worth a look (docs/specs/look-at.md): no act of
## the dog's, so the sim never hears of it.
const LOOK := "look"
const ACTIONS: Array[String] = [
	"move_left",
	"move_right",
	"move_up",
	"move_down",
	"sprint",
	"plant",
	"sniff",
	"mark",
	"dig",
	LOOK
]
## Dog business actions and their InputFrame bits.
const BUSINESS: Dictionary[String, InputFrame.Act] = {
	"sniff": InputFrame.Act.SNIFF,
	"mark": InputFrame.Act.MARK,
	"dig": InputFrame.Act.DIG,
}

const KEYS_P1: Dictionary[String, Key] = {
	"move_left": KEY_A,
	"move_right": KEY_D,
	"move_up": KEY_W,
	"move_down": KEY_S,
	"sprint": KEY_SHIFT,
	"plant": KEY_SPACE,
	"sniff": KEY_E,
	"mark": KEY_Q,
	"dig": KEY_F,
	"look": KEY_Y,
}

## Player 1's arrows when alone; player 2's keys when two share the keyboard.
const KEYS_ARROWS: Dictionary[String, Key] = {
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
}

## Player 2's right-hand modifiers at a shared keyboard.
const KEYS_P2: Dictionary[String, Key] = {
	"sprint": KEY_SHIFT,
	"plant": KEY_CTRL,
}

## Player 2's dog business at a shared keyboard, by the arrows.
const KEYS_P2_BUSINESS: Dictionary[String, Key] = {
	"sniff": KEY_PERIOD,
	"mark": KEY_COMMA,
	"dig": KEY_SLASH,
}

const PAD_AXES: Dictionary[String, Array] = {
	"move_left": [JOY_AXIS_LEFT_X, -1.0],
	"move_right": [JOY_AXIS_LEFT_X, 1.0],
	"move_up": [JOY_AXIS_LEFT_Y, -1.0],
	"move_down": [JOY_AXIS_LEFT_Y, 1.0],
}

const PAD_BUTTONS: Dictionary[String, JoyButton] = {
	"sprint": JOY_BUTTON_RIGHT_SHOULDER,
	"plant": JOY_BUTTON_A,
	"sniff": JOY_BUTTON_X,
	"mark": JOY_BUTTON_Y,
	"dig": JOY_BUTTON_B,
	"look": JOY_BUTTON_LEFT_SHOULDER,
}

const PLAYERS := SimWorld.MAX_PAIRS
const STICK_DEADZONE := 0.2
## A pad device for "every pad" (InputMap's all-devices id); NO_PAD for none.
const ALL_PADS := -1
const NO_PAD := -2

## The player's own choice of keys and buttons; the defaults until the app
## reads theirs.
static var binds := KeyBinds.new()


static func action_name(player: int, action: String) -> String:
	return "p%d_%s" % [player + 1, action]


## Which pad device each player reads, given the session's player count and
## the connected pads in order: alone, every pad; two with one pad, player 2
## has it; two with two or more, the first two in order.
static func pads_for(players: int, pads: Array[int]) -> Array[int]:
	if players <= 1:
		return [ALL_PADS, NO_PAD]
	if pads.is_empty():
		return [NO_PAD, NO_PAD]
	if pads.size() == 1:
		return [NO_PAD, pads[0]]
	return [pads[0], pads[1]]


## Maps every player's actions for a session of `players` with these pads
## connected (Input.get_connected_joypads()).
static func install(players := 1, pads: Array[int] = []) -> void:
	var devices := pads_for(players, pads)
	for player in PLAYERS:
		for action in ACTIONS:
			var name := action_name(player, action)
			if InputMap.has_action(name):
				InputMap.erase_action(name)
			InputMap.add_action(name, STICK_DEADZONE)
			for key in _keys(player, players, action):
				InputMap.action_add_event(name, key)
			var device := devices[player]
			if device == NO_PAD:
				continue
			if PAD_AXES.has(action):
				var motion := InputEventJoypadMotion.new()
				motion.device = device
				motion.axis = PAD_AXES[action][0]
				motion.axis_value = PAD_AXES[action][1]
				InputMap.action_add_event(name, motion)
			if PAD_BUTTONS.has(action):
				var button := InputEventJoypadButton.new()
				button.device = device
				button.button_index = binds.pad(action)
				InputMap.action_add_event(name, button)
	_let_a_pad_accept()


## The engine's own "accept" has keys and no pad button, so A pressed nothing
## on any screen. Which button it is never changes with the player's choice.
static func _let_a_pad_accept() -> void:
	var a := InputEventJoypadButton.new()
	a.button_index = JOY_BUTTON_A
	a.device = ALL_PADS
	if not InputMap.action_has_event("ui_accept", a):
		InputMap.action_add_event("ui_accept", a)


static func _keys(player: int, players: int, action: String) -> Array[InputEventKey]:
	var out: Array[InputEventKey] = []
	var shared := players > 1
	if player == 0:
		if KEYS_P1.has(action):
			# Two at one keyboard: the right-hand modifiers are player 2's.
			var mine := binds.key(action)
			var left := shared and mine == KEY_SHIFT
			out.append(_key(mine, KEY_LOCATION_LEFT if left else KEY_LOCATION_UNSPECIFIED))
		if not shared and KEYS_ARROWS.has(action):
			out.append(_key(KEYS_ARROWS[action], KEY_LOCATION_UNSPECIFIED))
	elif shared:
		if KEYS_ARROWS.has(action):
			out.append(_key(KEYS_ARROWS[action], KEY_LOCATION_UNSPECIFIED))
		if KEYS_P2.has(action):
			out.append(_key(KEYS_P2[action], KEY_LOCATION_RIGHT))
		if KEYS_P2_BUSINESS.has(action):
			out.append(_key(KEYS_P2_BUSINESS[action], KEY_LOCATION_UNSPECIFIED))
	return out


## The key player `player` presses for `action` in a session of `players`,
## as this keyboard's layout labels it ("E"), or "" for none.
static func key_label(player: int, players: int, action: String) -> String:
	var keys := _keys(player, players, action)
	if keys.is_empty():
		return ""
	var physical := keys[0].physical_keycode
	# headless and the web display servers cannot read the layout
	if DisplayServer.get_name() == "headless" or OS.has_feature("web"):
		return OS.get_keycode_string(physical)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(physical))


static func _key(keycode: Key, location: KeyLocation) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.location = location
	return key


## Each dog's business keys as this keyboard labels them, for the prompt.
static func business_keys(players: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in players:
		var keys: Dictionary[int, String] = {}
		for act: String in BUSINESS:
			keys[DogBusiness.ACTS[act]] = key_label(p, players, act)
		out.append(keys)
	return out


## The same, with a pad's buttons for whoever holds one: alone, when a pad is
## what was last touched; two, the pads given out by `pads_for`.
static func business_labels(players: int, pads: Array[int], on_pad: bool) -> Array[Dictionary]:
	var out := business_keys(players)
	var held := pads_for(players, pads)
	for p in players:
		var with_pad := on_pad and not pads.is_empty() if players == 1 else held[p] != NO_PAD
		if not with_pad:
			continue
		var maker := Input.get_joy_name(pads[0] if held[p] == ALL_PADS else held[p])
		for act: String in BUSINESS:
			out[p][DogBusiness.ACTS[act]] = KeyBinds.pad_label(binds.pad(act), maker)
	return out


## Converts device input through each player's held ControlFrame.
static func read_devices(
	players: int, camera: FollowCamera, split: SplitScreen, frames: Array[ControlFrame]
) -> Array[InputFrame]:
	var out: Array[InputFrame] = []
	for p in players:
		var raw := Input.get_vector(
			action_name(p, "move_left"),
			action_name(p, "move_right"),
			action_name(p, "move_up"),
			action_name(p, "move_down")
		)
		if p == 0 and TouchControls.active and raw.length_squared() < 0.0001:
			raw = TouchControls.move
		var move := raw
		if camera != null and p < frames.size():
			var cam := split.camera_for(p, camera) if split != null else camera
			move = cam.steer(frames[p], raw, SimClock.DT)
		var bits := TouchControls.bits if (p == 0 and TouchControls.active) else 0
		if Input.is_action_pressed(action_name(p, "sprint")):
			bits |= InputFrame.Act.SPRINT
		if Input.is_action_pressed(action_name(p, "plant")):
			bits |= InputFrame.Act.PLANT
		for act: String in BUSINESS:
			if Input.is_action_pressed(action_name(p, act)):
				bits |= BUSINESS[act]
		out.append(InputFrame.make(move, bits))
	return out
