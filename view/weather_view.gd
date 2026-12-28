class_name WeatherView
extends Node3D
## Dynamic Mediterranean rain shower ("El Diluvi", PoLR 1 catalogue #9):
## press J or pass --weather=rain to toggle slanted rain streaks, expanding
## puddle splash rings on the Panot paving, and soft rain patter audio.
## Pure view-layer MultiMesh (2 draw calls total, zero shadow cost).

const DROP_COUNT := 480
const RIPPLE_COUNT := 36
const FIELD_RADIUS := 18.0  # m around the player
const DROP_HEIGHT := 14.0  # m
const DROP_SPEED := 19.0  # m/s
const BLEND_TIME := 1.0  # s fade in/out
## How dark a passing cloud's shadow is, by light; none where the sun is not out.
const CLOUD_SHADE: Dictionary[LightPreset.Setting, float] = {
	LightPreset.Setting.DAY: 0.8, LightPreset.Setting.GOLDEN: 0.55, LightPreset.Setting.DAWN: 0.45
}
const SOAK_TIME := 9.0  # s for a street to get wet through
const DRY_TIME := 75.0  # s
const CLEAR_TIME := 14.0  # s for the clouds to part
## A walk that starts in the rain has it until half its goals are done, or so long.
const SHOWER := 240.0  # s
const RAIN_DB := -16.0
const MUTE_DB := -80.0
const DROP_SIZE := Vector3(0.022, 0.72, 0.022)

var raining := false
var share := 0.0
## How wet the street is, 0 to 1 (wet.gdshaderinc).
var wet := 0.0
## How much of the clouds is there, 0 to 1 (Look.part_clouds).
var clouds := 0.0
var _look: Look
var _world: SimWorld
var _bow: Rainbow
var _left := 0.0
var _ground_y := 0.0
var _drops: MultiMesh
var _ripples: MultiMesh
var _drops_node: MultiMeshInstance3D
var _ripples_node: MultiMeshInstance3D
var _audio: AudioStreamPlayer
var _drop_off: PackedVector3Array = []
var _ripple_off: PackedVector2Array = []
var _ripple_phase: PackedFloat32Array = []


func bind(ground_y: float, start_rain := false, play_audio := true) -> void:
	_ground_y = ground_y
	raining = start_rain
	share = 1.0 if start_rain else 0.0
	wet = share
	clouds = share
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261215
	_setup_drops(rng)
	_setup_ripples(rng)
	if play_audio:
		_audio = AudioStreamPlayer.new()
		_audio.stream = SoundSynth.rain_loop()
		_audio.volume_db = RAIN_DB if start_rain else MUTE_DB
		_audio.bus = AudioBuses.EFFECTS
		add_child(_audio)
		_audio.play()
	_sync_visibility()
	_soak()


## The sky it rains from: the clouds part when it stops, and there is a rainbow.
func under(look: Look, world: SimWorld) -> void:
	_look = look
	_world = world
	_left = SHOWER
	_bow = Rainbow.new()
	add_child(_bow)


## True while a walk's own shower lasts.
func _still_raining(dt: float) -> bool:
	if _world == null or _world.mission == null or not raining or _left <= 0.0:
		return raining
	if _world.mission.mission.weather != "rain":
		return raining
	_left -= dt
	var m := _world.mission
	return _left > 0.0 and m.goals_done() * 2 < m.mission.goals.size()


func toggle() -> bool:
	_left = 0.0  # from here on it rains when it is told to
	raining = not raining
	return raining


