class_name SceneCast
extends Node3D
## Who is in one small scene, and what they have with them
## (docs/specs/street-scenes.md). Each scene extends this and poses them by its
## StreetScene. Reads the sim, never writes it.

const HEARD := 30.0  # m
const SAID := 2.0  # s a line stays up

var world: SimWorld
## Greybox, whose heaps the burying takes away; null in a test.
var city: Node3D
var people: Array[HumanBody] = []
## The paints of its things (ToyMesh.paint).
var cache: Dictionary[String, Material] = {}
var _said := 0.0
var _rng := RandomNumberGenerator.new()


func bind(p_world: SimWorld, p_city: Node3D) -> void:
	world = p_world
	city = p_city
	_rng.seed = name.hash()
	_build()


func draw(_dt: float) -> void:
	pass


func _build() -> void:
	pass


## Somebody of your human's make, standing at `at` and turned `yaw`: as luck has
## it but for what `looks` says (HumanLook's parts). No phone in hand unless they
## are to have one. `size` of a grown one.
func _person(
	at: Vector3, yaw: float, looks: Dictionary, with_phone := false, size := 1.0
) -> HumanBody:
	var one := HumanBody.new()
	add_child(one)
	var outfit := HumanLook.rolled(HumanLook.usual(people.size()), _rng)
	outfit.merge(looks, true)
	one.build(outfit, people.size())
	if with_phone:
		one.hold_reel(false)
	else:
		one.empty_hands()
	one.mood = HumanBody.Mood.STOP
	one.position = at
	one.rotation.y = yaw
	one.scale *= size
	people.append(one)
	return one


## A thing of the scene's, its mesh built once.
func _thing(t: ToyMesh, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh()
	mi.position = at
	add_child(mi)
	return mi


func _sound(stream: AudioStreamWAV, at: Vector3, db := 0.0) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.volume_db = db
	p.unit_size = 6.0
	p.max_distance = HEARD
	p.bus = AudioBuses.EFFECTS
	p.position = at
	add_child(p)
	return p


func _play(p: AudioStreamPlayer3D) -> void:
	if p.is_inside_tree():
		p.play()


## Has `s` say `what` for a while (_hush takes it down).
func _say(s: Speech, what: String) -> void:
	s.text = what
	s.visible = true
	_said = SAID


func _hush(s: Speech, dt: float) -> void:
	_said -= dt
	s.visible = _said > 0.0


## Has `one` look at the nearest dog.
func _watch(one: HumanBody) -> void:
	var i := StreetScene.dog_by(world, one.position, INF)
	one.look_at_point = Vector3.INF
	if i >= 0:
		var there := world.dogs[i].position + Vector3.UP * 0.35
		one.look_at_point = one.transform.affine_inverse() * there


## The turn that has somebody at `from` face `to`.
static func facing(from: Vector3, to: Vector3) -> float:
	return atan2(from.x - to.x, from.z - to.z)
