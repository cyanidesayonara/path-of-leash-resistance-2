class_name CrowdKit
extends Node3D
## What tells one of the crowd from another by what they carry (docs/specs/people.md,
## Company): a flag on a stick before a tour, a cane,
## a cool box, a child's balloon. One MultiMesh for each, over the bodies CrowdView draws.

enum Item { FLAG, CANE, COOLER, BALLOON }

const WOOD := Color("#6d4a30")
const POLE := Color("#c9ccd0")
const FLAG_COLOR := Color("#f07a24")
const ICE := Color("#2f6fb0")
const LID := Color("#eef0f0")
const BALLOONS: Array[Color] = [Color("#e5484d"), Color("#f0b83a"), Color("#3f8fd0")]

var _crowd: CrowdView
var _who: Array[PackedInt32Array] = []
var _what: Array[MultiMesh] = []


## What somebody of `role` has with them.
static func items(i: int, role: CrowdParty.Role) -> Array[Item]:
	var h := absi(hash([i, "kit"]))
	var out: Array[Item] = []
	match role:
		CrowdParty.Role.GUIDE:
			out.append(Item.FLAG)
		CrowdParty.Role.OLD:
			if h % 10 < 5:
				out.append(Item.CANE)
		CrowdParty.Role.HAWKER:
			out.append(Item.COOLER)
		CrowdParty.Role.CHILD:
			if h % 10 < 3:
				out.append(Item.BALLOON)
	return out


static func open(crowd: CrowdView, sim: CrowdSim) -> CrowdKit:
	var kit := CrowdKit.new()
	kit.name = "CrowdKit"
	kit._crowd = crowd
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.75
	for item: int in Item.values():
		kit._who.append(PackedInt32Array())
	for i in sim.size():
		for item in items(i, sim.role[i] as CrowdParty.Role):
			kit._who[item].append(i)
	for item: int in Item.values():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = made(item)
		mm.instance_count = kit._who[item].size()
		for n in kit._who[item].size():
			mm.set_instance_color(n, paint_of(item, kit._who[item][n]))
		kit._what.append(mm)
		if mm.instance_count == 0:
			continue
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		kit.add_child(node)
	crowd.add_child(kit)
	return kit


static func paint_of(item: int, i: int) -> Color:
	return BALLOONS[i % BALLOONS.size()] if item == Item.BALLOON else Color.WHITE


func _process(_delta: float) -> void:
	var at := _crowd.places()
	for item in _what.size():
		var mm := _what[item]
		for n in _who[item].size():
			var i := _who[item][n]
			if _crowd.in_sight(i):
				MeshSpots.put(mm, n, worn(at[i], item, _crowd.lift(i)))
			else:
				MeshSpots.put(
					mm, n, Transform3D(Basis.from_scale(Vector3.ONE * 1e-4), at[i].origin)
				)


## Where it is on somebody who stands at `who`, `up` m taller than the mesh.
static func worn(who: Transform3D, item: int, up: float) -> Transform3D:
	var at := Vector3.ZERO
	match item:
		Item.FLAG:
			at = CrowdBodies.HAND + Vector3.UP * up
		Item.CANE:
			at = Vector3(-0.25, 0.0, -0.1)
		Item.COOLER:
			at = Vector3(-0.3, 0.32 + up, 0.0)
		Item.BALLOON:
			at = Vector3(-0.24, 0.66 + up, 0.0)
	return who * Transform3D(Basis.IDENTITY, at)


## The mesh of one, white where the owner's color goes.
static func made(item: int) -> ArrayMesh:
	var k := KitMesh.new()
	match item:
		Item.FLAG:
			k.stick(POLE, 0.01, Vector3(0, -0.1, 0), Vector3(0, 1.15, 0))
			k.sheet(FLAG_COLOR, Vector3(0, 1.14, 0), Vector3(0, 0.84, 0), Vector3(0, 0.99, 0.42))
		Item.CANE:
			k.stick(WOOD, 0.013, Vector3.ZERO, Vector3(0, 0.74, 0.02))
			k.stick(WOOD, 0.015, Vector3(0, 0.74, 0.05), Vector3(0, 0.75, -0.06))
		Item.COOLER:
			k.box(ICE, Vector3(0.24, 0.26, 0.38), Vector3(0, 0.13, 0))
			k.box(LID, Vector3(0.26, 0.06, 0.4), Vector3(0, 0.28, 0))
			k.stick(LID, 0.012, Vector3(0, 0.3, -0.14), Vector3(0, 0.38, 0))
			k.stick(LID, 0.012, Vector3(0, 0.38, 0), Vector3(0, 0.3, 0.14))
		Item.BALLOON:
			k.stick(LID, 0.004, Vector3.ZERO, Vector3(0.02, 1.0, 0.05))
			k.ball(Color.WHITE, Vector3(0.15, 0.18, 0.15), Vector3(0.02, 1.17, 0.05))
	return k.sewn()
