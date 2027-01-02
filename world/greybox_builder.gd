class_name GreyboxBuilder
extends RefCounted
## Builds untextured geometry and colliders for a Layout: one mesh per
## solid, and a static collider for every solid whose record blocks bodies.
## Each built node carries the solid's id as meta `solid_id`, which the
## audit (LayoutAudit) and debug overlays read. Final art replaces the
## meshes; the colliders stay. Loose props (Layout.loose) become rigid
## bodies with meta `loose_id`, knocked about by the view's PropPushers.

const META := "solid_id"
const LOOSE_META := "loose_id"
const POLE_SIDES := 12
## Physics layers (bits). Static solids are on the default layer; loose
## props collide with them, each other and the pushers; nothing in the sim
## reads any of this.
const LAYER_STATIC := 1
const LAYER_LOOSE := 2
const LAYER_PUSHER := 4
const LOOSE_FRICTION := 0.8
## How far inside its walls a building hides what is behind it: as large as
## the walls, it could hide them and leave their balconies hanging in the air.
const OCCLUDER_INSET := Vector3(1.2, 0.0, 1.2)  # coord-ok: a size
const RIVER_LOW := 0.5  # m under the streets, water is a river between banks
const LOOSE_BOUNCE := 0.15
## Visibility ranges (backlog 30, docs/specs/gracia.md): buildings and ground
## stay visible for the overview; props cull by size across the barri.
const RANGE_LARGE := 140.0  # m (kiosk, fountain, tree, lamppost)
const LARGE_KINDS: Array[String] = [
	"kiosk",
	"fountain",
	"tree",
	"lamppost",
	"carousel",
	"balustrade",
	"fair_post",
	"rail_bank",
	"rail_deck",
	"dimoni",
	"lifeguard_tower",
	"pier_rail",
	"paling",
	"pool_deck",
	"dog_sign",
	"weave_pole",
	"agility_bar",
	"agility_table",
	"bridge_rail",
	"xiringuito",
	"lighthouse",
	"spice_stall",
	"clock_tower",
	"retaining_wall",
	"arcade_wall",
	"hall_column",
	"hall_front",
	"stone_bridge",
	"leaning_column",
	"viaduct_beam",
	"stone_cross",
	"beached_boat",
	"temple_column",
	"mosaic_bench",
	"hedge",
	"border",
	"water_jets",
	"cascade",
	"giant_column",
	"cable_stop",
	"mural_wall",
	"oil_tank",
	"lattice_mast",
	"iron_rail",
	"roman_wall",
	"sea_cliff",
	"arena_wall",
	"gothic_pier",
	"casteller_bronze",
	"admiral",
	"big_cat",
	"market_pole",
	"chair_tower",
	"mill_chimney"
]
const TOWERS_OVER := 15.0  # m, half its height: seen from anywhere
const SIGHTS: Array[String] = [
	"star_cubes",
	"lighthouse",
	"golden_fish",
	"sail_boat",
	"wave_vault",
	"arcade_wall",
	"stone_cross",
	"mosaic_bench"
]  # these too
const RANGE_SMALL := 75.0  # m (bench, bin, bollard, terrace, flower bed)
const RANGE_LOOSE := 45.0  # m (cups, bottles, boxes, cones)
const RANGE_MARGIN := 10.0  # m fade/hysteresis band


