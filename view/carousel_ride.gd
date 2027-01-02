class_name CarouselRide
extends Node3D
## What goes round on Tibidabo's carousel (docs/specs/tibidabo.md): the
## game's own nine dogs as painted wooden animals on brass poles, rising and
## falling as they pass, to a band organ. Each dog is one still mesh made
## once from the living one's shapes. Drawing and sound only.

const TURN := 0.42  # rad/s
const OUT := 2.5  # m from the middle to the dogs
const RISE := 0.16  # m up and down
const RISES := 2.0  # per turn
const FLOOR := 0.62  # m above the ground, a dog's feet at their lowest
const POLE_TOP := 3.3
const POLE_R := 0.02
const BIG := 1.25  # a wooden dog is bigger than a real one
const RUNNING := 6.6  # m/s, the stride they were carved in
const ORGAN_DB := -13.0
const HEARD := 34.0  # m
const HIDE := 90.0

var dogs: Array[Node3D] = []
var organ: AudioStreamPlayer3D
var _t := 0.0


func bind(layout: Layout) -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	dogs.clear()
	organ = null
	var middle: Solid = null
	for s in layout.solids:
		if s.kind.id == "carousel":
			middle = s
	visible = middle != null
	if middle == null:
		return
	position = Vector3(middle.center.x, middle.center.y - middle.half.y, middle.center.z)
	var cache: Dictionary[String, Material] = {}
	var brass := ToyMesh.paint(cache, "brass", FairFurniture.BRASS, 0.3, 0.7)
	var ids := DogBreeds.ORDER
	for k in ids.size():
		var seat := Node3D.new()
		seat.name = "Seat%d" % k
		seat.rotation.y = TAU * k / ids.size()
		add_child(seat)
		var pole := ToyMesh.new()
		var foot := Vector3(0.0, FairFurniture.DECK, 0.0)
		pole.tube(brass, PackedVector3Array([foot, Vector3(0.0, POLE_TOP, 0.0)]), POLE_R, 6)
		var stick := MeshInstance3D.new()
		stick.mesh = pole.mesh()
		stick.position = Vector3(OUT, 0.0, 0.0)
		stick.visibility_range_end = HIDE
		seat.add_child(stick)
		var dog := MeshInstance3D.new()
		dog.mesh = carved(ids[k])
		dog.material_override = _paint()
		dog.scale = Vector3.ONE * BIG
		dog.position = Vector3(OUT, FLOOR, 0.0)
		dog.visibility_range_end = HIDE
		seat.add_child(dog)
		dogs.append(dog)
	organ = AudioStreamPlayer3D.new()
	organ.stream = SoundSynth.organ_loop()
	organ.volume_db = ORGAN_DB
	organ.unit_size = 6.0
	organ.max_distance = HEARD
	organ.bus = AudioBuses.EFFECTS
	organ.position = Vector3.UP * 2.0
	organ.autoplay = true
	add_child(organ)
	update(0.0)


func update(dt: float) -> void:
	if dogs.is_empty():
		return
	_t += dt
	rotation.y = fmod(_t * TURN, TAU)
	for k in dogs.size():
		var beat := _t * TURN * RISES + TAU * k * 4.0 / dogs.size()
		dogs[k].position.y = FLOOR + RISE * (0.5 + 0.5 * sin(beat))


## Breed `id` in one mesh, in mid-stride: her skin cut coarse, without
## its fur, her colors painted on.
static func carved(id: String) -> ArrayMesh:
	var body := DogBody.new()
	SkinMesh.carving = true
	body.build(id)
	SkinMesh.carving = false
	body.speed = RUNNING
	for _i in 20:
		body.tick(0.03)
	body.stiffen()
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	_gather(body, Transform3D.IDENTITY, points, normals, colors, index)
	body.free()
	return Carved.mesh(points, normals, index, colors)


static func _gather(
	node: Node3D,
	at: Transform3D,
	points: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	index: PackedInt32Array
) -> void:
	var here := at * node.transform
	var mi := node as MeshInstance3D
	if mi != null and mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		var ball := mi.mesh as SphereMesh
		if ball != null:  # an eye, a nose: small and seen from metres off
			ball.radial_segments = 10
			ball.rings = 5
		var arrays := mi.mesh.surface_get_arrays(0)
		var its_points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var its_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var tints := PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR] != null:
			tints = arrays[Mesh.ARRAY_COLOR]
		var plain := mi.material_override as StandardMaterial3D
		var flat := plain.albedo_color if plain != null else DogEye.LASH
		var turned := here.basis.inverse().transposed()
		var kept: Dictionary[int, int] = {}
		var its_index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in its_index:
			if not kept.has(i):
				kept[i] = points.size()
				points.append(here * its_points[i])
				normals.append((turned * its_normals[i]).normalized())
				colors.append(Color(tints[i], 1.0) if not tints.is_empty() else flat)
			index.append(kept[i])
	for c in node.get_children():
		var child := c as Node3D
		if child != null:
			_gather(child, here, points, normals, colors, index)


static func _paint() -> StandardMaterial3D:
	var m := SkinMesh.material(false)
	m.roughness = 0.28  # varnished
	return m
