class_name DogCollar
extends Node3D
## A dog's collar, its tag and the ring the leash is clipped to
## (docs/specs/dog-body.md, The collar). It hangs on the neck and lies on the
## shoulders: as she looks up or round, whatever would go into her fur is
## pushed up along the neck instead, and the ring runs round to the leash.

const TILT := -0.62  # as the neck leans
const TALL := 0.034
const AT := Vector3(0.0, 0.052, -0.038)  # from the neck's joint
const LINING := 0.026  # m below its middle, the lowest of it
const THICK := 0.0055
const BAND_ROUND := 48
const BAND_EDGE := 17
const SPOTS := 24  # looked at round its lower edge
const TRIES := 26
const PUSH := 1.15  # of how deep it is, since it goes up the neck and not straight out
const SETTLED := 0.002  # m
const CLEAR := 0.003  # m between it and the fur
const HIGHEST := 0.115  # m up the neck, under the jaw
const MOST_LEAN := 0.75
const STILL := 0.003  # rad; her neck has to move to be looked at again
const LIE_RATE := 24.0  # /s, as it slides to where it lies
const RING_RATE := 11.0  # /s, as the ring runs round to the leash
const RING_R := 0.014
const RING_TUBE := 0.0032
const METAL := Color("#c9ced6")

## How far out her back and its fur reach, by breed.
static var _backs: Dictionary[String, DogBack] = {}

var radius := 0.0  # of the band's lower edge
var back: DogBack

var _hoop: Node3D  # the band, leaning as it must
var _ring: MeshInstance3D
var _oval := 1.0  # how much wider than deep
var _led := false  # a leash pulled on it since the last frame
var _out := 0.0  # 0-1, how far the ring stands out to it; else it hangs by the tag
var _pull := 0.0  # where round the hoop the leash pulls, and where the ring is
var _ring_at := PI
var _seen := Vector3(INF, 0.0, 0.0)
## Where it should lie, and lies: how far the hoop leans back and to her side, and up (m).
var _goal := Vector3.ZERO
var _lies := Vector3.ZERO


func build(breed: String, color: Color, dog: DogSculpt) -> void:
	name = "CollarOf"
	if not _backs.has(breed):
		_backs[breed] = DogBack.of(dog.trunk)
	back = _backs[breed]
	var fit := _girth(dog.throat)
	_oval = fit.x / fit.y
	radius = fit.y + THICK
	_hoop = Node3D.new()
	_hoop.name = "Hoop"
	add_child(_hoop)
	_band("Collar", fit.y, TALL, color)
	if breed == "mutt":  # its gray lining shows at the lower edge
		_band("Lining", fit.y - 0.0012, 0.013, Color("#868b94")).position.y = -0.016
	var tag := CylinderMesh.new()
	tag.top_radius = 0.019
	tag.bottom_radius = 0.019
	tag.height = 0.004
	tag.radial_segments = 24
	var disc := SkinMesh.part(_hoop, tag, SkinMesh.flat(Color("#fad12e"), 0.35))
	disc.name = "Tag"
	var lies := _lie(Vector3.ZERO)
	var front := lies * Vector3(0.0, -0.012, -radius) + Vector3(0.0, -0.022, -0.003)
	disc.transform = (
		lies.affine_inverse() * Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.12), front)
	)
	var loop := TorusMesh.new()
	loop.inner_radius = RING_R - RING_TUBE
	loop.outer_radius = RING_R + RING_TUBE
	loop.rings = 14
	loop.ring_segments = 6
	var steel := SkinMesh.flat(METAL, 0.3)
	_ring = SkinMesh.part(_hoop, loop, steel)
	_ring.name = "Ring"
	_seen = Vector3(INF, 0.0, 0.0)
	_turn_ring()


## Lays it where there is room, with the neck as `neck` says in her trunk.
func settle(neck: Transform3D, dt: float) -> void:
	var soon := 1.0 - exp(-RING_RATE * dt)
	_ring_at = lerp_angle(_ring_at, _pull if _led else PI, soon)
	_out = lerpf(_out, float(_led), soon)
	_led = false
	_turn_ring()
	var now := neck.basis.get_euler()
	if _seen.is_finite() and now.distance_to(_seen) < STILL and _lies.is_equal_approx(_goal):
		return
	if not _seen.is_finite() or now.distance_to(_seen) >= STILL:
		var first := not _seen.is_finite()
		_seen = now
		_goal = _room(neck)
		if first:
			_lies = _goal
	_lies = _lies.lerp(_goal, 1.0 - exp(-LIE_RATE * dt))
	_hoop.transform = _lie(_lies)


