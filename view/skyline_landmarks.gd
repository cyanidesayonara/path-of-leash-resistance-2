class_name SkylineLandmarks
extends Node3D
## Distant Barcelona skyline landmarks (docs/WORLD_MAP.md Principle 5):
## Tibidabo & Collserola to the north-west, Sagrada Familia & Torre Glories
## to the east, Montjuic & the Mediterranean Sea to the south. Pure view-layer
## orientation anchors placed outside world_bounds with zero shadow cost.

const SEA_COLOR := Color("#4f8ea8")
const HILL_COLOR := Color("#6a7d64")
const HILL_FAR_COLOR := Color("#7d8e7e")
const STONE_COLOR := Color("#d8be9a")
const TEMPLE_COLOR := Color("#e4d6c0")
const GLORIES_COLOR := Color("#5c6f9c")
const SPIRE_OFFSETS: Array[Vector3] = [
	Vector3(-10.0, 0.0, -8.0),
	Vector3(-4.0, 0.0, -10.0),
	Vector3(4.0, 0.0, -10.0),
	Vector3(10.0, 0.0, -8.0),
	Vector3(-10.0, 0.0, 8.0),
	Vector3(-4.0, 0.0, 10.0),
	Vector3(4.0, 0.0, 10.0),
	Vector3(10.0, 0.0, 8.0),
]

var landmark_count := 0


func bind(layout: Layout) -> void:
	var b := layout.world_bounds
	var y := layout.ground_y - 2.0
	var cx := b.position.x + b.size.x * 0.5
	var span := maxf(b.size.x, b.size.y)
	var sc := clampf(span / 260.0, 0.34, 1.0)
	var pad := clampf(span * 0.42, 26.0, 150.0)
	_add_collserola_tibidabo(Vector3(cx - pad * 0.32, y, b.position.y - pad), sc)
	_add_sagrada_familia(Vector3(b.end.x + pad * 0.85, y, b.position.y - pad * 0.35), sc)
	_add_torre_glories(Vector3(b.end.x + pad * 1.15, y, b.position.y + b.size.y * 0.35), sc)
	_add_montjuic_and_sea(Vector3(cx, y, b.end.y + pad * 1.1), sc)


func _add_collserola_tibidabo(origin: Vector3, sc: float) -> void:
	var group := Node3D.new()
	group.name = "Tibidabo"
	group.position = origin
	group.scale = Vector3.ONE * sc
	var hill_mat := _mat(HILL_COLOR)
	var far_mat := _mat(HILL_FAR_COLOR)
	# Layered Collserola ridge domes
	_add_mesh(group, _sphere(88.0, 72.0), hill_mat, Vector3(0.0, 8.0, 0.0))
	_add_mesh(group, _sphere(115.0, 62.0), far_mat, Vector3(-95.0, 4.0, -25.0))
	_add_mesh(group, _sphere(105.0, 58.0), far_mat, Vector3(110.0, 2.0, -20.0))
	# Temple Expiatori del Sagrat Cor crowning Tibidabo
	var temple_mat := _mat(TEMPLE_COLOR)
	_add_mesh(group, _box(18.0, 16.0, 14.0), temple_mat, Vector3(0.0, 48.0, 0.0))
	_add_mesh(group, _cone(5.5, 16.0), temple_mat, Vector3(0.0, 62.0, 0.0))
	# Collserola tower slender needle to the west
	var spire_mat := _mat(Color("#c4ccd4"))
	_add_mesh(group, _cyl(1.4, 1.8, 56.0), spire_mat, Vector3(-48.0, 54.0, 8.0))
	_add_mesh(group, _cyl(7.5, 5.0, 6.0), spire_mat, Vector3(-48.0, 58.0, 8.0))
	add_child(group)
	landmark_count += 1


func _add_sagrada_familia(origin: Vector3, sc: float) -> void:
	var group := Node3D.new()
	group.name = "SagradaFamilia"
	group.position = origin
	group.scale = Vector3.ONE * sc
	var stone := _mat(STONE_COLOR)
	# Nave body
	_add_mesh(group, _box(28.0, 24.0, 34.0), stone, Vector3(0.0, 12.0, 0.0))
	# Eight Nativity & Passion spires
	for off in SPIRE_OFFSETS:
		_add_mesh(group, _cone(2.6, 46.0), stone, off + Vector3(0.0, 35.0, 0.0))
	# Taller central Tower of Jesus
	_add_mesh(group, _cone(4.4, 68.0), stone, Vector3(0.0, 48.0, 0.0))
	add_child(group)
	landmark_count += 1


func _add_torre_glories(origin: Vector3, sc: float) -> void:
	var group := Node3D.new()
	group.name = "TorreGlories"
	group.position = origin
	group.scale = Vector3.ONE * sc
	var glass := _mat(GLORIES_COLOR, 0.35)
	_add_mesh(group, _cyl(10.5, 11.5, 42.0), glass, Vector3(0.0, 21.0, 0.0))
	_add_mesh(group, _sphere(10.5, 24.0), glass, Vector3(0.0, 42.0, 0.0))
	add_child(group)
	landmark_count += 1


func _add_montjuic_and_sea(origin: Vector3, sc: float) -> void:
	var group := Node3D.new()
	group.name = "MontjuicAndSea"
	group.position = origin
	group.scale = Vector3.ONE * sc
	# Montjuic hill and castle to the south-west
	_add_mesh(group, _sphere(74.0, 48.0), _mat(HILL_COLOR), Vector3(-115.0, 2.0, -15.0))
	_add_mesh(group, _box(24.0, 8.0, 18.0), _mat(STONE_COLOR), Vector3(-115.0, 28.0, -15.0))
	# Shimmering Mediterranean horizon sea band across the south
	var sea_mat := _mat(SEA_COLOR, 0.3)
	_add_mesh(group, _box(900.0, 1.0, 220.0), sea_mat, Vector3(0.0, -0.5, 110.0))
	add_child(group)
	landmark_count += 1


static func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


static func _mat(col: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


static func _box(w: float, h: float, d: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(w, h, d)
	return b


static func _sphere(r: float, h: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = 14
	s.rings = 8
	return s


static func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = 0.35
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 10
	return c


static func _cyl(rt: float, rb: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = 12
	return c
