extends TestCase
## PortalSdk (docs/specs/portal.md): a no-op off the portal; on it, one
## gameplayStart per start and one gameplayStop per stop, never repeated.


func test_off_the_portal_nothing_is_called() -> void:
	PortalSdk.reset_for_test(false)
	check(not PortalSdk.on_portal(), "a desktop or itch build is not the portal")
	PortalSdk.set_playing(true)
	PortalSdk.happytime()
	check_eq(PortalSdk.events, [] as Array[String], "no calls")


func test_on_the_portal_each_change_is_one_call() -> void:
	PortalSdk.reset_for_test(true)
	PortalSdk.set_playing(true)
	PortalSdk.set_playing(true)
	PortalSdk.set_playing(false)
	PortalSdk.set_playing(false)
	PortalSdk.happytime()
	PortalSdk.set_playing(true)
	var want: Array[String] = ["gameplayStart", "gameplayStop", "happytime", "gameplayStart"]
	check_eq(PortalSdk.events, want, "start, stop, happytime, start")
	PortalSdk.reset_for_test(false)


func test_a_walk_counts_as_played_only_with_nothing_over_it() -> void:
	var sess := Session.new()
	check(not PortalSdk.playing_of(sess), "no world, no walk")
	sess.world = SimWorld.new(1, 1)
	check(PortalSdk.playing_of(sess), "a live walk is played")
	sess.pause_menu = PauseMenu.new()
	sess.pause_menu.showing = true
	check(not PortalSdk.playing_of(sess), "not under the pause menu")
	sess.pause_menu.showing = false
	sess.transit_map = TransitMap.new()
	sess.transit_map.visible = true
	check(not PortalSdk.playing_of(sess), "not with the metro map open")
	sess.transit_map.visible = false
	sess.results_card = ResultsCard.new()
	sess.results_card.shown = true
	check(not PortalSdk.playing_of(sess), "not on the results card")
	sess.results_card.shown = false
	sess.playback = Replay.new()
	check(not PortalSdk.playing_of(sess), "a replay is never played")
	for n: Node in [sess.pause_menu, sess.transit_map, sess.results_card]:
		n.free()
	sess.free()
