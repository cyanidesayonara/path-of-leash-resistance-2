class_name InputSetup
extends RefCounted
## Builds the InputMap from code: named actions per player (p1_, p2_).
## The sim never sees devices, only these action names (ARCHITECTURE.md rule 2).
##
## Alone, player 1 has the whole keyboard (WASD or the arrows, either Shift,
## Space) and every pad. Two at one keyboard: player 1 keeps WASD, left Shift
## and Space; player 2 takes the arrows, right Shift and right Ctrl. Pads go
## to players in order of connection, and with one pad it is player 2's, so
## the one on the keyboard keeps the keys (`pads_for`).

const ACTIONS: Array[String] = [
	"move_left", "move_right", "move_up", "move_down", "sprint", "plant"
]

const KEYS_P1: Dictionary[String, Key] = {
	"move_left": KEY_A,
	"move_right": KEY_D,
	"move_up": KEY_W,
	"move_down": KEY_S,
	"sprint": KEY_SHIFT,
	"plant": KEY_SPACE,
}

## Player 1's arrows when alone; player 2's keys when two share the keyboard.
const KEYS_ARROWS: Dictionary[String, Key] = {
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
}

const KEYS_P2: Dictionary[String, Key] = {
	"sprint": KEY_SHIFT,
	"plant": KEY_CTRL,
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
}

const PLAYERS := SimWorld.MAX_PAIRS
const STICK_DEADZONE := 0.2
## A pad device for "every pad" (InputMap's all-devices id); NO_PAD for none.
const ALL_PADS := -1
const NO_PAD := -2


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
				button.button_index = PAD_BUTTONS[action]
				InputMap.action_add_event(name, button)


static func _keys(player: int, players: int, action: String) -> Array[InputEventKey]:
	var out: Array[InputEventKey] = []
	var shared := players > 1
	if player == 0:
		if KEYS_P1.has(action):
			# Two at one keyboard: the right-hand modifiers are player 2's.
			var left := shared and (action == "sprint")
			out.append(
				_key(KEYS_P1[action], KEY_LOCATION_LEFT if left else KEY_LOCATION_UNSPECIFIED)
			)
		if not shared and KEYS_ARROWS.has(action):
			out.append(_key(KEYS_ARROWS[action], KEY_LOCATION_UNSPECIFIED))
	elif shared:
		if KEYS_ARROWS.has(action):
			out.append(_key(KEYS_ARROWS[action], KEY_LOCATION_UNSPECIFIED))
		if KEYS_P2.has(action):
			out.append(_key(KEYS_P2[action], KEY_LOCATION_RIGHT))
	return out


static func _key(keycode: Key, location: KeyLocation) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.location = location
	return key
