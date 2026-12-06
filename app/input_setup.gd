class_name InputSetup
extends RefCounted
## Builds the InputMap from code: named actions per player (p1_, p2_).
## The sim never sees devices, only these action names (ARCHITECTURE.md rule 2).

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

## Player 1 also moves with the arrow keys.
const KEYS_P1_ALT: Dictionary[String, Key] = {
	"move_left": KEY_LEFT,
	"move_right": KEY_RIGHT,
	"move_up": KEY_UP,
	"move_down": KEY_DOWN,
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


static func action_name(player: int, action: String) -> String:
	return "p%d_%s" % [player + 1, action]


static func install() -> void:
	for player in PLAYERS:
		for action in ACTIONS:
			var name := action_name(player, action)
			if InputMap.has_action(name):
				InputMap.erase_action(name)
			InputMap.add_action(name, STICK_DEADZONE)
			for keys: Dictionary[String, Key] in [KEYS_P1, KEYS_P1_ALT]:
				if player == 0 and keys.has(action):
					var key := InputEventKey.new()
					key.physical_keycode = keys[action]
					InputMap.action_add_event(name, key)
			if PAD_AXES.has(action):
				var motion := InputEventJoypadMotion.new()
				motion.device = player
				motion.axis = PAD_AXES[action][0]
				motion.axis_value = PAD_AXES[action][1]
				InputMap.action_add_event(name, motion)
			if PAD_BUTTONS.has(action):
				var button := InputEventJoypadButton.new()
				button.device = player
				button.button_index = PAD_BUTTONS[action]
				InputMap.action_add_event(name, button)
