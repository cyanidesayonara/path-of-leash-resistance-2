class_name NightLight
extends RefCounted
## The city after dark (docs/specs/night.md): a cool moon low enough to throw
## shadows down a street, a deep blue that is never black, the city's own
## glow along the horizon, and stars. The lamps are NightGlow's.

const MOON := Vector3(-38.0, 38.0, 0.0)  # deg
const MOON_COLOR := Color("#a9bcff")
const MOON_ENERGY := 0.62
const SKY_TOP := Color("#0e1636")
const SKY_HORIZON := Color("#4a3f66")
const GROUND := Color("#1c1f38")
const AMBIENT := Color("#5b6cb8")
const AMBIENT_ENERGY := 0.62
const SKY_SHARE := 0.15
const HAZE := Color("#2c2f58")
const HAZE_DENSITY := 0.0032
const GLOW := 0.7
const EXPOSURE := 1.12
const STARS := 900
const SKY_SIZE := Vector2i(1024, 512)

static var _stars: ImageTexture


static func apply(
	sun: DirectionalLight3D, sky: ProceduralSkyMaterial, env: Environment, style: BarriStyle = null
) -> void:
	LightPreset.apply_blend(1.0, sun, sky, env, style)
	sun.rotation_degrees = MOON
	sun.light_color = MOON_COLOR
	sun.light_energy = MOON_ENERGY
	sky.sky_top_color = SKY_TOP
	sky.sky_horizon_color = SKY_HORIZON
	sky.ground_horizon_color = SKY_HORIZON
	sky.ground_bottom_color = GROUND
	sky.sky_cover = stars()
	sky.sky_cover_modulate = Color.WHITE
	env.ambient_light_color = AMBIENT
	env.ambient_light_energy = AMBIENT_ENERGY
	env.ambient_light_sky_contribution = SKY_SHARE
	env.fog_enabled = true
	env.fog_light_color = HAZE
	env.fog_density = HAZE_DENSITY
	env.glow_intensity = GLOW
	env.tonemap_exposure = EXPOSURE
	LightPreset.for_web(sun, sky, env)


## Few of them bright, as over any city, and none near the horizon's glow.
static func stars() -> ImageTexture:
	if _stars == null:
		var im := Image.create(SKY_SIZE.x, SKY_SIZE.y, false, Image.FORMAT_RGB8)
		var rng := RandomNumberGenerator.new()
		rng.seed = 1714
		for _k in STARS:
			var up := rng.randf()
			var at := Vector2i(rng.randi_range(0, SKY_SIZE.x - 1), int(up * SKY_SIZE.y * 0.44))
			var bright := pow(rng.randf(), 3.0) * 0.8 + 0.12
			im.set_pixelv(at, Color(0.85, 0.9, 1.0) * bright * (1.0 - up * 0.7))
		_stars = ImageTexture.create_from_image(im)
	return _stars
