class_name UnderpassArt
extends RefCounted
## The murals down the walls of Badalona's underpasses, and the lamps under the
## line (docs/specs/badalona.md): sea life in two of them, the beach seen from
## above in Carrer del Mar's. The pictures are from Santtu's portfolio walk.

const SEALIFE := preload("res://world/textures/underpass_sealife.webp")
const BEACH := preload("res://world/textures/underpass_beach.webp")
const UNDER := "bad_sota_"
const STEPS := "bad_escales_"
const FROM_ABOVE := "bad_sota_w"  # Carrer del Mar's
const OFF := 0.04  # m off the wall, over its joints
const LAMP := Vector3(0.14, 0.08, 6.6)  # coord-ok: a size
const GLOW := 0.16  # of its own color, where little light comes in


static func add(root: Node3D, layout: Layout, cache: Dictionary[String, Material]) -> void:
	for s in layout.solids:
		if not s.id.begins_with(UNDER):
			continue
		var steps := STEPS + s.id.trim_prefix(UNDER)
		var z := Vector2(s.center.z, s.center.z)
		for step in layout.solids:
			if step.id.begins_with(steps):
				z.x = minf(z.x, step.center.z - step.half.z)
				z.y = maxf(z.y, step.center.z + step.half.z)
		_pair(root, layout, s, z, cache)


## Both walls from the top step on the town's side to the one on the sea's.
static func _pair(
	root: Node3D, layout: Layout, pit: Solid, z: Vector2, cache: Dictionary[String, Material]
) -> void:
	var beach := pit.id == FROM_ABOVE
	var up := layout.ground_y
	var paint := _paint(
		cache, "_under_beach" if beach else "_under_sea", BEACH if beach else SEALIFE
	)
	for side: float in [-1.0, 1.0]:
		var x := pit.center.x + side * (pit.half.x - OFF)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		if beach:  # twice, the sand at each end and deep water under the line
			var mid := (z.x + z.y) * 0.5
			_picture(st, Rect2(1.0, 0.0, -1.0, 1.0), x, side, Vector4(z.x, mid, pit.top(), up))
			_picture(st, Rect2(0.0, 0.0, 1.0, 1.0), x, side, Vector4(mid, z.y, pit.top(), up))
		else:  # a wall each, and the beach in both at the sea's end
			var half := Rect2(0.0, 0.0, 1.0, 0.5) if side > 0.0 else Rect2(1.0, 0.5, -1.0, 0.5)
			_picture(st, half, x, side, Vector4(z.x, z.y, pit.top(), up))
		root.add_child(_part("Mural_%s_%d" % [pit.id, int(side)], st.commit(), paint))
	var t := ToyMesh.new()
	for side: float in [-1.0, 1.0]:
		var at := Vector3(pit.center.x + side * pit.half.x * 0.5, -0.05, pit.center.z)
		t.box(RoundHotel.lamp_lit(cache), LAMP, at)
	var lamps := _part("Lamps_%s" % pit.id, t.mesh(), null)
	for deck in layout.solids:  # on the bridge's node they fade with it
		if deck.kind.id == "rail_deck" and absf(deck.center.x - pit.center.x) < 1.0:
			lamps.position = -deck.center
			root.get_node(NodePath(deck.id.validate_node_name())).add_child(lamps)
			return
	root.add_child(lamps)


## The part `of` a picture on the wall at `x`, on its left the town's end; `on`
## is where along z, then up y, it goes.
static func _picture(st: SurfaceTool, of: Rect2, x: float, side: float, on: Vector4) -> void:
	var corners: Array[Vector2] = [Vector2.ZERO, Vector2.DOWN, Vector2.ONE, Vector2.RIGHT]
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if side < 0.0:
		order.reverse()
	st.set_normal(Vector3.LEFT * side)
	for k in order:
		var c := corners[k]
		st.set_uv(of.position + Vector2(c.x, 1.0 - c.y) * of.size)
		st.add_vertex(Vector3(x, lerpf(on.z, on.w, c.y), lerpf(on.x, on.y, c.x)))


static func _part(named: String, mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = named
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _paint(cache: Dictionary[String, Material], key: String, art: Texture2D) -> Material:
	if not cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = art
		m.roughness = 0.9
		m.texture_repeat = false
		m.emission_enabled = true
		m.emission_texture = art
		m.emission_energy_multiplier = GLOW
		cache[key] = m
	return cache[key]
