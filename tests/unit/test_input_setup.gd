extends TestCase
## Player 1 moves with WASD and with the arrow keys; player 2 has no keys.


func _pressed(keycode: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.pressed = true
	return key


func test_wasd_and_arrows_both_move_player_one() -> void:
	InputSetup.install()
	var pairs: Dictionary[String, Array] = {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
	}
	for action: String in pairs:
		for keycode: Key in pairs[action]:
			var event := _pressed(keycode)
			check(
				InputMap.event_is_action(event, "p1_" + action),
				"%s moves p1 %s" % [keycode, action]
			)
			check(
				not InputMap.event_is_action(event, "p2_" + action), "%s leaves p2 alone" % keycode
			)
