class_name MeshSpots
extends RefCounted
## Where a MultiMesh's instances are, for the tests: without a renderer
## (`--headless`) `get_instance_transform` gives the identity whatever was set,
## so a test that reads it checks nothing (tools/check.py, headless-mesh).

const META := "placed"
const KEPT := "kept"


## As `mm.set_instance_transform(i, xf)`, remembered when nothing is drawn.
static func put(mm: MultiMesh, i: int, xf: Transform3D) -> void:
	mm.set_instance_transform(i, xf)
	if DisplayServer.get_name() != "headless":
		return
	var all: Dictionary = mm.get_meta(META, {})
	all[i] = xf
	mm.set_meta(META, all)


## Where instance `i` was `put`.
static func at(mm: MultiMesh, i: int) -> Transform3D:
	var all: Dictionary = mm.get_meta(META, {})
	assert(all.has(i) or DisplayServer.get_name() != "headless", "not put there by MeshSpots")
	return all.get(i, mm.get_instance_transform(i))


## Puts an instance at each of `all`, and keeps the list for `boxes`: to read it
## back from the renderer would wait for the graphics card.
static func put_all(mm: MultiMesh, all: Array[Transform3D]) -> void:
	for i in all.size():
		put(mm, i, all[i])
	mm.set_meta(KEPT, all)


## The box round each instance that `put_all` placed, in the MultiMesh's own frame.
static func boxes(mm: MultiMesh) -> Array[AABB]:
	var out: Array[AABB] = []
	if not mm.has_meta(KEPT):
		return out
	var all: Array[Transform3D] = mm.get_meta(KEPT)
	var box := mm.mesh.get_aabb()
	for xf in all:
		out.append(xf * box)
	return out
