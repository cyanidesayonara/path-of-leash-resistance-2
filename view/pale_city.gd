class_name PaleCity
extends Node3D
## The rest of the city, round a barri (docs/specs/skyline.md): the blocks go
## on past the last street in one pale tone, like the plaster round a model's
## one painted piece, and are gone in the haze before they end. How they are
## built is the neighborhood's (BarriAround): the Eixample's cut corners, the
## old town's alleys, a hill inland. Toward the sea there is only sea.
## Nothing in it is any one place, and only the traffic moves.

const SHADER := preload("res://view/shaders/pale_city.gdshader")
const REACH := 230.0  # m of it
const GAP := 7.0  # m from the barri's edge to the first wall
const DEEP := 9.0  # m of house round a courtyard
const CUT := 9.0  # m off a block's corner in the Eixample
const BANK := 3.0  # m from its last houses to a river or a boulevard
const BEACH := 34.0  # m from its last houses to the sea
const UNDER := 0.1  # m its ground lies under the barri's own
const PAPER := Color("#cfc3ae")
const SAND := "beach_sand"
const STRAND := Color("#dcc491")  # its sand, running on past the barri's own
const AT_THE_EDGE := 12.0  # m from it, still the barri's last sand
const WATER := Color("#9fc6cb")
const OVER := 0.06  # m what runs on lies over that ground
const PAVED := Color("#dcd6c8")
## The solids that run on past their barri: water, or paving under trees.
const RUNS_ON: Dictionary[String, Color] = {
	Coast.RIVER: WATER,
	"rambla_promenade": PAVED,
	"passeig_de_gracia/0": PAVED,
}
const AVENUE := 3.0  # m from a boulevard's edge to its trees
const HARBOR := Color("#5f93b0")
const GRAVES_TO := 0.62  # of the barri's width, from the west
const NICHE := 0.12
const STEEP := 3.5  # m from a block's one side to the other: nobody builds there
const TREE := 0.33
const CAR := 0.66
const TAXI := 1.0
## Which way a pitched roof's ridge runs, always along its street.
const RIDGE_X := 0.5
const RIDGE_Z := 1.0
const TAXIS := 0.2  # of the traffic
const LANE := 1.7  # m right of a street's middle
const ROW := 11.0  # m between street trees
const SPEED := Vector2(5.0, 10.0)  # m/s
const CAR_SIZE := Vector3(4.2, 1.6, 1.9)
## The share of houses under a pitched tile roof; the Eixample's are terraces.
const PITCHED := 0.6
const PITCHED_GRID := 0.12
const HILL_STEP := 14.0  # m

var materials: Array[ShaderMaterial] = []
## What the ground is drawn with, the barri's own margins too.
var under: ShaderMaterial
var houses := 0
var around := BarriAround.new()
var _foot := 0.0
var _b := Rect2()
## What runs on past the barri, each the whole length of the land.
var _bands: Array[Rect2] = []
var _rng := RandomNumberGenerator.new()
var _at: Array[Transform3D] = []
var _what := PackedColorArray()


## `spread`: how far out it is built up; past that it is open land.
func bind(layout: Layout, p_around: BarriAround, spread := REACH) -> void:
	around = p_around
	_b = GreyboxBuilder.built_over(layout)
	_foot = layout.ground_y - UNDER
	_rng.seed = 7
	var land := _b.grow(REACH * 1.1)
	var south := _b.end.y + REACH
	var shore := shore_of(layout)
	if shore < INF:
		land.end.y = shore
		south = shore - BEACH
	if around.harbor:
		var edge := around.relief[-1]
		land.end.y = edge.x
		south = _b.end.y + 1.0
		_harbor(edge)
	_ground(land)
	if shore < INF:
		_strand(layout, shore)
	if around.graves:
		_cemetery()
	for id: String in RUNS_ON:
		var bed := layout.solid(id)
		if bed != null:
			_run_on(bed, land, RUNS_ON[id])
	if around.basin > 0.0:
		_basin(land)
	var line := PaleRails.bed(layout)
	if line.has_area():
		_bands.append(Rect2(land.position.x, line.position.y, land.size.x, line.size.y))
		materials.append(PaleRails.haze())
		PaleRails.lay(self, layout, land, _material())
		south = minf(south, line.position.y - PaleRails.CLEAR)
	_blocks(south, spread)
	_traffic(south, spread)


