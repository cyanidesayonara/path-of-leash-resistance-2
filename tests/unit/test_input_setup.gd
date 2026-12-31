extends TestCase
## Alone, player 1 moves with WASD and the arrows. Two at one keyboard,
## player 2 takes the arrows and the right-hand Shift and Ctrl. Pads go to
## players by `pads_for`.


func _pressed(keycode: Key, location := KEY_LOCATION_UNSPECIFIED) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = keycode
	key.location = location
	key.pressed = true
	return key


func _pad_button(device: int) -> InputEventJoypadButton:
	var b := InputEventJoypadButton.new()
	b.device = device
	b.button_index = JOY_BUTTON_A
	b.pressed = true
	return b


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


func test_alone_either_shift_sprints() -> void:
	InputSetup.install()
	check(InputMap.event_is_action(_pressed(KEY_SHIFT, KEY_LOCATION_LEFT), "p1_sprint"), "left")
	check(InputMap.event_is_action(_pressed(KEY_SHIFT, KEY_LOCATION_RIGHT), "p1_sprint"), "right")


func test_two_at_one_keyboard_split_the_keys() -> void:
	InputSetup.install(2)
	check(InputMap.event_is_action(_pressed(KEY_W), "p1_move_up"), "W is p1's")
	check(not InputMap.event_is_action(_pressed(KEY_W), "p2_move_up"), "W is not p2's")
	check(InputMap.event_is_action(_pressed(KEY_UP), "p2_move_up"), "up arrow is p2's")
	check(not InputMap.event_is_action(_pressed(KEY_UP), "p1_move_up"), "up arrow is not p1's")
	var lshift := _pressed(KEY_SHIFT, KEY_LOCATION_LEFT)
	var rshift := _pressed(KEY_SHIFT, KEY_LOCATION_RIGHT)
	check(InputMap.event_is_action(lshift, "p1_sprint"), "left Shift sprints p1")
	check(not InputMap.event_is_action(lshift, "p2_sprint"), "left Shift leaves p2")
	check(InputMap.event_is_action(rshift, "p2_sprint"), "right Shift sprints p2")
	check(not InputMap.event_is_action(rshift, "p1_sprint"), "right Shift leaves p1")
	check(InputMap.event_is_action(_pressed(KEY_SPACE), "p1_plant"), "Space plants p1")
	check(
		InputMap.event_is_action(_pressed(KEY_CTRL, KEY_LOCATION_RIGHT), "p2_plant"),
		"right Ctrl plants p2"
	)
	check(
		not InputMap.event_is_action(_pressed(KEY_CTRL, KEY_LOCATION_LEFT), "p2_plant"),
		"left Ctrl does not"
	)
	InputSetup.install()


func test_dog_business_keys() -> void:
	InputSetup.install()
	check(InputMap.event_is_action(_pressed(KEY_E), "p1_sniff"), "E sniffs alone")
	check(InputMap.event_is_action(_pressed(KEY_Q), "p1_mark"), "Q marks")
	check(InputMap.event_is_action(_pressed(KEY_F), "p1_dig"), "F digs")
	InputSetup.install(2)
	check(InputMap.event_is_action(_pressed(KEY_E), "p1_sniff"), "E stays player 1's")
	check(not InputMap.event_is_action(_pressed(KEY_E), "p2_sniff"), "not player 2's")
	check(InputMap.event_is_action(_pressed(KEY_PERIOD), "p2_sniff"), ". sniffs p2")
	check(InputMap.event_is_action(_pressed(KEY_COMMA), "p2_mark"), ", marks p2")
	check(InputMap.event_is_action(_pressed(KEY_SLASH), "p2_dig"), "/ digs p2")
	check(InputSetup.key_label(1, 2, "dig") != "", "a label for the prompt")
	InputSetup.install()


func test_pads_for() -> void:
	var none: Array[int] = []
	var one: Array[int] = [3]
	var two: Array[int] = [3, 5]
	check_eq(InputSetup.pads_for(1, two), [InputSetup.ALL_PADS, InputSetup.NO_PAD], "alone: all")
	check_eq(InputSetup.pads_for(2, none), [InputSetup.NO_PAD, InputSetup.NO_PAD], "no pads")
	check_eq(InputSetup.pads_for(2, one), [InputSetup.NO_PAD, 3], "one pad: p2's")
	check_eq(InputSetup.pads_for(2, two), [3, 5], "two pads in order")


func test_start_on_a_second_pad_asks_to_join() -> void:
	var two: Array[int] = [3, 5]
	check(SessionKeys.asks_to_join(1, two, 5), "alone, the pad that came second")
	check(not SessionKeys.asks_to_join(1, two, 3), "not the player's own")
	check(not SessionKeys.asks_to_join(1, [3] as Array[int], 3), "nor the only one")
	check(not SessionKeys.asks_to_join(2, two, 5), "nor once two are walking")


func test_one_pad_with_two_players_is_player_two() -> void:
	var one: Array[int] = [0]
	InputSetup.install(2, one)
	check(InputMap.event_is_action(_pad_button(0), "p2_plant"), "pad 0 plants p2")
	check(not InputMap.event_is_action(_pad_button(0), "p1_plant"), "and not p1")
	InputSetup.install()


func test_alone_any_pad_moves_player_one() -> void:
	InputSetup.install(1, [] as Array[int])
	check(InputMap.event_is_action(_pad_button(4), "p1_plant"), "pad 4 plants p1")
