class_name GameSettings
extends RefCounted
## The player's settings (docs/specs/settings.md): volumes, the window and
## the picture, in user://settings.cfg apart from the progress save, so a
## new save keeps them. `apply` sets them on the engine; drives and tests
## never read the file.

const PATH := "user://settings.cfg"
## Render scales the menu offers, as 3D resolution fractions.
const SCALES: Array[float] = [0.5, 0.67, 0.75, 0.85, 1.0]

var master := 0.9
var music := 0.7
var effects := 0.85
var fullscreen := false
var vsync := true
var render_scale := 1.0
var has_render_scale := false
## The controls legend at the bottom right of play (H toggles it too).
var show_hints := true
## The small map at the bottom left of play (docs/specs/hud-wayfinding.md).
var small_map := true
## The walk pauses when the window goes behind another.
var pause_unfocused := true
## The player's own keys and buttons (docs/specs/controls.md).
var binds := KeyBinds.new()
## "" for the system's, or one of Words.LANGS.
var language := ""


static func load_from(path := PATH) -> GameSettings:
	var out := GameSettings.new()
	var cfg := ConfigFile.new()
	if path == "" or cfg.load(path) != OK:
		return out
	out.master = _num(cfg, "audio", "master", out.master)
	out.music = _num(cfg, "audio", "music", out.music)
	out.effects = _num(cfg, "audio", "effects", out.effects)
	out.fullscreen = _bool(cfg, "display", "fullscreen", out.fullscreen)
	out.vsync = _bool(cfg, "display", "vsync", out.vsync)
	out.has_render_scale = cfg.has_section_key("display", "render_scale")
	out.render_scale = _num(cfg, "display", "render_scale", out.render_scale)
	out.show_hints = _bool(cfg, "game", "show_hints", out.show_hints)
	out.small_map = _bool(cfg, "game", "small_map", out.small_map)
	out.pause_unfocused = _bool(cfg, "game", "pause_unfocused", out.pause_unfocused)
	out.binds.read(cfg)
	var lang: Variant = cfg.get_value("game", "language", "")
	if typeof(lang) == TYPE_STRING:
		out.set_value("language", lang)
	out.clamp_values()
	return out


func save_to(path := PATH) -> bool:
	if path == "":
		return false
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master", master)
	cfg.set_value("audio", "music", music)
	cfg.set_value("audio", "effects", effects)
	cfg.set_value("display", "fullscreen", fullscreen)
	cfg.set_value("display", "vsync", vsync)
	cfg.set_value("display", "render_scale", render_scale)
	cfg.set_value("game", "show_hints", show_hints)
	cfg.set_value("game", "small_map", small_map)
	cfg.set_value("game", "pause_unfocused", pause_unfocused)
	cfg.set_value("game", "language", language)
	binds.write(cfg)
	return cfg.save(path) == OK


func clamp_values() -> void:
	master = clampf(master, 0.0, 1.0)
	music = clampf(music, 0.0, 1.0)
	effects = clampf(effects, 0.0, 1.0)
	var best := SCALES[-1]
	for s in SCALES:
		if absf(s - render_scale) < absf(best - render_scale):
			best = s
	render_scale = best


## The values as the settings menu shows them.
func to_dict() -> Dictionary[String, Variant]:
	return {
		"master": master,
		"music": music,
		"effects": effects,
		"fullscreen": fullscreen,
		"vsync": vsync,
		"render_scale": render_scale,
		"show_hints": show_hints,
		"small_map": small_map,
		"pause_unfocused": pause_unfocused,
		"language": language,
	}


## One value from the menu; false for a key it does not know.
func set_value(key: String, value: Variant) -> bool:
	match key:
		"master", "music", "effects", "render_scale":
			if typeof(value) != TYPE_FLOAT and typeof(value) != TYPE_INT:
				return false
			var f: float = value
			set(key, f)
			if key == "render_scale":
				has_render_scale = true
		"fullscreen", "vsync", "show_hints", "small_map", "pause_unfocused":
			if typeof(value) != TYPE_BOOL:
				return false
			var b: bool = value
			set(key, b)
		"language":
			if typeof(value) != TYPE_STRING:
				return false
			var lang: String = value
			if lang != "" and not Words.LANGS.has(lang):
				return false
			language = lang
		_:
			return false
	clamp_values()
	return true


## The volumes, always; the window and picture only in a real window.
func apply(viewport: Viewport, window_too := true) -> void:
	AudioBuses.ensure()
	AudioBuses.set_level(AudioBuses.MASTER, master)
	AudioBuses.set_level(AudioBuses.MUSIC, music)
	AudioBuses.set_level(AudioBuses.EFFECTS, effects)
	if viewport != null:
		viewport.scaling_3d_scale = render_scale
	if not window_too or DisplayServer.get_name() == "headless":
		return
	var want := (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != want:
		DisplayServer.window_set_mode(want)
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED
	)


static func _num(cfg: ConfigFile, sec: String, key: String, fallback: float) -> float:
	var v: Variant = cfg.get_value(sec, key, fallback)
	if typeof(v) == TYPE_FLOAT or typeof(v) == TYPE_INT:
		var f: float = v
		return f
	return fallback


static func _bool(cfg: ConfigFile, sec: String, key: String, fallback: bool) -> bool:
	var v: Variant = cfg.get_value(sec, key, fallback)
	if typeof(v) == TYPE_BOOL:
		var b: bool = v
		return b
	return fallback