## Where the sand meets the sea (z), or INF where there is none.
static func shore_of(layout: Layout) -> float:
	var out := INF
	for s in layout.solids:
		if s.id.begins_with(SAND):
			var edge := s.center.z + s.half.z
			out = edge if out == INF else maxf(out, edge)
	return out


## Where each house stands (x and z).
func feet() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in _at.size():
		if _what[i].g < TREE * 0.5:
			out.append(Vector2(_at[i].origin.x, _at[i].origin.z))
	return out


func _height(at: Vector2) -> float:
	return around.height(at, _b, REACH)


## Clears the houses from where the barri's name stands: its middle, half its
## width and depth and the way it faces, by how far it has come up.
func clear_for(at: Vector2, half: Vector2, faces: Vector2, share: float) -> void:
	for m in materials:
		m.set_shader_parameter("clearing", Vector4(at.x, at.y, half.x, half.y))
		m.set_shader_parameter("clearing_faces", faces)
		m.set_shader_parameter("cleared", share)


func _material(moving := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("paper", PAPER)
	m.set_shader_parameter("inside", Vector4(_b.position.x, _b.position.y, _b.end.x, _b.end.y))
	m.set_shader_parameter("reach", REACH)
	m.set_shader_parameter("foot", _foot)
	m.set_shader_parameter("hill", around.hill)
	m.set_shader_parameter("relief", around.relief)
	m.set_shader_parameter("reliefs", around.relief.size())
	m.set_shader_parameter("swell", around.swell)
	m.set_shader_parameter("roofs", around.roofs)
	m.set_shader_parameter("moving", moving)
	materials.append(m)
	return m


## The ground outside the barri, in four pieces: inside it are rivers and
## ponds lower than this.
func _ground(land: Rect2) -> void:
	var mat := _material()
	mat.set_shader_parameter("land", true)
	mat.set_shader_parameter("meadow", smoothstep(0.5, 0.9, around.green))
	under = _material()
	under.set_shader_parameter("land", true)
	under.set_shader_parameter("reliefs", 0)
	var b := _b
	var z1 := minf(b.end.y, land.end.y)
	for piece: Rect2 in [
		Rect2(land.position, Vector2(land.size.x, b.position.y - land.position.y)),
		Rect2(land.position.x, b.end.y, land.size.x, land.end.y - b.end.y),
		Rect2(land.position.x, b.position.y, b.position.x - land.position.x, z1 - b.position.y),
		Rect2(b.end.x, b.position.y, land.end.x - b.end.x, z1 - b.position.y),
	]:
		if piece.size.y < 0.1:
			continue
		var mi := MeshInstance3D.new()
		mi.name = "Ground%d" % get_child_count()
		mi.mesh = _sheet(piece)
		mi.material_override = mat
		mi.position.y = _foot
		mi.extra_cull_margin = REACH
		_show(mi)
	if around.relief.is_empty():
		return
	var cliffs := MeshInstance3D.new()
	cliffs.name = "Cliffs"
	cliffs.mesh = PaleCliffs.mesh(Rect2(b.position, Vector2(b.size.x, z1 - b.position.y)), around)
	cliffs.material_override = mat
	cliffs.position.y = _foot
	cliffs.extra_cull_margin = REACH
	_show(cliffs)


## `piece` of ground with points wherever the land bends, for the shader to lift.
func _sheet(piece: Rect2) -> Mesh:
	var rows := PackedFloat32Array([piece.position.y, piece.end.y])
	for k in int(piece.size.y / HILL_STEP):
		rows.append(piece.position.y + (k + 1) * HILL_STEP)
	for bend in around.relief:
		if bend.x > piece.position.y and bend.x < piece.end.y:
			rows.append(bend.x)
	rows.sort()
	var across := maxi(1, ceili(piece.size.x / HILL_STEP)) if around.swell > 0.0 else 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for z in rows:
		for k in across + 1:
			st.add_vertex(Vector3(piece.position.x + piece.size.x * k / across, 0.0, z))
	for r in rows.size() - 1:
		for k in across:
			var a := r * (across + 1) + k
			var b := a + across + 1
			for v: int in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(v)
	return st.commit()


## The beach does not end with the barri: its first and last sand run on along
## the bending waterline until the haze has them.
func _strand(layout: Layout, shore: float) -> void:
	var sea := layout.sea_level
	for s in layout.solids:
		if s.id.begins_with(BeachDressing.SEA) and absf(s.center.z - s.half.z - shore) < 0.1:
			sea = s.top()
	var mat := _material()
	mat.set_shader_parameter("land", true)
	mat.set_shader_parameter("reliefs", 0)
	mat.set_shader_parameter("paper", STRAND)
	for s in layout.solids:
		var at := GreyboxBuilder.footprint(s)
		if not s.id.begins_with(SAND) or at.end.y < shore - 0.1:
			continue
		var runs: Array[Vector2] = []
		if at.position.x < _b.position.x + AT_THE_EDGE:
			runs.append(Vector2(_b.position.x - REACH * 1.1, at.position.x))
		if at.end.x > _b.end.x - AT_THE_EDGE:
			runs.append(Vector2(at.end.x, _b.end.x + REACH * 1.1))
		for x in runs:
			if _bands.any(func(w: Rect2) -> bool: return w.position.x < x.y and w.end.x > x.x):
				continue
			var top := s.top() - 0.01
			_stretch("Strand", Coast.slope(x, shore, top, top - sea), mat)
			var dry := PlaneMesh.new()
			dry.size = Vector2(x.y - x.x, at.size.y)
			_stretch("DrySand", dry, mat).position = Vector3(
				(x.x + x.y) * 0.5, top, at.get_center().y
			)


func _stretch(label: String, mesh: Mesh, mat: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "%s%d" % [label, get_child_count()]
	mi.mesh = mesh
	mi.material_override = mat
	_show(mi)
	return mi


## The water below a cliff.
func _harbor(edge: Vector2) -> void:
	var mat := _material()
	mat.set_shader_parameter("land", true)
	mat.set_shader_parameter("reliefs", 0)
	mat.set_shader_parameter("paper", HARBOR)
	var plane := PlaneMesh.new()
	plane.size = Vector2(_b.size.x + REACH * 2.2, REACH * 1.2)
	var mi := MeshInstance3D.new()
	mi.name = "Harbor"
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(_b.get_center().x, _foot + edge.y, edge.x + plane.size.y * 0.5)
	_show(mi)


## Rows of white niches and cypresses up the cliff's west half, as Montjuïc's
## cemetery climbs over the harbor.
func _cemetery() -> void:
	var foot := around.relief[-1].x - 3.0
	var top := around.relief[-2].x + 2.0
	var west := _b.position.x - 40.0
	var east := _b.position.x + _b.size.x * GRAVES_TO
	var z := top
	while z < foot:
		var x := west + _rng.randf_range(0.0, 6.0)
		while x < east:
			var wide := _rng.randf_range(9.0, 20.0)
			var at := Vector2(x + wide * 0.5, z)
			_add(at, Vector3(wide, 3.4, 2.6), _rng.randf_range(1.1, 1.18), NICHE)
			x += wide + 1.6
			if _rng.randf() < 0.7:
				var tall := _rng.randf_range(5.0, 8.0)
				_add(Vector2(x, z), Vector3(1.9, tall, 1.9), 0.8, TREE)
			x += 1.6
		z += 5.2
	for _i in 90:
		var at := Vector2(
			_rng.randf_range(east + 4.0, _b.end.x + 60.0), _rng.randf_range(top, foot)
		)
		_add(at, Vector3.ONE * _rng.randf_range(2.6, 5.0), _rng.randf_range(0.85, 1.0), TREE)


## A harbor along the barri's whole west side, down to the sea.
func _basin(land: Rect2) -> void:
	var from := Vector2(_b.position.x - around.basin, _b.position.y)
	var water := Rect2(from, Vector2(around.basin, land.end.y - from.y))
	_bands.append(water)
	var mat := _material()
	mat.set_shader_parameter("land", true)
	mat.set_shader_parameter("paper", WATER)
	var plane := PlaneMesh.new()
	plane.size = water.size
	var mi := MeshInstance3D.new()
	mi.name = "Basin"
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(water.get_center().x, _foot + OVER, water.get_center().y)
	_show(mi)


## A river or a boulevard does not end with the barri: on it goes, the way it
## runs there, a boulevard between its trees.
func _run_on(bed: Solid, land: Rect2, col: Color) -> void:
	var at := GreyboxBuilder.footprint(bed)
	var across := at.size.x > at.size.y
	var band := Rect2(at.position.x, land.position.y, at.size.x, land.size.y)
	if across:
		band = Rect2(land.position.x, at.position.y, land.size.x, at.size.y)
	_bands.append(band)
	var mat := _material()
	mat.set_shader_parameter("land", true)
	mat.set_shader_parameter("paper", col)
	for piece: Rect2 in _past(band, at):
		if piece.size.x <= 0.0 or piece.size.y <= 0.0:
			continue
		var plane := PlaneMesh.new()
		plane.size = piece.size
		var mi := MeshInstance3D.new()
		mi.name = "On%d" % get_child_count()
		mi.mesh = plane
		mi.material_override = mat
		mi.position = Vector3(piece.get_center().x, _foot + OVER, piece.get_center().y)
		_show(mi)
		if col != WATER:
			_avenue(piece, across)


## Trees down both sides of a boulevard.
func _avenue(piece: Rect2, across: bool) -> void:
	var span := piece.size.x if across else piece.size.y
	var wide := piece.size.y if across else piece.size.x
	for k in int(span / ROW):
		for side: float in [AVENUE, wide - AVENUE]:
			var along := (k + 0.5) * ROW
			var at := piece.position + (Vector2(along, side) if across else Vector2(side, along))
			_add(at, Vector3(5.0, 6.0, 5.0), _rng.randf_range(0.9, 1.06), TREE, 0.0, 2.0)


## The two ends of `band` past its own `bed`, as far as there is land.
static func _past(band: Rect2, bed: Rect2) -> Array[Rect2]:
	if band.size.x > band.size.y:
		var west := Vector2(bed.position.x - band.position.x, band.size.y)
		var east := Vector2(band.end.x - bed.end.x, band.size.y)
		return [Rect2(band.position, west), Rect2(Vector2(bed.end.x, band.position.y), east)]
	var top := Vector2(band.size.x, bed.position.y - band.position.y)
	var low := Vector2(band.size.x, band.end.y - bed.end.y)
	return [Rect2(band.position, top), Rect2(Vector2(band.position.x, bed.end.y), low)]


func _show(mi: GeometryInstance3D) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Blocks on a grid that starts at the barri's own corner.
func _blocks(south: float, spread: float) -> void:
	var skip := _b.grow(GAP - 0.5)
	var built := _b.grow(spread)
	for gx in _lines(_b.position.x, _b.end.x, around.block.x):
		for gz in _lines(_b.position.y, _b.end.y, around.block.y):
			var block := Rect2(gx.x, gz.x, gx.y - gx.x, gz.y - gz.x)
			var wet := _bands.any(func(b: Rect2) -> bool: return b.grow(BANK).intersects(block))
			var fall := absf(_height(block.position) - _height(block.end))
			if (
				fall > STEEP + around.hill * 0.2
				or wet
				or skip.intersects(block)
				or block.end.y > south
				or not built.intersects(block)
			):
				continue
			if _rng.randf() < around.green:
				_park(block)
				continue
			_ring(block)
			if around.trees:
				_row(block)
	houses = 0
	for c in _what:
		houses += int(c.g < NICHE * 0.5)
	var mesh: Array[Mesh] = [roofed_box()]
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 6
	ball.rings = 3
	mesh.append(ball)
	var mat := _material()
	for kind: int in 2:
		var some := PackedInt32Array()
		for k in _at.size():
			if int(_what[k].g > TREE * 0.6) == kind:
				some.append(k)
		if some.is_empty():
			continue
		var mm := _many(mesh[kind], some.size())
		for i in some.size():
			mm.set_instance_transform(i, _at[some[i]])
			mm.set_instance_color(i, _what[some[i]])
		_stand(mm, "Trees" if kind == 1 else "Houses", mat)


## A house, 1 m each way: no floor, and a top the shader can raise into a roof
## along either axis. A top's UV says which quarter of it a point is in.
static func roofed_box() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 4:
		var way := Basis(Vector3.UP, turn * PI * 0.5)
		var wall: Array[Vector3] = [
			Vector3(-0.5, -0.5, 0.5),
			Vector3(-0.5, 0.5, 0.5),
			Vector3(0.0, 0.5, 0.5),
			Vector3(0.5, 0.5, 0.5),
			Vector3(0.5, -0.5, 0.5),
		]
		st.set_normal((way * Vector3.BACK).round())
		st.set_uv(Vector2.ZERO)
		for k: int in [0, 1, 2, 0, 2, 4, 2, 3, 4]:
			st.add_vertex(way * wall[k])
		var middle := way * Vector3(0.25, 0.5, 0.25)
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(signf(middle.x), signf(middle.z)))
		var top: Array[Vector3] = [
			Vector3(0.0, 0.5, 0.0),
			Vector3(0.5, 0.5, 0.0),
			Vector3(0.5, 0.5, 0.5),
			Vector3(0.0, 0.5, 0.5)
		]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.add_vertex(way * top[k])
	st.index()
	return st.commit()


static func _many(mesh: Mesh, count: int, custom := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = custom
	mm.mesh = mesh
	mm.instance_count = count
	return mm


func _stand(mm: MultiMesh, label: String, mat: ShaderMaterial) -> void:
	var mi := MultiMeshInstance3D.new()
	mi.name = label
	mi.multimesh = mm
	mi.material_override = mat
	# the shader climbs the hill and drives the cars
	var over := _b.grow(REACH * 1.2)
	mi.custom_aabb = AABB(
		Vector3(over.position.x, _foot - 60.0, over.position.y),
		Vector3(over.size.x, around.hill + around.low + around.more + 120.0, over.size.y)
	)
	_show(mi)


## Where blocks begin and end along one axis: as many whole ones as fit beside
## the barri, and on outward to the last of it.
func _lines(from: float, to: float, side: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var gap := around.street
	var n := maxi(1, roundi((to - from + gap) / (side + gap)))
	var pitch := (to - from + gap) / n
	var more := ceili(REACH / pitch)
	for k in range(-more, n + more):
		var a := from + k * pitch
		if k < 0:
			a -= GAP - gap
		elif k >= n:
			a += GAP - gap
		out.append(Vector2(a, a + pitch - gap))
	return out


func _add(c: Vector2, size: Vector3, tone: float, kind := 0.0, turn := 0.0, up := 0.0) -> void:
	var turned := Basis(Vector3.UP, turn) * Basis.from_scale(size)
	_at.append(Transform3D(turned, Vector3(c.x, _foot + up + size.y * 0.5, c.y)))
	_what.append(Color(tone, kind, 0.0))


func _house(r: Rect2, along_x: bool) -> void:
	var high := around.low + around.more * _rng.randf()
	_add(r.get_center(), Vector3(r.size.x, high, r.size.y), _rng.randf_range(0.93, 1.03))
	# by where it stands, not by the dice: the rest of the city stays as it was
	var pick := fposmod(sin(r.position.x * 12.99 + r.position.y * 78.23) * 43758.5, 1.0)
	if pick < (PITCHED_GRID if around.chamfer else PITCHED):
		_what[-1].b = RIDGE_X if along_x else RIDGE_Z


## A ring of houses round a courtyard; its corners cut where the Eixample is.
func _ring(block: Rect2) -> void:
	var p := block.position
	var s := block.size
	var deep := minf(DEEP, s.y * 0.5)
	var cut := CUT if around.chamfer else 0.0
	for z: float in [p.y, block.end.y - deep]:
		var x := p.x + cut
		var end := block.end.x - cut
		while x < end - 0.1:
			var wide := minf(_rng.randf_range(8.0, 13.0), end - x)
			if end - x - wide < 5.0:
				wide = end - x
			_house(Rect2(x, z, wide, deep), true)
			x += wide
	var side := minf(DEEP, s.x * 0.5)
	var from := p.y + maxf(deep, cut)
	var inner := block.end.y - maxf(deep, cut) - from
	if inner > 2.0:
		for x: float in [p.x, block.end.x - side]:
			for half: float in [0.0, 0.5]:
				_house(Rect2(x, from + inner * half, side, inner * 0.5), false)
	if around.chamfer:
		for corner: Vector2 in [p, Vector2(block.end.x, p.y), block.end, Vector2(p.x, block.end.y)]:
			var toward := (block.get_center() - corner).sign()
			var high := around.low + around.more * _rng.randf()
			_add(
				corner + toward * CUT * 0.86,
				Vector3(CUT * 1.42, high, CUT),
				0.98,
				0.0,
				PI * 0.25 * toward.x * toward.y
			)


## Trees instead of houses.
func _park(block: Rect2) -> void:
	for _i in ceili(block.get_area() / 60.0):
		var wide := _rng.randf_range(4.5, 8.0)
		var at := block.position + block.size * Vector2(_rng.randf(), _rng.randf())
		_add(at, Vector3(wide, wide * 1.1, wide), _rng.randf_range(0.88, 1.08), TREE, 0.0, 1.0)


## Street trees along a block's two long sides.
func _row(block: Rect2) -> void:
	for k in int(block.size.x / ROW):
		for z: float in [block.position.y - 2.4, block.end.y + 2.4]:
			var at := Vector2(block.position.x + (k + 0.5) * ROW, z)
			_add(at, Vector3(3.8, 4.4, 3.8), _rng.randf_range(0.9, 1.06), TREE, 0.0, 2.0)


## Cars along the streets that miss the barri, on the right, for ever.
func _traffic(south: float, spread: float) -> void:
	var out := minf(REACH * 0.85, spread)
	var west := _b.position.x - out
	var north := _b.position.y - out
	var last := minf(south, _b.end.y + out)
	var runs: Array[Transform3D] = []
	var lengths := PackedFloat32Array()
	for gz in _lines(_b.position.y, _b.end.y, around.block.y):
		var z := gz.y + around.street * 0.5
		if z > north and z < last and (z < _b.position.y or z > _b.end.y):
			runs.append(Transform3D(Basis.IDENTITY, Vector3(west, 0.0, z)))
			lengths.append(_b.size.x + out * 2.0)
	for gx in _lines(_b.position.x, _b.end.x, around.block.x):
		var x := gx.y + around.street * 0.5
		if (
			absf(x - _b.get_center().x) < _b.size.x * 0.5 + out
			and (x < _b.position.x or x > _b.end.x)
		):
			runs.append(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(x, 0.0, north)))
			lengths.append(last - north)
	if runs.is_empty() or around.cars <= 0:
		return
	var mm := _many(CarMesh.far_off(), around.cars, true)
	for i in around.cars:
		var k := _rng.randi() % runs.size()
		var run := runs[k]
		if i % 2 == 1:  # the other way
			run = run * Transform3D(Basis(Vector3.UP, PI), Vector3(lengths[k], 0.0, 0.0))
		run = run * Transform3D(Basis.IDENTITY, Vector3(0.0, _foot + CAR_SIZE.y * 0.5, LANE))
		run.basis = run.basis * Basis.from_scale(CAR_SIZE)
		mm.set_instance_transform(i, run)
		mm.set_instance_color(i, Color(1.0, TAXI if _rng.randf() < TAXIS else CAR, 0.0))
		var speed := _rng.randf_range(SPEED.x, SPEED.y)
		mm.set_instance_custom_data(i, Color(_rng.randf(), speed, lengths[k]))
	_stand(mm, "Traffic", _material(true))
