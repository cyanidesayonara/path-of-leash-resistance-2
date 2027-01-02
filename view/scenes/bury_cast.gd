class_name BuryCast
extends SceneCast
## The father asleep on his towel, the child who has plans for him, and the
## sand that lands on him heap by heap (BuryScene).

const LIES := 0.14  # m, the middle of him off the towel
const LONG := 1.6  # m from his heels to the crown of his head
const CHILD := 0.66
const FLIES := 0.55  # s a dug heap is in the air
const GRAINS := 14
const TOWEL := Color("#e06a4e")
const STRIPE := Color("#f6e7c8")
## The mounds over him: how far along him from the heels, how wide, how high.
const MOUNDS: Array[Vector3] = [
	Vector3(0.38, 0.42, 0.42),  # coord-ok: a shape
	Vector3(0.74, 0.5, 0.52),  # coord-ok: a shape
	Vector3(1.04, 0.42, 0.46),  # coord-ok: a shape
]
const DAD := {"hair": 7, "top": 1, "top_color": 0, "bottoms": 2, "height": 2, "build": 3}
const KID := {"hair": 4, "top": 2, "top_color": 4, "bottoms": 2, "height": 2, "build": 1, "head": 2}
const MORE: Array[String] = ["Aquí, aquí!", "Més sorra!", "Shhh!"]

var mounds: Array[MeshInstance3D] = []
var _way := Vector3.RIGHT  # from his heels to his head
var _foot := Vector3.ZERO
var _says: Speech
var _snores: Speech
var _flying: MultiMeshInstance3D
var _from := Vector3.ZERO
var _since := INF
var _count := 0
var _phase := 0
var _thud: AudioStreamPlayer3D
var _cheer: AudioStreamPlayer3D
var _t := 0.0


func draw(dt: float) -> void:
	var s: BuryScene = world.scenes.all["bury"]
	_t += dt
	_since += dt
	_hush(_says, dt)
	while _count < s.on_him.size():
		_heap_on(s.on_him[_count])
		_count += 1
	if s.phase != _phase:
		_phase = s.phase
		if _phase == BuryScene.Phase.AWAKE:
			_say(_says, "PAPA SORRA!")
			_play(_cheer)
	_throw()
	var done := s.phase == BuryScene.Phase.AWAKE
	var dad := people[0]
	dad.expression = "asleep"
	dad.look_at_point = Vector3.INF
	if done:
		dad.expression = "startled" if s.t < 1.4 else "laugh"
		if s.t < 1.4:  # down at where he was
			dad.look_at_point = Vector3(0.0, 0.3, -1.2)  # coord-ok: a glance
	dad.tick(dt)
	_snores.visible = not done and fmod(_t, 4.0) < 1.6
	var child := people[1]
	var glad := done or _since < 1.2
	child.expression = "laugh" if glad else "grin"
	var hop := absf(sin(_t * 8.0)) * 0.12 if glad else 0.0
	child.position.y = s.places["child"].y + hop
	_watch(child)
	# points at the next heap, or throws both arms up
	child.leash_hand = Vector3(0.3, 1.5, -0.12) if glad else Vector3(0.24, 1.05, -0.36)
	child.other_hand = Vector3(-0.3, 1.5, -0.12) if glad else Vector3(-0.22, 0.8, -0.16)
	child.tick(dt)


## Heap `k` is dug: out of the street, and into the air.
func _heap_on(k: int) -> void:
	var heap := world.business.spots[k]
	_from = Vector3(heap.center.x, heap.bottom() + 0.1, heap.center.z)
	_since = 0.0
	_say(_says, MORE[_count % MORE.size()])
	_play(_thud)
	var node := city.get_node_or_null(heap.id.validate_node_name()) if city != null else null
	if node is Node3D:
		(node as Node3D).visible = false