static func build(layout: Layout) -> Node3D:
	var root := Node3D.new()
	root.name = "Greybox"
	var style := load_style(layout)
	var materials: Dictionary[String, Material] = {}
	var sculpted: Dictionary[String, Mesh] = {}
	for s in layout.solids:
		if s.piece_of != "":  # what it is a piece of is drawn whole
			root.add_child(_unseen(s))
	for s in layout.drawn():
		var mat := BarcelonaDressing.material_for(materials, s, style)
		var node := Node3D.new()
		node.name = s.id.validate_node_name()
		node.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center)
		node.set_meta(META, s.id)
		if s.kind.id == PilonaSim.KIND:
			node.add_to_group(PilonaSim.KIND)  # PilonaView moves it
		var mesh := MeshInstance3D.new()
		var shaped := _sculpted(s, layout, style, materials, sculpted)
		if shaped != null:
			mesh.mesh = shaped
		else:
			var houses := s.kind.id == "building" and style.houses != null
			mesh.mesh = HouseMesh.build(s, style) if houses else _shared(s, sculpted)
			mesh.material_override = mat
			mesh.transform = _shape_offset(s)
			if mat is ShaderMaterial and s.kind.id == "road":
				# the road shader lays its marks in the box's own space
				mesh.set_instance_shader_parameter("half_size", s.half)
		mesh.set_meta(META, s.id)
		mesh.visible = s.kind.id not in SceneThings.UNDRAWN
		_apply_visibility(mesh, visibility_range_of(s))
		if s.kind.id == "ground" and GroundMesh.is_step(s.id):  # its walls cast enough
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mesh)
		BarcelonaDressing.dress_solid(node, s, materials, style, sculpted)
		if s.kind.id == "building":
			var occ := OccluderInstance3D.new()
			var box_occ := BoxOccluder3D.new()
			box_occ.size = s.half * 2.0 - OCCLUDER_INSET
			if s.bend != null:
				var most := s.bend.most()
				box_occ.size -= Vector3(most.x, 0.0, most.y) * 2.0
			if style.houses != null:  # no higher than its lowest house
				var top := minf(LandmarkBuildings.hides_to(s), style.houses.lowest(s, style))
				box_occ.size.y = top - s.bottom()
				occ.position.y = (top - s.top()) * 0.5
			occ.occluder = box_occ
			node.add_child(occ)
		if s.kind.is_solid() and s.bend == null:
			node.add_child(_body(s, s.id))
		root.add_child(node)
	if style.coast:
		var over := Coast.land(layout).intersection(built_over(layout))
		BarcelonaDressing.add_diorama_plinth(root, layout, over)
		Coast.add(root, layout)
	elif not (style.hilltop or style.woods):  # slopes instead (view/hilltop.gd, view/woods.gd)
		BarcelonaDressing.add_diorama_plinth(root, layout, built_over(layout), _river_depth(layout))
	FairFurniture.add_marquee(root, layout)
	FacadeDetails.add(root, layout, style)
	BeachDressing.add(root, layout, style.coast)
	WildWeeds.add(root, layout, style)
	GroundBits.add(root, layout, style)
	HouseFloors.add(root, layout)
	Catenary.add(root, layout)
	TarracoArena.add(root, layout)
	if style.woods:
		ForestTrails.add(root, layout)
	var physics := PhysicsMaterial.new()
	physics.friction = LOOSE_FRICTION
	physics.bounce = LOOSE_BOUNCE
	for s in layout.loose:
		var drawn := PlazaFurniture.loose_mesh(s, materials, sculpted)
		root.add_child(_loose(s, BarcelonaDressing.material_for(materials, s), physics, drawn))
	return root


## The body of a piece of something that is drawn whole.
static func _unseen(s: Solid) -> Node3D:
	var node := Node3D.new()
	node.name = s.id.validate_node_name()
	node.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center)
	if s.kind.is_solid():
		node.add_child(_body(s, s.piece_of))
	return node


