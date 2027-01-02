class_name Look
extends Node3D
## The look under test (backlog 20, docs/specs/look.md): the sun and sky,
## the global illumination, the tilt-shift lens and the leash's outline,
## each switchable in play so Santtu picks by playing: K cycles the
## light (LightPreset), L the lens, G the illumination, O the outline.
## The lens draws only in the zoomed-out overview (V, Overview;
## DECISIONS.md 23); play stays sharp. Options,
## after `--`:
##   --lens=off|subtle|full (full)   --gi=none|ssao|ssil|sdfgi   --outline=1
##   --light=day|golden|dawn|night|cloudy (day)
## The renderer is Godot's own option, before `--`: --rendering-method mobile.

signal changed(text: String)
signal light_blended(t: float)

enum Gi { NONE, SSAO, SSIL, SDFGI }

const GI_NAMES: Array[String] = ["none", "ssao", "ssil", "sdfgi"]
## The leash outline grows its tube by this much (m; the tube is 0.018).
const OUTLINE_GROW := 0.008  # m
const OUTLINE_COLOR := Color("#2b2118")
## How much of the haze is left zoomed all the way out: from up there the
## whole barri lies as far off as a hill does in play.
const OVERVIEW_HAZE := 0.25
## Seen from above, noon is all sunlit roofs and paving, which burn out at the
## street's exposure; the low sun and the night do not.
const OVERVIEW_EXPOSURE := 0.6
## Seconds for the sun to swing between day and golden hour when K is pressed.
const LIGHT_TRANSITION := 1.4  # s
const DUSK_LAMPS := 0.6  # how much the lamps show while there is a sun

var light := LightPreset.Setting.DAY
var lens_setting := TiltShiftLens.Setting.FULL
var gi := Gi.SSAO
var outline := false
var lens := TiltShiftLens.new()
var env: Environment
var effect: TiltShiftEffect
## The barri's light and haze (BarriStyle); null is the plain preset.
var style: BarriStyle
var _ropes: RopeView
var _sun: DirectionalLight3D
var _sky: ProceduralSkyMaterial
var _sharp := PackedVector2Array()
var _told_refused := false
var _light_t := 0.0
var _light_target := 0.0
var _clouds := 0.0
## The light's own haze, before the overview thins it.
var _haze := 0.0
var _exposure := 1.0
var _lamps: NightGlow


## The barri whose windows, lamps and far hills follow the light.
func city(greybox: Node3D, layout: Layout, skyline: SkylineLandmarks) -> void:
	_lamps = NightGlow.new()
	add_child(_lamps)
	skyline.lay_under(greybox)
	_lamps.bind(greybox, layout, BarriStyle.load_id(layout.style, DataReader.new()))
	light_blended.connect(
		func(t: float) -> void:
			BarcelonaDressing.set_evening(greybox, t)
			skyline.set_light(t, to_sun(), is_night())
			_lamps.set_strength(1.0 if is_night() else maxf(t - 0.6, 0.0) * DUSK_LAMPS)
	)


func is_night() -> bool:
	return light == LightPreset.Setting.NIGHT


static func parse_gi(text: String) -> Gi:
	var i := GI_NAMES.find(text)
	return Gi.SSAO if i < 0 else (i as Gi)


## Builds the sun, sky and environment, and takes the options.
func setup(opts: Dictionary[String, String], ropes: RopeView, barri: BarriStyle = null) -> void:
	_ropes = ropes
	style = barri
	_sun = DirectionalLight3D.new()
	_sun.shadow_enabled = true
	add_child(_sun)
	_sky = ProceduralSkyMaterial.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = _sky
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
	var light_arg: String = opts.get("light", "day")
	set_light(LightPreset.parse(light_arg))
	set_lens(TiltShiftLens.parse(lens_arg))
	set_gi(parse_gi(gi_arg))
	set_outline(outline_arg == "1")
	WebPerf.tune_viewport(get_viewport(), _sun, env, WebPerf.is_web(), WebPerf.is_phone())


