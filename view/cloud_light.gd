class_name CloudLight
extends RefCounted
## A gray day (docs/specs/weather.md, Rain): the sun behind the clouds, so
## next to no shadows, and a soft even light the shop windows show in.

const SUN := Vector3(-62.0, -35.0, 0.0)  # deg
const SUN_COLOR := Color("#dfe6ee")
const SUN_ENERGY := 0.3
const SHADOW := 0.35  # of a sunny day's
const SKY_TOP := Color("#66788f")
const SKY_HORIZON := Color("#a9b8c6")
const GROUND := Color("#8d8f90")
const AMBIENT := Color("#93a8c4")
const AMBIENT_ENERGY := 0.95
const SKY_SHARE := 0.35
const HAZE := Color("#b4bfc9")
const HAZE_DENSITY := 0.0018
const EVENING := 0.7  # some lights are on


## `share` 1 is a gray day, 0 the barri's own noon with the clouds gone.
static func apply(
	sun: DirectionalLight3D,
	sky: ProceduralSkyMaterial,
	env: Environment,
	style: BarriStyle = null,
	share := 1.0
) -> void:
	LightPreset.apply_blend(0.0, sun, sky, env, style, false)
	var k := clampf(share, 0.0, 1.0)
	if k > 0.0:
		sun.rotation_degrees = sun.rotation_degrees.lerp(SUN, k)
		sun.light_color = sun.light_color.lerp(SUN_COLOR, k)
		sun.light_energy = lerpf(sun.light_energy, SUN_ENERGY, k)
		sun.shadow_opacity = lerpf(1.0, SHADOW, k)
		sky.sky_top_color = sky.sky_top_color.lerp(SKY_TOP, k)
		sky.sky_horizon_color = sky.sky_horizon_color.lerp(SKY_HORIZON, k)
		sky.ground_horizon_color = sky.sky_horizon_color
		sky.ground_bottom_color = sky.ground_bottom_color.lerp(GROUND, k)
		env.ambient_light_color = env.ambient_light_color.lerp(AMBIENT, k)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, AMBIENT_ENERGY, k)
		env.ambient_light_sky_contribution = lerpf(env.ambient_light_sky_contribution, SKY_SHARE, k)
		env.fog_light_color = env.fog_light_color.lerp(HAZE, k) if env.fog_enabled else HAZE
		env.fog_density = lerpf(env.fog_density if env.fog_enabled else 0.0, HAZE_DENSITY, k)
		env.fog_enabled = true
	LightPreset.for_web(sun, sky, env)