static func _body(s: Solid, id: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.set_meta(META, id)
	var col := CollisionShape3D.new()
	col.shape = _collider(s)
	col.transform = _shape_offset(s)
	body.add_child(col)
	return body


## How far under the streets a river's surface lies, with its bed's worth more
## (docs/specs/santa-coloma.md); 0 where all the water is level with the land.
## The ground under a solid (x and z), turned as it stands.
static func footprint(s: Solid) -> Rect2:
	var c := absf(s.cos_yaw)
	var t := absf(s.sin_yaw)
	var half := Vector2(s.half.x * c + s.half.z * t, s.half.x * t + s.half.z * c)
	return Rect2(Vector2(s.center.x, s.center.z) - half, half * 2.0)


## The ground a barri really takes up: its bounds leave a margin round it.
static func built_over(layout: Layout) -> Rect2:
	var out := Rect2()
	for s in layout.solids:
		var one := footprint(s)
		out = one if not out.has_area() else out.merge(one)
	return out.intersection(layout.world_bounds)


static func _river_depth(layout: Layout) -> float:
	var low := layout.ground_y - RIVER_LOW
	for s in layout.solids:
		if s.kind.shape == KindRecord.Shape.GROUND:
			low = minf(low, s.top())
	return layout.ground_y - low if low < layout.ground_y - RIVER_LOW else 0.0


## The one mesh of a solid with a sculpted drawing, in its node's frame;
## null when the kind is drawn as its plain shape.
static func _sculpted(
	s: Solid,
	layout: Layout,
	style: BarriStyle,
	materials: Dictionary[String, Material],
	meshes: Dictionary[String, Mesh]
) -> Mesh:
	if s.kind.id in ["ground", "deck"]:
		return GroundMesh.mesh_for(s, layout, style, materials, meshes)
	if s.kind.id == "building":
		return LandmarkBuildings.mesh_for(s, materials)
	if s.kind.id == "fountain":
		return BarcelonaLandmarks.fountain_basin(s, materials)
	if s.kind.id == "garland" and s.id.begins_with(BeachDressing.VOLLEY):
		return BeachDressing.net(s, materials)
	if s.kind.id == "tree":
		if BarriTrees.kind_of(s, style) == "palm":
			return BarriTrees.palm_trunk(s, materials, meshes)
		return null
	var fair := FairFurniture.mesh_for(s, materials, meshes)
	if fair != null:
		return fair
	var coast := CoastFurniture.mesh_for(s, materials, meshes)
	if coast != null:
		return coast
	var hill := HillFurniture.mesh_for(s, materials, meshes)
	if hill != null:
		return hill
	var upper := GuellUpper.mesh_for(s, materials, meshes)
	if upper != null:
		return upper
	var port := PortTown.mesh_for(s, materials, meshes)
	if port != null:
		return port
	var car := CarMesh.mesh_for(s, materials, meshes)
	if car != null:
		return car
	var rambla := RamblaTown.mesh_for(s, materials, meshes)
	if rambla != null:
		return rambla
	var span := GoticTown.mesh_for(s, materials, meshes)
	if span != null:
		return span
	var guell := GuellFurniture.mesh_for(s, materials, meshes)
	if guell != null:
		return guell
	var garden := GardenFurniture.mesh_for(s, materials, meshes)
	if garden != null:
		return garden
	var flyer := KiteFlyer.mesh_for(s, materials, meshes)
	if flyer != null:
		return flyer
	var scene := SceneThings.mesh_for(s, materials, meshes)
	if scene != null:
		return scene
	var forest := ForestFurniture.mesh_for(s, materials, meshes)
	if forest != null:
		return forest
	var lost := LostThings.mesh_for(s, materials, meshes)
	if lost != null:
		return lost
	var works := WorksFurniture.mesh_for(s, materials, meshes)
	if works != null:
		return works
	var cat := BigCat.mesh_for(s, materials, meshes)
	if cat != null:
		return cat
	var hotel := RoundHotel.mesh_for(s, materials, meshes)
	if hotel != null:
		return hotel
	var shore := SeafrontTown.mesh_for(s, materials, meshes)
	if shore != null:
		return shore
	var side := PontPetroli.mesh_for(s, materials, meshes)
	if side != null:
		return side
	var quay := PortBadalona.mesh_for(s, materials, meshes)
	if quay != null:
		return quay
	var paseo := RamblaFurniture.mesh_for(s, materials, meshes)
	if paseo != null:
		return paseo
	var square := TownSquares.mesh_for(s, materials, meshes)
	if square != null:
		return square
	var dogs := DogBeach.mesh_for(s, materials, meshes)
	if dogs != null:
		return dogs
	var pools := PoolClub.mesh_for(s, materials, meshes)
	if pools != null:
		return pools
	var market := MarketFurniture.mesh_for(s, materials, meshes)
	if market != null:
		return market
	var goods := HawkerGoods.mesh_for(s, materials, meshes)
	if goods != null:
		return goods
	var life := StreetLife.mesh_for(s, materials, meshes)
	if life != null:
		return life
	var roman := TarracoFurniture.mesh_for(s, materials, meshes)
	if roman != null:
		return roman
	var street := StreetFurniture.mesh_for(s, style, materials, meshes)
	if street != null:
		return street
	return PlazaFurniture.mesh_for(s, style, materials, meshes, PlazaFurniture.facing(layout, s))


## A loose prop as a rigid body, asleep until something touches it.
static func _loose(
	s: Solid, mat: Material, physics: PhysicsMaterial, drawn: Mesh = null
) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.name = s.id.validate_node_name()
	body.transform = Transform3D(Basis(Vector3.UP, s.yaw), s.center)
	body.set_meta(LOOSE_META, s.id)
	body.mass = s.kind.mass
	body.physics_material_override = physics
	body.collision_layer = LAYER_LOOSE
	body.collision_mask = LAYER_STATIC | LAYER_LOOSE | LAYER_PUSHER
	body.sleeping = true
	var mesh := MeshInstance3D.new()
	mesh.mesh = drawn
	if drawn == null:
		mesh.mesh = _mesh(s)
		mesh.material_override = mat
	mesh.set_meta(LOOSE_META, s.id)
	_apply_visibility(mesh, RANGE_LOOSE)
	if WebPerf.is_web() or WebPerf.is_phone():
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mesh)
	var col := CollisionShape3D.new()
	col.shape = _collider(s)
	body.add_child(col)
	return body