func set_light(s: LightPreset.Setting, animate := false) -> void:
	light = s
	if s == LightPreset.Setting.DAWN:
		_light_t = 1.0
		_light_target = 1.0
		LightPreset.apply_dawn(_sun, _sky, env, style)
		_keep_air()
		light_blended.emit(LightPreset.DAWN_EVENING)
		_announce()
		return
	if s == LightPreset.Setting.NIGHT:
		_light_t = 1.0
		_light_target = 1.0
		NightLight.apply(_sun, _sky, env, style)
		_keep_air()
		light_blended.emit(1.0)
		_announce()
		return
	if s == LightPreset.Setting.CLOUDY:
		_light_t = 0.0
		_light_target = 0.0
		_clouds = -1.0
		part_clouds(1.0)
		_announce()
		return
	_light_target = 1.0 if s == LightPreset.Setting.GOLDEN else 0.0
	if not animate:
		hold_light(_light_target)
	_announce()


## On a gray day only: how much of the clouds is left, from 1 to 0.
func part_clouds(share: float) -> void:
	if light != LightPreset.Setting.CLOUDY or absf(share - _clouds) < 0.004:
		return
	_clouds = share
	CloudLight.apply(_sun, _sky, env, style, share)
	_keep_air()
	light_blended.emit(CloudLight.EVENING * share)


## Holds the light at `t` between day (0) and golden hour (1).
func hold_light(t: float) -> void:
	_light_target = clampf(t, 0.0, 1.0)
	_light_t = _light_target
	LightPreset.apply_blend(_light_t, _sun, _sky, env, style)
	_keep_air()
	light_blended.emit(_light_t)


## A film's room (one of FilmRoom.LIGHTS): the sun where its windows want it,
## and one even fill in place of the sky's.
func indoors(lit: Dictionary) -> void:
	hold_light(0.0)
	_sun.rotation_degrees = lit["sun"]
	_sun.light_color = lit["sun_color"]
	_sun.light_energy = lit["sun_energy"]
	env.background_mode = Environment.BG_COLOR
	env.background_color = lit["behind"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = lit["fill"]
	env.ambient_light_energy = lit["fill_energy"]
	env.ambient_light_sky_contribution = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.25
	_exposure = env.tonemap_exposure
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.ssao_intensity = 1.4


## Towards the sun, world space (Look sits at the origin).
func to_sun() -> Vector3:
	return _sun.transform.basis.z


func _process(delta: float) -> void:
	step_light(delta)


## The haze with `share` of the way zoomed out.
func haze_at(share: float) -> float:
	return _haze * lerpf(1.0, OVERVIEW_HAZE, clampf(share, 0.0, 1.0))


## The exposure with `share` of the way zoomed out.
func exposure_at(share: float) -> float:
	var noon := clampf(share, 0.0, 1.0) * (1.0 - _light_t)
	return _exposure * lerpf(1.0, OVERVIEW_EXPOSURE, noon)


## What the light itself asks of the haze and the exposure, before the zoom.
func _keep_air() -> void:
	_haze = env.fog_density
	_exposure = env.tonemap_exposure


## Advances the day/golden-hour sun swing by `delta` seconds.
func step_light(delta: float) -> void:
	if _sun == null or is_equal_approx(_light_t, _light_target):
		return
	var step := delta / LIGHT_TRANSITION
	_light_t = move_toward(_light_t, _light_target, step)
	LightPreset.apply_blend(_light_t, _sun, _sky, env, style)
	_keep_air()
	light_blended.emit(_light_t)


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
## its strength. The haze thins with it, but not in a film's close shot.
func update(camera: Camera3D, sharp: Array[Vector3], share: float, film := false) -> void:
	var zoomed := 0.0 if film else share
	env.fog_density = haze_at(zoomed)
	env.tonemap_exposure = exposure_at(zoomed)
	if _lamps != null and not sharp.is_empty():
		_lamps.update(sharp[0])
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
	var base := LightPreset.grade_blend(_light_t, style)
	env.adjustment_enabled = graded > 0.0 or not base.is_equal_approx(Vector2.ONE)
	env.adjustment_saturation = base.x * (1.0 + TiltShiftLens.SATURATION * graded)
	env.adjustment_contrast = base.y * (1.0 + TiltShiftLens.CONTRAST * graded)


func handle_key(keycode: Key) -> bool:
	match keycode:
		KEY_K:
			set_light(LightPreset.next(light), true)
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
	return (
		"light %s, lens %s, gi %s, outline %s, %s"
		% [LightPreset.NAMES[light], lens_text, gi_text, _on(outline), method]
	)


func _announce() -> void:
	if env != null:
		changed.emit(describe())


static func _on(b: bool) -> String:
	return "on" if b else "off"
