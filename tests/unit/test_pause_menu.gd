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
		"second Esc passes through to PlaytestHub when own_options is true"
	)
	sess.free()
