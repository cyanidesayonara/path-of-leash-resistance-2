class_name Fireworks
extends Node3D
## Rockets over the rooftops while something is being celebrated
## (docs/specs/cremada.md): each climbs on a spark, opens in a ball, a palm or
## a ring, lights the streets under it and is heard from there.

enum Shape { BALL, PALM, RING }

const SHELLS := 5  # in the air at once
const STARS := 64  # to a shell
const CLIMB := 0.9  # s
const LIFE := 2.1  # s after it opens
const EVERY := 0.85  # s between two
const FAST := 3.1  # 1/s, how soon the stars stop flying out
const FALL := 1.5  # m/s2
const COLORS: Array[Color] = [
	Color("#ff5a3c"),
	Color("#ffd257"),
	Color("#5fd0ff"),
	Color("#8cf07a"),
	Color("#ff86d2"),
	Color("#fff3d6")
]

var _stars: MultiMesh
var _over := AABB()
var _light := OmniLight3D.new()
var _voice := AudioStreamPlayer3D.new()
var _time := 0.0
var _next := 0.0
var _count := 0
var _left := 0
## Per shell: s since it went up (below 0: none), its number.
var _age := PackedFloat64Array()
var _which := PackedInt32Array()


## Rockets open somewhere inside `over` (world m).
func bind(over: AABB) -> void:
	_over = over
	_age.resize(SHELLS)
	_age.fill(-1.0)
	_which.resize(SHELLS)
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.21
	var mat := DimoniFire.glowing(Color.WHITE, 0.0)
	mat.emission_enabled = false
	mat.vertex_color_use_as_albedo = true
	bit.material = mat
	_stars = MultiMesh.new()
	_stars.transform_format = MultiMesh.TRANSFORM_3D
	_stars.use_colors = true
	_stars.mesh = bit
	_stars.instance_count = SHELLS * STARS
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _stars
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = over.grow(14.0)
	add_child(mi)
	_light.omni_range = 44.0
	_light.light_energy = 0.0
	add_child(_light)
	_voice.bus = AudioBuses.EFFECTS
	_voice.stream = CoastSynth.bangs(0.25)
	_voice.unit_size = 14.0
	_voice.max_distance = 140.0
	_voice.pitch_scale = 0.55
	add_child(_voice)
	for k in _stars.instance_count:
		_stars.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), over.position))
		_stars.set_instance_color(k, Color.WHITE)


## Sends up `n` more, one after another.
func send(n: int) -> void:
	_left += n


## Whether anything is still to be seen.
func busy() -> bool:
	return _left > 0 or Array(_age).any(func(a: float) -> bool: return a >= 0.0)


func draw(dt: float) -> void:
	_time += dt
	if _left > 0 and _time >= _next:
		_launch()
	var bright := 0.0
	for s in SHELLS:
		if _age[s] < 0.0:
			continue
		var was := _age[s]
		_age[s] += dt
		if was < CLIMB and _age[s] >= CLIMB:
			_open(s)
		if _age[s] > CLIMB + LIFE:
			_age[s] = -1.0
		bright = maxf(bright, exp(-maxf(_age[s] - CLIMB, 0.0) * 3.0) * float(_age[s] >= CLIMB))
		_draw_shell(s)
	_light.light_energy = 5.0 * bright


func _launch() -> void:
	var s := _age.find(-1.0)
	if s < 0:
		return
	_age[s] = 0.0
	_which[s] = _count
	for k in STARS:
		_stars.set_instance_color(s * STARS + k, _color(_count, k))
	_count += 1
	_left -= 1
	_next = _time + EVERY * (0.5 + TracaView._hash(_count * 2.9))


func _open(s: int) -> void:
	_light.position = _middle(_which[s])
	_light.light_color = _color(_which[s], 0)
	_voice.position = _light.position
	if _voice.is_inside_tree():
		_voice.play()


func _middle(n: int) -> Vector3:
	var u := Vector3(
		TracaView._hash(n * 3.7), TracaView._hash(n * 5.3 + 1.0), TracaView._hash(n * 7.9 + 2.0)
	)
	return _over.position + _over.size * u


## A shell is one color, or two halves of it.
static func _color(n: int, k: int) -> Color:
	var one := COLORS[n % COLORS.size()]
	return COLORS[(n + 2) % COLORS.size()] if n % 3 == 2 and k % 2 == 1 else one


func _draw_shell(s: int) -> void:
	var n := _which[s]
	var mid := _middle(n)
	var t := _age[s] - CLIMB
	var shape: Shape = (n % 3) as Shape
	for k in STARS:
		var at := mid
		var big := 0.0
		if t < 0.0 and _age[s] >= 0.0:
			# the spark it climbs on, with a tail
			var late := clampf(_age[s] / CLIMB - k * 0.006, 0.0, 1.0)
			at = mid + Vector3.DOWN * mid.y * (1.0 - sin(late * PI * 0.5))
			big = 0.9 * maxf(0.0, 1.0 - k / 22.0)
		elif t >= 0.0 and _age[s] >= 0.0:
			var far := (1.0 - exp(-FAST * t)) * (7.6 if shape == Shape.PALM else 6.4)
			at = mid + _way(shape, k) * far + Vector3.DOWN * FALL * t * t
			var twinkle := 0.7 + 0.3 * sin(_time * 30.0 + k * 1.9)
			big = twinkle * (1.0 - smoothstep(LIFE * 0.45, LIFE, t)) * 1.35
		_stars.set_instance_transform(
			s * STARS + k, Transform3D(Basis.from_scale(Vector3.ONE * big), at)
		)


## The way star `k` flies out, evenly round.
static func _way(shape: Shape, k: int) -> Vector3:
	var u := (k + 0.5) / STARS
	var a := k * 2.39996
	if shape == Shape.RING:
		return Vector3(cos(TAU * u), 0.35 * sin(TAU * u), sin(TAU * u))
	if shape == Shape.PALM:
		# eight fronds, stars along each
		var frond := TAU * (k % 8) / 8.0
		var along := 0.3 + 0.7 * floorf(k / 8.0) / 7.0
		return Vector3(cos(frond) * along, 0.42 * along, sin(frond) * along)
	var y := 1.0 - 2.0 * u
	var wide := sqrt(maxf(0.0, 1.0 - y * y))
	return Vector3(cos(a) * wide, y, sin(a) * wide)