func update(focus: Vector3, dt: float) -> void:
	raining = _still_raining(dt)
	var target := 1.0 if raining else 0.0
	share = move_toward(share, target, dt / BLEND_TIME)
	wet = move_toward(wet, target, dt / (SOAK_TIME if raining else DRY_TIME))
	clouds = move_toward(clouds, target, dt / CLEAR_TIME)
	if _look != null:
		_look.part_clouds(clouds)
		var sunny := 1.0 - maxf(clouds, share)
		var night := _look.is_night()
		var strength := 0.0 if night else sunny * smoothstep(0.0, 0.35, wet)
		_bow.show_from(focus, _look.to_sun(), strength)
	_soak()  # every frame: what is set before the first one is drawn is lost
	_sync_visibility()
	if _audio != null:
		_audio.volume_db = MUTE_DB if share < 0.01 else lerpf(-40.0, RAIN_DB, share)
	if share < 0.01:
		return
	var slant := Basis(Vector3.FORWARD, 0.14)
	for i in DROP_COUNT:
		var o := _drop_off[i]
		o.y -= DROP_SPEED * dt
		if o.y < 0.0:
			o.y += DROP_HEIGHT
		_drop_off[i] = o
		var pos := Vector3(focus.x + o.x, _ground_y + o.y, focus.z + o.z)
		_drops.set_instance_transform(i, Transform3D(slant, pos))
	for i in RIPPLE_COUNT:
		var ph := fmod(_ripple_phase[i] + dt * 2.1, 1.0)
		_ripple_phase[i] = ph
		var ro := _ripple_off[i]
		var sc := (0.12 + ph * 0.55) * share
		var b := Basis.from_scale(Vector3(sc, 1.0, sc))
		var pos := Vector3(focus.x + ro.x, _ground_y + 0.04, focus.z + ro.y)
		_ripples.set_instance_transform(i, Transform3D(b, pos))


func _sync_visibility() -> void:
	var on := share >= 0.01
	if _drops_node != null:
		_drops_node.visible = on
	if _ripples_node != null:
		_ripples_node.visible = on


func _setup_drops(rng: RandomNumberGenerator) -> void:
	_drops = MultiMesh.new()
	_drops.transform_format = MultiMesh.TRANSFORM_3D
	_drops.instance_count = DROP_COUNT
	var bm := BoxMesh.new()
	bm.size = DROP_SIZE
	_drops.mesh = bm
	_drops_node = MultiMeshInstance3D.new()
	_drops_node.multimesh = _drops
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.76, 0.87, 0.98, 0.45)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drops_node.material_override = mat
	_drops_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops_node)
	for _i in DROP_COUNT:
		_drop_off.append(
			Vector3(
				rng.randf_range(-FIELD_RADIUS, FIELD_RADIUS),
				rng.randf_range(0.0, DROP_HEIGHT),
				rng.randf_range(-FIELD_RADIUS, FIELD_RADIUS)
			)
		)


func _setup_ripples(rng: RandomNumberGenerator) -> void:
	_ripples = MultiMesh.new()
	_ripples.transform_format = MultiMesh.TRANSFORM_3D
	_ripples.instance_count = RIPPLE_COUNT
	var ring := TorusMesh.new()
	ring.inner_radius = 0.36
	ring.outer_radius = 0.45
	ring.rings = 10
	ring.ring_segments = 4
	_ripples.mesh = ring
	_ripples_node = MultiMeshInstance3D.new()
	_ripples_node.multimesh = _ripples
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.91, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ripples_node.material_override = mat
	_ripples_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ripples_node)
	for _i in RIPPLE_COUNT:
		_ripple_off.append(
			Vector2(
				rng.randf_range(-FIELD_RADIUS * 0.8, FIELD_RADIUS * 0.8),
				rng.randf_range(-FIELD_RADIUS * 0.8, FIELD_RADIUS * 0.8)
			)
		)
		_ripple_phase.append(rng.randf_range(0.0, 1.0))


func _soak() -> void:
	RenderingServer.global_shader_parameter_set("wet", wet)
	RenderingServer.global_shader_parameter_set("cloud_shade", cloud_shade())


## How dark the clouds' shadows are: the sun must be out for there to be any.
func cloud_shade() -> float:
	if _look == null:
		return 0.0
	var by_light: float = CLOUD_SHADE.get(_look.light, 0.0)
	return by_light * (1.0 - maxf(clouds, share))
