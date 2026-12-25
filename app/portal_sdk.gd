class_name PortalSdk
extends RefCounted
## The CrazyGames SDK v3 bridge, ported from PoLR 1 (docs/specs/portal.md).
## Only the "Web (CrazyGames)" export (feature tag `crazygames`) loads the
## SDK; on every other build this is a no-op that makes no network call.
## The page's helper (`window.__polr2CG`, in that preset's head include)
## starts the SDK once the page body exists and swallows its errors.

const HELPER := "window.__polr2CG"
## How often the portal's mute setting is read (s): polled, so the bridge
## needs no JavaScript callbacks.
const MUTE_POLL_S := 0.5

## Set by tests: behave as on the portal and record calls in `events`.
static var testing := false
static var events: Array[String] = []
static var _playing := false
static var _mute_wait := 0.0


static func on_portal() -> bool:
	return testing or (OS.has_feature("web") and OS.has_feature("crazygames"))


## Whether a walk is being played this frame: a live walk with nothing over
## it (no title, menu, map, film, photo mode or results card). Drives and
## replays never count.
static func playing_of(sess: Session) -> bool:
	if sess.world == null or sess.driver != null or sess.playback != null:
		return false
	if sess.title_screen != null and sess.title_screen.visible:
		return false
	if sess.menus_freeze() or not SessionUi.open_overlays(sess).is_empty():
		return false
	if sess.settings_menu != null and sess.settings_menu.showing:
		return false
	return sess.results_card == null or not sess.results_card.shown


## Each frame: gameplayStart and gameplayStop on a change, and the portal's
## mute followed.
static func update(sess: Session, dt: float) -> void:
	if not on_portal():
		return
	set_playing(playing_of(sess))
	_mute_wait -= dt
	if _mute_wait > 0.0 or testing:
		return
	_mute_wait = MUTE_POLL_S
	var v: Variant = JavaScriptBridge.eval("!!(%s && %s.muted)" % [HELPER, HELPER], true)
	var muted: bool = v if typeof(v) == TYPE_BOOL else false
	AudioMute.set_portal(muted)


static func set_playing(p: bool) -> void:
	if not on_portal() or p == _playing:
		return
	_playing = p
	_call("gameplayStart" if p else "gameplayStop")


## A moment worth a celebration on the portal: a new best or a stamp.
static func happytime() -> void:
	if on_portal():
		_call("happytime")


static func reset_for_test(on: bool) -> void:
	testing = on
	events.clear()
	_playing = false
	_mute_wait = 0.0


static func _call(method: String) -> void:
	if testing:
		events.append(method)
		return
	JavaScriptBridge.eval("%s && %s.%s()" % [HELPER, HELPER, method], true)
