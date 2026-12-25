extends TestCase
## Backlog T15: colliders match the look everywhere. LayoutAudit (every
## solid one mesh and its collider, dressing within its collider at body
## height, every route clear for both pairs) runs on every layout in
## data/layouts, and every registry kind is built and audited somewhere:
## a kind no layout places yet is built in a copy of the test street.

const TIER := "full"
const LAYOUTS := "res://data/layouts"
const SCRATCH := "user://test_every_kind.json"
## Where the test street has room for the kinds no layout places: the
## plaza's east end, clear of its route.
const SPARE_X0 := 36.0
const SPARE_X1 := 39.0
const SPARE_Z0 := 13.2
const SPARE_STEP := 0.7
const SPARE_HEIGHT := 1.0  # m


func test_every_layout_and_every_kind_passes_the_audit() -> void:
	var placed := _audit_all()
	check(placed.size() > 0, "layouts found")
	var reg := LayoutFiles.load_registry(DataReader.new())
	var unplaced: Array[String] = []
	for k: String in reg.kinds:
		if not placed.has(k):
			unplaced.append(k)
	if unplaced.is_empty():
		return
	var r := DataReader.new()
	var doc := LayoutFiles.read_json(LAYOUTS.path_join("test_street.json"), r)
	var districts: Array = doc["districts"]
	var street: Dictionary = districts[0]
	var barriers: Array = street["barriers"]
	var props: Array = street["props"]
	var z := SPARE_Z0
	for k in unplaced:
		var kind := reg.get_kind(k)
		if kind.thickness > 0.0:  # a barrier kind, drawn along points
			(
				barriers
				. append(
					{
						"id": "spare_" + k,
						"kind": k,
						"points": [[SPARE_X0, z], [SPARE_X1, z]],
						"height": SPARE_HEIGHT,
					}
				)
			)
		else:
			props.append({"id": "spare_" + k, "kind": k, "x": SPARE_X0, "z": z, "y": 0.15})
		z += SPARE_STEP
	var f := FileAccess.open(SCRATCH, FileAccess.WRITE)
	f.store_string(JSON.stringify(doc))
	f.close()
	var lay := LayoutFiles.load_layout(SCRATCH, r)
	check_eq(r.errors, [] as Array[String], "the test street with %s loads" % str(unplaced))
	if lay == null or not r.errors.is_empty():
		return
	var built := GreyboxBuilder.build(lay)
	check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "%s audit clean" % str(unplaced))
	built.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SCRATCH))


## Audits every layout; returns the kinds they place.
func _audit_all() -> Dictionary[String, bool]:
	var placed: Dictionary[String, bool] = {}
	for name in DirAccess.get_files_at(LAYOUTS):
		if not name.ends_with(".json"):
			continue
		var r := DataReader.new()
		var lay := LayoutFiles.load_layout(LAYOUTS.path_join(name), r)
		check_eq(r.errors, [] as Array[String], "%s loads" % name)
		if lay == null or not r.errors.is_empty():
			continue
		var built := GreyboxBuilder.build(lay)
		check_eq(LayoutAudit.audit(lay, built), [] as Array[String], "%s audit clean" % name)
		built.free()
		for s in lay.solids:
			placed[s.kind.id] = true
		for s in lay.loose:
			placed[s.kind.id] = true
	return placed
