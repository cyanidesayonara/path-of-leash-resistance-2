class_name LightPreset
extends RefCounted
## The light the plaza is lit by (backlog 22, docs/specs/look.md, The
## light; ART_DIRECTION.md, Pillars 1 and Palette). DAY is the look test's
## plain noon. GOLDEN is the art direction's first try at golden hour: a low
## warm sun raking from the west, a cool sky fill that tints shadows towards
## navy, a warm haze, a soft glow and a filmic AgX tone, lifted a little in
## saturation. Santtu picks by playing (K cycles them); nothing here is the
## final light.

enum Setting { DAY, GOLDEN, DAWN, NIGHT, CLOUDY }

const NAMES: Array[String] = ["day", "golden", "dawn", "night", "cloudy"]

## The sun: rotation (deg), color, energy.
const DAY_SUN := Vector3(-46.0, -35.0, 0.0)
const DAY_SUN_ENERGY := 2.0
const DAY_SUN_COLOR := Color("#ffecd2")
## A small blue fill, so the shade is cool against warm stone and not gray.
const DAY_AMBIENT := Color("#8fb0ea")
const DAY_AMBIENT_ENERGY := 0.85
const DAY_AMBIENT_SKY_SHARE := 0.3
const GOLDEN_SUN := Vector3(-16.0, -100.0, 0.0)  # low, from the west-northwest
const GOLDEN_SUN_COLOR := Color("#ffc27e")
const GOLDEN_SUN_ENERGY := 2.3

const DAY_SKY_TOP := Color("#4b8fd2")
const DAY_SKY_HORIZON := Color("#dcebf3")
const DAY_GROUND := Color("#c9b99a")
const GOLDEN_SKY_TOP := Color("#5f7fae")
const GOLDEN_SKY_HORIZON := Color("#f2c08c")
const GOLDEN_GROUND := Color("#b89a7a")

## Dawn (docs/specs/look.md): the sun barely over the roofs to the east, rose on
## the top floors, the street still blue, a mist in it.
const DAWN_SUN := Vector3(-11.0, 62.0, 0.0)
const DAWN_SUN_COLOR := Color("#ffb48c")
const DAWN_SUN_ENERGY := 2.6
const DAWN_SKY_TOP := Color("#6f86bd")
const DAWN_SKY_HORIZON := Color("#ffc7b4")
const DAWN_GROUND := Color("#9a93a8")
const DAWN_AMBIENT := Color("#a3aede")
const DAWN_AMBIENT_ENERGY := 1.45
const DAWN_SKY_SHARE := 0.45
const DAWN_MIST := Color("#c9bfd6")
const DAWN_MIST_DENSITY := 0.005
const DAWN_EVENING := 0.75  # the lamps and some windows are still lit

## Shadows lean to the palette's navy (#14203d), lifted to read as light.
const GOLDEN_AMBIENT := Color("#3d5aa8")
const GOLDEN_AMBIENT_ENERGY := 1.1
const GOLDEN_AMBIENT_SKY_SHARE := 0.3
const GOLDEN_HAZE := Color("#f0c89a")
const GOLDEN_HAZE_DENSITY := 0.002
const GOLDEN_GLOW := 0.35
## The picture's base grade, before the overview lens adds its own (Look).
const GOLDEN_SATURATION := 1.12
const GOLDEN_CONTRAST := 1.06
## How bright a floor in the shade is for a sky this bright: fitted once, on
## the web's sun against the desktop's in three barris at noon
## (docs/research/2026-12-21-web-build.md, The sun on the web).
const SKY_FILL := 1.26
## The screen's encoding, near enough, as a power.
const ENCODED := 1.0 / 2.2
## How far towards the sun the web still finds what casts a shadow, m. At the
## engine's 20 it cuts a tall building in two at golden hour and the sun comes
## through it; Forward+ does not.
const WEB_CASTER_REACH := 200.0

