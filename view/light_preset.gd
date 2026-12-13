class_name LightPreset
extends RefCounted
## The light the plaza is lit by (backlog 22, docs/specs/look.md, The
## light; ART_DIRECTION.md, Pillars 1 and Palette). DAY is the look test's
## plain noon. GOLDEN is the art direction's first try at golden hour: a low
## warm sun raking from the west, a cool sky fill that tints shadows towards
## navy, a warm haze, a soft glow and a filmic AgX tone, lifted a little in
## saturation. Santtu picks by playing (K cycles them); nothing here is the
## final light.

enum Setting { DAY, GOLDEN }

const NAMES: Array[String] = ["day", "golden"]

## The sun: rotation (deg), color, energy.
const DAY_SUN := Vector3(-55.0, -35.0, 0.0)
const DAY_SUN_ENERGY := 1.1
const GOLDEN_SUN := Vector3(-16.0, -100.0, 0.0)  # low, from the west-northwest
const GOLDEN_SUN_COLOR := Color("#ffc27e")
const GOLDEN_SUN_ENERGY := 2.3

const DAY_SKY_TOP := Color("#7fa6c9")
const DAY_SKY_HORIZON := Color("#e8d9c0")
const DAY_GROUND := Color("#c9b99a")
const GOLDEN_SKY_TOP := Color("#5f7fae")
const GOLDEN_SKY_HORIZON := Color("#f2c08c")
const GOLDEN_GROUND := Color("#b89a7a")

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


static func parse(text: String) -> Setting:
	var i := NAMES.find(text)
	return Setting.DAY if i < 0 else (i as Setting)


static func next(s: Setting) -> Setting:
	return ((int(s) + 1) % Setting.size()) as Setting


## Sets the sun, the sky and the environment to `s`.
static func apply(
	s: Setting, sun: DirectionalLight3D, sky: ProceduralSkyMaterial, env: Environment
) -> void:
	apply_blend(1.0 if s == Setting.GOLDEN else 0.0, sun, sky, env)


## Smoothly blends the sun, sky and environment between DAY (t = 0) and
## GOLDEN (t = 1), swinging the sun along a curved solar arc across the sky.
static func apply_blend(
	t: float, sun: DirectionalLight3D, sky: ProceduralSkyMaterial, env: Environment
) -> void:
	var u := clampf(t, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	# Gentle mid-arc lift so the sun swings overhead rather than dipping straight.
	var pitch := lerpf(DAY_SUN.x, GOLDEN_SUN.x, e) - sin(u * PI) * 6.0
	var yaw := lerpf(DAY_SUN.y, GOLDEN_SUN.y, e)
	sun.rotation_degrees = Vector3(pitch, yaw, 0.0)
	sun.light_color = Color.WHITE.lerp(GOLDEN_SUN_COLOR, e)
	sun.light_energy = lerpf(DAY_SUN_ENERGY, GOLDEN_SUN_ENERGY, e)
	sky.sky_top_color = DAY_SKY_TOP.lerp(GOLDEN_SKY_TOP, e)
	sky.sky_horizon_color = DAY_SKY_HORIZON.lerp(GOLDEN_SKY_HORIZON, e)
	sky.ground_horizon_color = DAY_SKY_HORIZON.lerp(GOLDEN_SKY_HORIZON, e)
	sky.ground_bottom_color = DAY_GROUND.lerp(GOLDEN_GROUND, e)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color.WHITE.lerp(GOLDEN_AMBIENT, e)
	env.ambient_light_energy = lerpf(1.0, GOLDEN_AMBIENT_ENERGY, e)
	env.ambient_light_sky_contribution = lerpf(1.0, GOLDEN_AMBIENT_SKY_SHARE, e)
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if e >= 0.5 else Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = e > 0.001
	env.fog_light_color = GOLDEN_HAZE
	env.fog_density = lerpf(0.0, GOLDEN_HAZE_DENSITY, e)
	env.fog_sky_affect = 0.0
	env.glow_enabled = e > 0.001
	env.glow_intensity = lerpf(0.0, GOLDEN_GLOW, e)


## The base saturation and contrast of `s`, which the lens's grade scales.
static func grade(s: Setting) -> Vector2:
	return grade_blend(1.0 if s == Setting.GOLDEN else 0.0)


## Blended base saturation and contrast for a day/golden transition t in [0, 1].
static func grade_blend(t: float) -> Vector2:
	var u := clampf(t, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	return Vector2.ONE.lerp(Vector2(GOLDEN_SATURATION, GOLDEN_CONTRAST), e)