## How it has to lie to be clear of her trunk: the spot deepest in is pushed out, with
## the far side staying where it is, until none is in.
func _room(neck: Transform3D) -> Vector3:
	var at := Vector3.ZERO
	for _k in TRIES:
		var lies := neck * _lie(at)
		var most := 0.0
		var x := 0.0
		var z := 0.0
		for i in SPOTS:
			var a := TAU * i / SPOTS
			var spot := lies * Vector3(sin(a) * radius, -LINING, cos(a) * radius)
			var into := back.into(spot) + CLEAR
			if into > most:
				most = into
				x = sin(a)
				z = cos(a)
		if most < SETTLED:
			break
		var push := most * PUSH * 0.5
		at.z = minf(at.z + push, HIGHEST)
		at.x = clampf(at.x - z * push / radius, -MOST_LEAN, MOST_LEAN)
		at.y = clampf(at.y + x * push / radius, -MOST_LEAN, MOST_LEAN)
	return at


func _lie(at: Vector3) -> Transform3D:
	var along := Basis(Vector3.RIGHT, TILT)
	var tip := Basis(Vector3.RIGHT, at.x) * Basis(Vector3.BACK, at.y)
	# a hoop that leans goes round more of the neck
	var longer := Vector3(_oval / cos(at.y), 1.0, 1.0 / cos(at.x))
	return Transform3D(along * tip * Basis.from_scale(longer), AT + along.y * at.z)


## A point on its lower edge in the neck's space, `a` round from behind her to her right.
func rim(a: float) -> Vector3:
	return _rim(_lies, a)


func _rim(at: Vector3, a: float) -> Vector3:
	return _lie(at) * Vector3(sin(a) * radius, -LINING, cos(a) * radius)


## Where the leash is clipped, in the neck's space, as it pulls toward `to`.
func clip(to: Vector3) -> Vector3:
	_led = true
	var at := _hoop.transform.affine_inverse() * to
	if Vector2(at.x, at.z).length() > radius:
		_pull = atan2(at.x, at.z)
	return _hoop.transform * _ring.transform * Vector3(0.0, 0.0, RING_R)


## At once, for a dog just placed.
func snap() -> void:
	_ring_at = _pull
	_out = 1.0
	_turn_ring()


func _turn_ring() -> void:
	var out := Vector3(sin(_ring_at), 0.0, cos(_ring_at))
	var drop := 1.0 - _out
	var turned := Basis(Vector3.UP, _ring_at) * Basis(Vector3.RIGHT, drop * 1.1)
	var far := radius + RING_R * (0.55 - 0.35 * drop)
	_ring.transform = Transform3D(turned, out * far + Vector3.DOWN * RING_R * drop)


## A strap round the neck, `inside` meters off its middle, with rounded edges.
func _band(label: String, inside: float, tall: float, color: Color) -> MeshInstance3D:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
	for k in BAND_ROUND + 1:
		var a := TAU * k / BAND_ROUND
		for i in BAND_EDGE:
			var b := TAU * i / (BAND_EDGE - 1)
			var out := Vector2(cos(b), sin(b))
			var at := Vector2(
				signf(out.x) * sqrt(sqrt(absf(out.x))) * THICK * 0.5,
				signf(out.y) * sqrt(sqrt(absf(out.y))) * tall * 0.5
			)
			var far := inside + THICK * 0.5 + at.x
			points.append(Vector3(sin(a) * far, at.y, cos(a) * far))
			var n := Vector2(
				pow(absf(out.x), 1.5) * signf(out.x), pow(absf(out.y), 1.5) * signf(out.y)
			)
			n = n.normalized()
			normals.append(Vector3(sin(a) * n.x, n.y, cos(a) * n.x))
			if k > 0 and i > 0:
				var here := k * BAND_EDGE + i
				var last := here - BAND_EDGE
				index.append_array([last - 1, here - 1, last, last, here - 1, here])
	var colors := PackedColorArray()
	colors.resize(points.size())
	colors.fill(Color.WHITE)
	var mi := SkinMesh.part(
		_hoop, Carved.mesh(points, normals, index, colors), SkinMesh.flat(color, 0.55)
	)
	mi.name = label
	return mi


## How wide and how deep a hoop goes round the neck and its fur where the collar sits.
static func _girth(points: PackedVector3Array) -> Vector2:
	var hoop := Transform3D(Basis(Vector3.RIGHT, TILT), AT).affine_inverse()
	var far := PackedFloat32Array()
	far.resize(SPOTS)
	for p in points:
		var at := hoop * p
		if absf(at.y) < TALL * 0.5:
			var k := posmod(roundi(atan2(at.x, at.z) / TAU * SPOTS), SPOTS)
			far[k] = maxf(far[k], Vector2(at.x, at.z).length())
	@warning_ignore("integer_division")
	var quarter := SPOTS / 4
	var wide := 0.0
	var deep := 0.0
	for k: int in [-1, 0, 1]:
		wide = maxf(wide, maxf(far[quarter + k], far[3 * quarter + k]))
		deep = maxf(deep, far[2 * quarter + k])
	var fit := Vector2(wide, maxf(deep, wide * 0.8)) + Vector2.ONE * 0.002
	var most := 1.0  # a tip between those ways may stand farther out
	for p in points:
		var at := hoop * p
		if absf(at.y) < TALL * 0.5 and at.z < fit.y * 0.5:
			most = maxf(most, Vector2(at.x / fit.x, at.z / fit.y).length())
	return fit * most
