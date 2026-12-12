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
	var golden := s == Setting.GOLDEN
	sun.rotation_degrees = GOLDEN_SUN if golden else DAY_SUN
	sun.light_color = GOLDEN_SUN_COLOR if golden else Color.WHITE
	sun.light_energy = GOLDEN_SUN_ENERGY if golden else DAY_SUN_ENERGY
	sky.sky_top_color = GOLDEN_SKY_TOP if golden else DAY_SKY_TOP
	sky.sky_horizon_color = GOLDEN_SKY_HORIZON if golden else DAY_SKY_HORIZON
	sky.ground_horizon_color = GOLDEN_SKY_HORIZON if golden else DAY_SKY_HORIZON
	sky.ground_bottom_color = GOLDEN_GROUND if golden else DAY_GROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = GOLDEN_AMBIENT if golden else Color.WHITE
	env.ambient_light_energy = GOLDEN_AMBIENT_ENERGY if golden else 1.0
	env.ambient_light_sky_contribution = GOLDEN_AMBIENT_SKY_SHARE if golden else 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX if golden else Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = golden
	env.fog_light_color = GOLDEN_HAZE
	env.fog_density = GOLDEN_HAZE_DENSITY
	env.fog_sky_affect = 0.0
	env.glow_enabled = golden
	env.glow_intensity = GOLDEN_GLOW


## The base saturation and contrast of `s`, which the lens's grade scales.
static func grade(s: Setting) -> Vector2:
	if s == Setting.GOLDEN:
		return Vector2(GOLDEN_SATURATION, GOLDEN_CONTRAST)
	return Vector2.ONE
