class_name Look
extends Node3D
## The look under test (backlog 20, docs/specs/look.md): the sun and sky,
## the global illumination, the tilt-shift lens and the leash's outline,
## each switchable in play so Santtu picks by playing: L cycles the lens,
## G the illumination, O the outline. The lens draws only in the zoomed-out
## overview (V, Overview; DECISIONS.md 23); play stays sharp. Options,
## after `--`:
##   --lens=off|subtle|full (full)   --gi=none|ssao|ssil|sdfgi   --outline=1
## The renderer is Godot's own option, before `--`: --rendering-method mobile.

signal changed(text: String)

enum Gi { NONE, SSAO, SSIL, SDFGI }

const GI_NAMES: Array[String] = ["none", "ssao", "ssil", "sdfgi"]
## The leash outline grows its tube by this much (m; the tube is 0.018).
const OUTLINE_GROW := 0.008  # m
const OUTLINE_COLOR := Color("#2b2118")

var lens_setting := TiltShiftLens.Setting.FULL
var gi := Gi.SSAO
var outline := false
var lens := TiltShiftLens.new()
var env: Environment
var effect: TiltShiftEffect
var _ropes: RopeView
var _sharp := PackedVector2Array()
var _told_refused := false


static func parse_gi(text: String) -> Gi:
	var i := GI_NAMES.find(text)
	return Gi.SSAO if i < 0 else (i as Gi)


## Builds the sun, sky and environment, and takes the options.
func setup(opts: Dictionary[String, String], ropes: RopeView) -> void:
	_ropes = ropes
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.shadow_enabled = true
	sun.light_energy = 1.1
	add_child(sun)
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("#7fa6c9")
	sky.sky_horizon_color = Color("#e8d9c0")
	sky.ground_horizon_color = Color("#e8d9c0")
	sky.ground_bottom_color = Color("#c9b99a")
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	effect = TiltShiftEffect.new()
	var comp := Compositor.new()
	comp.compositor_effects = [effect]
	var we := WorldEnvironment.new()
	we.environment = env
	we.compositor = comp
	add_child(we)
	var lens_arg: String = opts.get("lens", "full")
	var gi_arg: String = opts.get("gi", "ssao")
	var outline_arg: String = opts.get("outline", "")
	set_lens(TiltShiftLens.parse(lens_arg))
	set_gi(parse_gi(gi_arg))
	set_outline(outline_arg == "1")


func set_lens(s: TiltShiftLens.Setting) -> void:
	lens_setting = s
	_announce()


func set_gi(g: Gi) -> void:
	gi = g
	env.ssao_enabled = g != Gi.NONE
	env.ssil_enabled = g == Gi.SSIL
	env.sdfgi_enabled = g == Gi.SDFGI
	_announce()


func set_outline(on: bool) -> void:
	outline = on
	if _ropes != null:
		_ropes.set_outline(OUTLINE_GROW if on else 0.0, OUTLINE_COLOR)
	_announce()


## Frames the lens round `sharp` (world points that must stay in focus)
## as `camera` sees them, for a view that gets `share` of the lens (none in
## play, all of it zoomed out: DECISIONS.md 23), and grades the picture to
## its strength.
func update(camera: Camera3D, sharp: Array[Vector3], share: float) -> void:
	var to_view := camera.global_transform.affine_inverse()
	var size := camera.get_viewport().get_visible_rect().size
	_sharp.clear()
	for p in sharp:
		var depth := -(to_view * p).z
		if depth <= camera.near:
			continue
		var px := camera.unproject_position(p)
		_sharp.append(Vector2(1.0 - 2.0 * px.y / size.y, depth))
	lens.frame(_sharp, lens_setting, share)
	effect.show_lens(lens)
	if not _told_refused and lens.strength > 0.0 and not effect.can_draw():
		_told_refused = true
		_announce()
	# The grade is the lens's: where the lens cannot draw, no grade either.
	var graded := lens.strength if effect.can_draw() else 0.0
	env.adjustment_enabled = graded > 0.0
	env.adjustment_saturation = 1.0 + TiltShiftLens.SATURATION * graded
	env.adjustment_contrast = 1.0 + TiltShiftLens.CONTRAST * graded


func handle_key(keycode: Key) -> bool:
	match keycode:
		KEY_L:
			set_lens(TiltShiftLens.next_setting(lens_setting))
		KEY_G:
			set_gi(((gi + 1) % Gi.size()) as Gi)
		KEY_O:
			set_outline(not outline)
		_:
			return false
	return true


## The look in one line: what each switch is set to, and the renderer.
func describe() -> String:
	var method := RenderingServer.get_current_rendering_method()
	var lens_text := TiltShiftLens.setting_name(lens_setting)
	if lens_setting != TiltShiftLens.Setting.OFF and effect != null and not effect.can_draw():
		lens_text += " (not on this renderer)"
	var gi_text := GI_NAMES[gi]
	if gi != Gi.NONE and method != "forward_plus":
		gi_text += " (Forward+ only)"
	return "lens %s, gi %s, outline %s, %s" % [lens_text, gi_text, _on(outline), method]


func _announce() -> void:
	if env != null:
		changed.emit(describe())


static func _on(b: bool) -> String:
	return "on" if b else "off"
