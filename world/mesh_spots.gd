class_name MeshSpots
extends RefCounted
## Where a MultiMesh's instances are, for the tests: without a renderer
## (`--headless`) `get_instance_transform` gives the identity whatever was set,
## so a test that reads it checks nothing (tools/check.py, headless-mesh).

const META := "placed"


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