## True under the web's renderer; a test sets it.
static var compatibility := RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func parse(text: String) -> Setting:
	var i := NAMES.find(text)
	return Setting.DAY if i < 0 else (i as Setting)


static func next(s: Setting) -> Setting:
	match s:
		Setting.DAY:
			return Setting.GOLDEN
		Setting.GOLDEN:
			return Setting.NIGHT
	return Setting.DAY


## Sets the sun, the sky and the environment to `s`.
static func apply(
	s: Setting,
	sun: DirectionalLight3D,
	sky: ProceduralSkyMaterial,
	env: Environment,
	style: BarriStyle = null
) -> void:
	apply_blend(1.0 if s == Setting.GOLDEN else 0.0, sun, sky, env, style)


## Smoothly blends the sun, sky and environment between DAY (t = 0) and
## GOLDEN (t = 1), swinging the sun along a curved solar arc across the sky.
## A barri's `style` then bends it: its sun, shadow fill and street haze.
static func apply_blend(
	t: float,
	sun: DirectionalLight3D,
	sky: ProceduralSkyMaterial,
	env: Environment,
	style: BarriStyle = null,
	web := true
) -> void:
	var u := clampf(t, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	# Gentle mid-arc lift so the sun swings overhead rather than dipping straight.
	var golden := GOLDEN_SUN
	if style != null and not is_nan(style.golden_sun_yaw):
		golden.y = style.golden_sun_yaw
	if style != null and not is_nan(style.golden_sun_pitch):
		golden.x = style.golden_sun_pitch
	var pitch := lerpf(DAY_SUN.x, golden.x, e) - sin(u * PI) * 6.0
	var yaw := lerpf(DAY_SUN.y, golden.y, e)
	sun.rotation_degrees = Vector3(pitch, yaw, 0.0)
	sun.light_color = DAY_SUN_COLOR.lerp(GOLDEN_SUN_COLOR, e)
	sun.light_energy = lerpf(DAY_SUN_ENERGY, GOLDEN_SUN_ENERGY, e)
	sun.shadow_opacity = 1.0
	sky.sky_cover_modulate = Color.BLACK
	sky.sky_top_color = DAY_SKY_TOP.lerp(GOLDEN_SKY_TOP, e)
	sky.sky_horizon_color = DAY_SKY_HORIZON.lerp(GOLDEN_SKY_HORIZON, e)
	sky.ground_horizon_color = DAY_SKY_HORIZON.lerp(GOLDEN_SKY_HORIZON, e)
	sky.ground_bottom_color = DAY_GROUND.lerp(GOLDEN_GROUND, e)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = DAY_AMBIENT.lerp(GOLDEN_AMBIENT, e)
	env.ambient_light_energy = lerpf(DAY_AMBIENT_ENERGY, GOLDEN_AMBIENT_ENERGY, e)
	env.ambient_light_sky_contribution = lerpf(DAY_AMBIENT_SKY_SHARE, GOLDEN_AMBIENT_SKY_SHARE, e)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if e >= 0.5 else Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = e > 0.001
	env.fog_light_color = GOLDEN_HAZE
	env.fog_density = lerpf(0.0, GOLDEN_HAZE_DENSITY, e)
	env.fog_sky_affect = 0.0
	env.glow_enabled = e > 0.001
	env.glow_intensity = lerpf(0.0, GOLDEN_GLOW, e)
	env.tonemap_exposure = 1.0
	if style != null:
		_bend(style, sun, env, e)
	if web:
		for_web(sun, sky, env)


static func apply_dawn(
	sun: DirectionalLight3D, sky: ProceduralSkyMaterial, env: Environment, style: BarriStyle = null
) -> void:
	apply_blend(1.0, sun, sky, env, style)
	sun.rotation_degrees = DAWN_SUN
	sun.light_color = DAWN_SUN_COLOR
	sun.light_energy = DAWN_SUN_ENERGY
	sky.sky_top_color = DAWN_SKY_TOP
	sky.sky_horizon_color = DAWN_SKY_HORIZON
	sky.ground_horizon_color = DAWN_SKY_HORIZON
	sky.ground_bottom_color = DAWN_GROUND
	env.ambient_light_color = DAWN_AMBIENT
	env.ambient_light_energy = DAWN_AMBIENT_ENERGY
	env.ambient_light_sky_contribution = DAWN_SKY_SHARE
	env.fog_light_color = DAWN_MIST
	env.fog_density = DAWN_MIST_DENSITY
	for_web(sun, sky, env)


static func for_web(sun: DirectionalLight3D, sky: ProceduralSkyMaterial, env: Environment) -> void:
	if compatibility:
		var web := web_sun(sun, sky, env)
		var most := maxf(web.r, maxf(web.g, web.b))
		sun.light_color = Color(web.r / most, web.g / most, web.b / most).linear_to_srgb()
		sun.light_energy = most
		sun.directional_shadow_pancake_size = WEB_CASTER_REACH


## The sun the web's renderer needs, as linear light. It draws a shadowed sun
## in a second pass and adds the two passes as the screen encodes them, where
## Forward+ adds the light itself, so a full sun comes out far too bright. A
## floor lit by fill `f` and sun `s` should read encoded(f + s), so the sun's
## pass gets what is missing from encoded(f). Every stone is off by the same
## factor, so one sun is right for them all; each color channel has its own,
## or a warm sun over a blue shade comes out gray.
static func web_sun(sun: DirectionalLight3D, sky: ProceduralSkyMaterial, env: Environment) -> Color:
	var top := sky.sky_top_color.srgb_to_linear()
	var from_sky := top.lerp(sky.sky_horizon_color.srgb_to_linear(), 0.5) * SKY_FILL
	var flat := env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	var fill := flat.lerp(from_sky, env.ambient_light_sky_contribution)
	var full := sun.light_color.srgb_to_linear() * sun.light_energy
	var on_floor := maxf(sin(deg_to_rad(-sun.rotation_degrees.x)), 0.05)
	return Color(
		_web_share(full.r * on_floor, fill.r) * full.r,
		_web_share(full.g * on_floor, fill.g) * full.g,
		_web_share(full.b * on_floor, fill.b) * full.b
	)


static func _web_share(lit: float, fill: float) -> float:
	var over := maxf(lit / maxf(fill, 0.01), 0.01)
	return pow(pow(1.0 + over, ENCODED) - 1.0, 1.0 / ENCODED) / over


## The barri's share of the light: scales and tints the preset's sun and
## fill, and adds the street haze, which the golden haze warms as it rises.
static func _bend(st: BarriStyle, sun: DirectionalLight3D, env: Environment, e: float) -> void:
	sun.light_color *= st.sun_tint
	sun.light_energy *= st.sun_energy
	env.ambient_light_color = env.ambient_light_color.lerp(st.ambient, st.ambient_share)
	env.ambient_light_sky_contribution *= 1.0 - st.ambient_share
	env.ambient_light_energy *= st.ambient_energy
	env.tonemap_exposure = lerpf(st.exposure, st.golden_exposure, e)
	if st.haze_density > 0.0:
		var golden := env.fog_density
		env.fog_enabled = true
		env.fog_density = golden + st.haze_density
		env.fog_light_color = st.haze.lerp(GOLDEN_HAZE, golden / (golden + st.haze_density))


## The base saturation and contrast of `s`, which the lens's grade scales.
static func grade(s: Setting, style: BarriStyle = null) -> Vector2:
	return grade_blend(1.0 if s == Setting.GOLDEN else 0.0, style)


## Blended base saturation and contrast for a day/golden transition t in [0, 1].
static func grade_blend(t: float, style: BarriStyle = null) -> Vector2:
	var u := clampf(t, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var g := Vector2.ONE.lerp(Vector2(GOLDEN_SATURATION, GOLDEN_CONTRAST), e)
	if style != null:
		g *= Vector2(style.saturation, style.contrast)
	return g