func _throw() -> void:
	var share := _since / FLIES
	_flying.visible = share < 1.0
	for n in mounds.size():
		var on := 1.0 if n < _count - 1 else 0.0
		if n == _count - 1:
			on = smoothstep(0.5, 1.3, share)
		mounds[n].visible = on > 0.0
		mounds[n].scale = Vector3.ONE * maxf(on, 0.01)
	if not _flying.visible or _count == 0:
		return
	var to := mounds[_count - 1].position
	for i in GRAINS:
		var u := clampf(share * 1.25 - 0.25 * i / GRAINS, 0.0, 1.0)
		var at := _from.lerp(to, u) + Vector3.UP * 4.0 * u * (1.0 - u) * (0.7 + 0.03 * i)
		at += Vector3(sin(i * 2.4), 0.0, cos(i * 2.4)) * 0.16
		MeshSpots.put(_flying.multimesh, i, Transform3D(Basis.IDENTITY, at))


func _build() -> void:
	var s: BuryScene = world.scenes.all["bury"]
	_foot = s.at - _way * LONG * 0.5
	var dad := _person(s.at, 0.0, DAD)
	# flat on his back, his heels at _foot
	var lying := Basis(Vector3.UP, atan2(_way.x, _way.z)) * Basis(Vector3.RIGHT, PI * 0.5)
	dad.transform = Transform3D(lying * dad.basis, _foot + Vector3.UP * LIES)
	dad.leash_hand = Vector3(0.24, 0.72, -0.04)
	dad.other_hand = Vector3(-0.12, 0.95, -0.16)
	var child := s.places["child"]
	_person(child, facing(child, s.at), KID, false, CHILD)
	_says = Speech.open(self, Speech.Kind.SAY, "", child + Vector3.UP * 1.25)
	_snores = Speech.open(self, Speech.Kind.SOUND, "Zzz", s.at + _way * 0.8 + Vector3.UP * 0.6)
	_lay_towel(s.at)
	var sand := ToyMesh.paint(cache, "sand", SceneThings.SAND, 1.0)
	var wet := ToyMesh.paint(cache, "wet", SceneThings.WET_SAND, 1.0)
	for m in MOUNDS:
		var t := ToyMesh.new()
		t.ball(sand, m.y, Vector3.ZERO, Vector3(0.95, m.z / m.y, 0.9), 14)
		for k in 5:
			var a := TAU * k / 5.0
			var at := Vector3(cos(a) * m.y * 0.6, m.z * 0.72, sin(a) * m.y * 0.55)
			t.ball(wet if k % 2 == 0 else sand, 0.07, at, Vector3(1.2, 0.5, 1.2), 7)  # coord-ok: a shape
		mounds.append(_thing(t, _foot + _way * m.x))
	_grains(sand)
	_thud = _sound(BossSynth.thump(), s.at, -8.0)
	_cheer = _sound(SoundSynth.goal_chime(), s.at, -6.0)


func _lay_towel(at: Vector3) -> void:
	var t := ToyMesh.new()
	var red := ToyMesh.paint(cache, "towel", TOWEL, 0.95)
	var pale := ToyMesh.paint(cache, "stripe", STRIPE, 0.95)
	t.box(red, Vector3(1.9, 0.02, 0.8), Vector3.UP * 0.012)  # coord-ok: a size
	for k in 5:
		var x := -0.76 + 0.38 * k
		t.box(pale, Vector3(0.1, 0.022, 0.8), Vector3(x, 0.013, 0.0))  # coord-ok: a size
	_thing(t, at)


func _grains(sand: Material) -> void:
	var clod := SphereMesh.new()
	clod.radius = 0.06
	clod.height = 0.1
	clod.radial_segments = 7
	clod.rings = 4
	_flying = MultiMeshInstance3D.new()
	_flying.multimesh = MultiMesh.new()
	_flying.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_flying.multimesh.mesh = clod
	_flying.multimesh.instance_count = GRAINS
	_flying.material_override = sand
	_flying.custom_aabb = AABB(world.scenes.all["bury"].at, Vector3.ZERO).grow(4.0)
	_flying.visible = false
	add_child(_flying)