## The layout's style; a broken style file is reported and drawn as Gràcia.
static func load_style(layout: Layout) -> BarriStyle:
	var r := DataReader.new()
	var style := BarriStyle.load_id(layout.style, r)
	for e in r.errors:
		push_error(e)
	if not r.errors.is_empty():
		style = BarriStyle.new()
	style.season = layout.season
	return style


static func visibility_range_of(s: Solid) -> float:
	if s.kind.shape == KindRecord.Shape.GROUND or s.kind.id == "building":
		return 0.0
	if s.half.y > TOWERS_OVER or s.kind.id in SIGHTS:
		return 0.0
	if s.kind.id in LARGE_KINDS:
		return RANGE_LARGE
	return RANGE_SMALL


static func _apply_visibility(mesh: MeshInstance3D, end_dist: float) -> void:
	if end_dist <= 0.0:
		return
	var scale := WebPerf.prop_range_scale(WebPerf.is_web(), WebPerf.is_phone())
	mesh.visibility_range_end = end_dist * scale
	mesh.visibility_range_end_margin = RANGE_MARGIN * scale
	mesh.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func _material(
	materials: Dictionary[String, StandardMaterial3D], s: Solid
) -> StandardMaterial3D:
	if not materials.has(s.kind.id):
		var m := StandardMaterial3D.new()
		m.albedo_color = s.kind.color
		m.roughness = 0.9
		materials[s.kind.id] = m
	return materials[s.kind.id]


## Cylinders are built along +y; a bar lies along local x.
static func _shape_offset(s: Solid) -> Transform3D:
	if s.kind.shape == KindRecord.Shape.BAR:
		return Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.ZERO)
	return Transform3D.IDENTITY


## Plain shapes of one size share a mesh, so a wood's trunks draw together.
static func _shared(s: Solid, meshes: Dictionary[String, Mesh]) -> Mesh:
	var size := Vector3(s.kind.draw_radius, s.radius(), _length(s))
	if not s.kind.shape in [KindRecord.Shape.POLE, KindRecord.Shape.BAR]:
		size = s.half
	var key := "plain %d %s" % [s.kind.shape, size.snappedf(0.001)]
	if not meshes.has(key):
		meshes[key] = _mesh(s)
	return meshes[key]


static func _mesh(s: Solid) -> Mesh:
	match s.kind.shape:
		KindRecord.Shape.POLE, KindRecord.Shape.BAR:
			var c := CylinderMesh.new()
			var drawn := s.kind.draw_radius if s.kind.draw_radius > 0.0 else s.radius()
			c.top_radius = drawn
			c.bottom_radius = drawn
			c.height = _length(s)
			c.radial_segments = POLE_SIDES
			return c
		_:
			var b := BoxMesh.new()
			b.size = s.half * 2.0
			return b


static func _collider(s: Solid) -> Shape3D:
	match s.kind.shape:
		KindRecord.Shape.POLE, KindRecord.Shape.BAR:
			var c := CylinderShape3D.new()
			c.radius = s.radius()
			c.height = _length(s)
			return c
		_:
			var b := BoxShape3D.new()
			b.size = s.half * 2.0
			return b


## A cylinder's length: a pole's height, a bar's span.
static func _length(s: Solid) -> float:
	if s.kind.shape == KindRecord.Shape.BAR:
		return s.half.x * 2.0
	return s.half.y * 2.0
