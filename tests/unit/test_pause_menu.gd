extends TestCase
## PauseMenu key handling: Tab opens/closes everywhere; Esc closes and is
## consumed; Esc opens only in standalone play (never hijacking PlaytestHub).


func test_pause_menu_keys_and_playtest_esc_safety() -> void:
	var pm := PauseMenu.new()
	check(not pm.showing and not pm.visible, "hidden initially")
	check(not pm.handle_key(KEY_ESCAPE, false), "Esc ignored in playtest when closed")
	check(not pm.showing, "still closed")
	check(pm.handle_key(KEY_TAB, false), "Tab opens pause menu")
	check(pm.showing and pm.visible, "open after Tab")
	check(pm.handle_key(KEY_ESCAPE, false), "Esc closes pause menu and is consumed")
	check(not pm.showing, "closed after Esc")
	check(pm.handle_key(KEY_ESCAPE, true), "Esc opens pause menu in standalone play")
	check(pm.showing, "open after standalone Esc")
	var picked: Array[int] = [-1]
	pm.key_picked.connect(func(k: Key) -> void: picked[0] = k)
	pm._pick("photo", KEY_P)
	check(not pm.showing, "picking action closes menu")
	check_eq(picked[0], KEY_P, "emits chosen key")
	pm.free()


func test_session_consumes_esc_closing_pause_menu() -> void:
	var sess := Session.new()
	sess.own_options = true
	sess.options = {PlaytestRunner.IN_PLAYTEST: "1"}
	sess.pause_menu = PauseMenu.new()
	sess.add_child(sess.pause_menu)
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	check(sess.handle_unhandled_key(tab), "Tab consumed to open pause menu")
	check(sess.pause_menu.showing, "pause menu opened")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	check(sess.handle_unhandled_key(esc), "Esc consumed while pause menu is open")
	check(not sess.pause_menu.showing, "Esc closed pause menu")
	check(
		not sess.handle_unhandled_key(esc),
		"second Esc passes through to PlaytestHub in a playtest's try"
	)
	sess.free()


func test_esc_still_pauses_after_a_switch_of_walk() -> void:
	# switch_walk hands the next session its options (own_options), which
	# once made Esc pass through as if in a playtest (backlog T12)
	var sess := Session.new()
	sess.own_options = true
	sess.options = {"mission": "res://data/missions/first_walk.json"}
	sess.pause_menu = PauseMenu.new()
	sess.add_child(sess.pause_menu)
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	check(sess.handle_unhandled_key(esc), "Esc consumed in standalone play")
	check(sess.pause_menu.showing, "Esc opened the pause menu")
	sess.free()


func test_the_pause_menu_takes_every_key_while_it_shows() -> void:
	var pm := PauseMenu.new()
	var picked: Array[int] = []
	pm.key_picked.connect(func(k: Key) -> void: picked.append(k))
	pm.open()
	check(pm.handle_key(KEY_W, false), "a key with no item is taken")
	check(pm.showing, "and the menu stays")
	check(pm.handle_key(KEY_P, false), "an item's key is taken")
	check(not pm.showing, "and picks the item, closing the menu")
	check_eq(picked, [KEY_P] as Array[int], "photo mode was picked")
	pm.open(false)
	pm.handle_key(KEY_R, false, false)
	check(pm.showing, "R picks nothing where a walk cannot restart")
	check_eq(picked.size(), 1, "nothing more picked")
	pm.free()


func test_m_is_only_the_flag_key() -> void:
	# M once opened the walks menu and, in a playtest, flagged the moment
	# too (Santtu, PR 105): the walks menu is the pause menu's, the title's
	# and the results card's now, and the metro map (T) picks walks as well
	var sess := Session.new()
	sess.mission_menu = MissionMenu.new()
	sess.add_child(sess.mission_menu)
	var m := InputEventKey.new()
	m.keycode = KEY_M
	m.pressed = true
	check(not sess.handle_unhandled_key(m), "M passes through to the playtest hub")
	check(not sess.mission_menu.visible, "M opens no walks menu")
	sess.free()


func test_switch_walk_is_picked_by_click_and_never_quits() -> void:
	# its key is KEY_NONE, which key_picked reads as Quit
	var pm := PauseMenu.new()
	var keys: Array[int] = []
	var walks: Array[int] = []
	pm.key_picked.connect(func(k: Key) -> void: keys.append(k))
	pm.walks_picked.connect(func() -> void: walks.append(1))
	pm.open()
	pm._pick("walks", KEY_NONE)
	check_eq(walks.size(), 1, "Switch Walk asks for the walks menu")
	check(keys.is_empty(), "and sends no key, so no Quit")
	pm.open()
	check(pm.handle_key(KEY_M, false), "M is taken while the menu shows")
	check(pm.showing and walks.size() == 1, "but picks nothing")
	pm.free()


func test_tab_closes_the_menu_while_a_button_has_focus() -> void:
	# found by the monkey: Esc, Tab, Enter restarted the walk, since the
	# focused Resume took Tab as "next button" and Enter pressed Restart
	var pm := PauseMenu.new()
	var root := Engine.get_main_loop() as SceneTree
	root.root.add_child(pm)
	pm._ready()
	pm.open()
	check(pm.showing, "open")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	pm._input(tab)  # the runner delivers no input: call what the viewport calls
	check(not pm.showing, "Tab closed the menu, not moved its focus")
	pm.free()
