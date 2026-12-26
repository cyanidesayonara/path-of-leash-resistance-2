class_name SkylineLandmarks
extends Node3D
## Distant Barcelona skyline landmarks (docs/WORLD_MAP.md Principle 5;
## backlog 49, decision 27): Tibidabo and Collserola to the north-west,
## the Sagrada Família and Torre Glories to the east, Montjuïc and the sea
## to the south. Painted backdrops, not stacked primitives: each is one
## mesh of silhouettes and lathes (SkylineShapes) in a hazy, unshaded
## material (skyline_backdrop.gdshader) lit by the scene's sun, turned to
## face the barri, placed outside world_bounds, casting no shadow.

const SHADER := preload("res://view/shaders/skyline_backdrop.gdshader")
const SEA_COLOR := Color("#4f8ea8")
const SANDSTONE := Color("#d6c09a")
const TEMPLE_STONE := Color("#e2d6c2")
const CASTLE_STONE := Color("#cdb48c")
const WOODS := Color("#5f7a55")
const SPIRE_TOPS := Color("#c48d4e")
const CRANE := Color("#c99a3c")
const WHEEL := Color("#b0503f")
const GLORIES := Color("#7182a6")
const CHIMNEYS := Color("#b9b2a4")
const CHIMNEY_TIPS := Color("#b3463c")
const GLORIES_RED := Color("#a65446")
const NIGHT_SUN := Color("#4a568c")
const NIGHT_SHADE := Color("#20264a")
## The light they are painted in, by day and at golden hour (LightPreset).
const DAY_SHADE := Color("#9aa6bd")
const GOLDEN_SHADE := Color("#6c78a6")
## Their foot sits this far under the ground, below any street.
const SINK := 2.0
## The sea lies this far beyond Montjuïc, away from the city (m).
const SEA_BEYOND := 110.0
## Seen from Tibidabo's top: the church next door, the rest in the city below.
const CHURCH_SCALE := 0.8
const CHURCH_X := 20.0  # m east of the middle, over the gap in the halls
const CHURCH_BEYOND := 26.0  # m north of the bounds
const FAR_SCALE := 0.6
## From Collserola: the church, east of the middle and north of the bounds (m).
const RIDGE := Vector2(26.0, 104.0)
const RIDGE_SCALE := 0.62

var landmark_count := 0
## Parts that would not triangulate and were left out (a test keeps it 0).
var dropped_parts := 0
var _materials: Array[ShaderMaterial] = []


func bind(layout: Layout) -> void:
	if GreyboxBuilder.load_style(layout).hilltop:
		_from_the_hill(layout)
		set_light(0.0, Vector3(-0.5, 0.7, 0.3))
		return
	if GreyboxBuilder.load_style(layout).woods:
		_from_the_valley(layout)
		set_light(0.0, Vector3(-0.5, 0.7, 0.3))
		return
	if GreyboxBuilder.load_style(layout).excursion:
		var box := layout.world_bounds
		var foot := layout.ground_y - SINK
		var middle := Vector3(box.get_center().x, foot, box.get_center().y)
		var back := Vector3(middle.x - 60.0, foot, box.position.y - 150.0)
		_place("Hills", _hills(), back, 1.0, middle)
		set_light(0.0, Vector3(-0.5, 0.7, 0.3))
		return
	if GreyboxBuilder.load_style(layout).coast:
		_down_the_coast(layout)
		set_light(0.0, Vector3(-0.5, 0.7, 0.3))
		return
	var b := layout.world_bounds
	var y := layout.ground_y - SINK
	var cx := b.position.x + b.size.x * 0.5
	var span := maxf(b.size.x, b.size.y)
	var sc := clampf(span / 260.0, 0.34, 1.0)
	var pad := clampf(span * 0.42, 26.0, 150.0)
	var center := Vector3(cx, y, b.position.y + b.size.y * 0.5)
	_place("Tibidabo", _tibidabo(), Vector3(cx - pad * 0.32, y, b.position.y - pad), sc, center)
	if layout.solid(Basilica.CROSSING) == null:  # not twice, where it stands
		var east := Vector3(b.end.x + pad * 0.85, y, b.position.y - pad * 0.35)
		var tall := sc
		if layout.solid(RavalTown.MUSEUM) != null:  # over white walls it would loom
			east += Vector3(150.0, 0.0, -210.0)
			tall = 0.55
		_place("SagradaFamilia", _sagrada_familia(), east, tall, center)
	_place(
		"TorreGlories",
		_torre_glories(),
		Vector3(b.end.x + pad * 1.15, y, b.position.y + b.size.y * 0.35),
		sc,
		center
	)
	var montjuic := _place(
		"MontjuicAndSea", _montjuic(), Vector3(cx, y, b.end.y + pad * 1.1), sc, center
	)
	montjuic.add_child(_sea())
	set_light(0.0, Vector3(-0.5, 0.7, 0.3))


## From a mountaintop (docs/specs/tibidabo.md) the church and the needle are
## next door, and the rest stands small in the city below, by the sea.
func _from_the_hill(layout: Layout) -> void:
	var hill := Hilltop.new()
	hill.name = "Hilltop"
	add_child(hill)
	var b := layout.world_bounds
	var cx := b.get_center().x
	hill.bind(layout, Vector2(cx + CHURCH_X, b.position.y - CHURCH_BEYOND))
	_materials.append_array(hill.materials)
	var center := Vector3(cx, 0.0, b.get_center().y)
	var foot := layout.ground_y - (_tibidabo_crest(0.0) - 2.0) * CHURCH_SCALE
	var church := Vector3(cx + CHURCH_X, foot, b.position.y - CHURCH_BEYOND)
	_place("Tibidabo", _tibidabo(false), church, CHURCH_SCALE, Vector3(church.x, foot, center.z))
	var low := layout.ground_y - Hilltop.CITY_DEPTH
	var south := b.end.y
	var temple := Vector3(cx + 210.0, low, south + 560.0)
	_place("SagradaFamilia", _sagrada_familia(), temple, FAR_SCALE, center)
	var tower := Vector3(cx + 400.0, low, south + 800.0)
	_place("TorreGlories", _torre_glories(), tower, FAR_SCALE, center)
	var castle := Vector3(cx - 620.0, low, south + 1080.0)
	_place("MontjuicAndSea", _montjuic(), castle, 1.0, center)


## From the valley behind it (docs/specs/collserola.md) the church stands on
## the ridge, over the trees.
func _from_the_valley(layout: Layout) -> void:
	var hills := Woods.new()
	hills.name = "Woods"
	add_child(hills)
	hills.bind(layout)
	var b := layout.world_bounds
	var center := Vector3(b.get_center().x, 0.0, b.get_center().y)
	var ridge := Vector3(center.x + RIDGE.x, 0.0, b.position.y - RIDGE.y)
	ridge.y = hills.height(Vector2(ridge.x, ridge.z)) - _tibidabo_crest(0.0) * RIDGE_SCALE
	_place("Tibidabo", _tibidabo(false), ridge, RIDGE_SCALE, Vector3(ridge.x, ridge.y, center.z))


## From Badalona's beach (docs/specs/badalona.md) the city is down the coast to
## the south-west: the Three Chimneys near, the tower and the temple behind
## them, Montjuïc out over the water; the hills stand inland.
func _down_the_coast(layout: Layout) -> void:
	var b := layout.world_bounds
	var y := layout.ground_y - SINK
	var mid := b.get_center()
	var center := Vector3(mid.x, y, mid.y)
	var shore := Coast.land(layout).end.y
	_place("Tibidabo", _tibidabo(), Vector3(mid.x - 190.0, y, b.position.y - 190.0), 0.75, center)
	var west := b.position.x
	if not layout.solids.any(func(o: Solid) -> bool: return o.kind.id == PowerStation.SILO):
		_place(
			"ThreeChimneys", _three_chimneys(), Vector3(west - 300.0, y, shore - 10.0), 0.4, center
		)
	_place("TorreGlories", _torre_glories(), Vector3(west - 420.0, y, shore - 90.0), 0.55, center)
	_place(
		"SagradaFamilia", _sagrada_familia(), Vector3(west - 400.0, y, shore - 200.0), 0.55, center
	)
	_place("MontjuicAndSea", _montjuic(), Vector3(west - 480.0, y, shore + 90.0), 0.7, center)


## The old power station at Sant Adrià (docs/specs/sant-adria.md): three round
## concrete silos with square heads jutting out, a flared chimney on each and
## the long hall before them.
func _three_chimneys() -> MeshInstance3D:
	var s := SkylineShapes.new(200.0)
	var hall := PackedVector2Array(
		[Vector2(-92, 0), Vector2(-92, 30), Vector2(92, 30), Vector2(92, 0)]
	)
	s.extrude(hall, 24.0, 40.0, _tag(0.5, SkylineShapes.Pattern.OPENINGS))
	var silo := PackedVector2Array([Vector2(22, 0), Vector2(22, 88), Vector2(0, 89)])
	var shaft := PackedVector2Array(
		[Vector2(12, 88), Vector2(8, 116), Vector2(6, 178), Vector2(3.6, 179), Vector2(3.6, 196)]
	)
	var tip := PackedVector2Array([Vector2(4, 192), Vector2(4, 199), Vector2(0, 200)])
	for x: float in [-72.0, 0.0, 72.0]:
		s.lathe(silo, Vector3(x, 0.0, 0.0), _tag(0.55, SkylineShapes.Pattern.COURSES))
		s.lathe(shaft, Vector3(x, 0.0, 0.0), _tag(0.62, SkylineShapes.Pattern.COURSES))
		s.lathe(
			tip,
			Vector3(x, 0.0, 0.0),
			_tag(0.6, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT)
		)
		var heads := PackedVector2Array(
			[
				Vector2(x - 30.0, 58),
				Vector2(x - 30.0, 84),
				Vector2(x + 30.0, 84),
				Vector2(x + 30.0, 58)
			]
		)
		s.extrude(heads, 20.0, 0.0, _tag(0.5, SkylineShapes.Pattern.NONE))
	return _instance(s, [CHIMNEYS, CHIMNEY_TIPS, CHIMNEYS], 0.3)


## Paints every landmark for a day (0) to golden-hour (1) blend, with the
## sun standing towards `to_sun`.
func set_light(t: float, to_sun: Vector3, night := false) -> void:
	var u := clampf(t, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	for m in _materials:
		m.set_shader_parameter("to_sun", to_sun)
		m.set_shader_parameter(
			"haze_color", LightPreset.DAY_SKY_HORIZON.lerp(LightPreset.GOLDEN_SKY_HORIZON, e)
		)
		m.set_shader_parameter("sun_color", Color.WHITE.lerp(LightPreset.GOLDEN_SUN_COLOR, e))
		m.set_shader_parameter("shade_color", DAY_SHADE.lerp(GOLDEN_SHADE, e))
		m.set_shader_parameter("night", 1.0 if night else 0.0)
		if night:
			m.set_shader_parameter("haze_color", NightLight.SKY_HORIZON)
			m.set_shader_parameter("sun_color", NIGHT_SUN)
			m.set_shader_parameter("shade_color", NIGHT_SHADE)


func _place(
	label: String, part: MeshInstance3D, origin: Vector3, sc: float, center: Vector3
) -> Node3D:
	var group := Node3D.new()
	group.name = label
	group.position = origin
	group.scale = Vector3.ONE * sc
	var to_city := center - origin
	group.rotation.y = atan2(to_city.x, to_city.z)
	group.add_child(part)
	add_child(group)
	Readable.mark(group, "landmark", label)
	landmark_count += 1
	return group


func _instance(shapes: SkylineShapes, colors: Array[Color], aerial: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("base_color", colors[0])
	m.set_shader_parameter("accent_color", colors[1])
	m.set_shader_parameter("accent2_color", colors[2])
	m.set_shader_parameter("aerial", aerial)
	_materials.append(m)
	dropped_parts += shapes.dropped
	var mi := MeshInstance3D.new()
	mi.mesh = shapes.mesh()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## The basilica from the side: the nave, the Nativity spires (older, darker
## stone) and the Passion spires (newer, paler) in front, the Evangelists
## and the Tower of Jesus behind, and a tower crane, as there always is.
func _sagrada_familia() -> MeshInstance3D:
	var s := SkylineShapes.new(108.0)
	var nave := PackedVector2Array(
		[
			Vector2(-55, 0),
			Vector2(55, 0),
			Vector2(55, 22),
			Vector2(46, 27),
			Vector2(40, 22),
			Vector2(30, 31),
			Vector2(-30, 31),
			Vector2(-40, 22),
			Vector2(-46, 27),
			Vector2(-55, 22)
		]
	)
	s.extrude(nave, 34.0, 0.0, _tag(0.45, SkylineShapes.Pattern.COURSES))
	var behind := _tag(0.68, SkylineShapes.Pattern.OPENINGS, SkylineShapes.Paint.BASE, 0.04)
	var crowns := _tag(0.55, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT2, 0.04)
	for x: float in [-13.0, 13.0]:
		s.lathe(SkylineShapes.spire(5.0, 60.0), Vector3(x, 24.0, -6.0), behind)
		s.lathe(_bulb(2.2), Vector3(x, 81.0, -6.0), crowns)
	s.lathe(SkylineShapes.spire(7.5, 78.0), Vector3(0.0, 24.0, -6.0), behind)
	var cross := _tag(0.95, SkylineShapes.Pattern.NONE)
	s.bar(Vector2(0, 100), Vector2(0, 108), 1.1, 1.1, -6.0, cross)
	s.bar(Vector2(-3.0, 105), Vector2(3.0, 105), 1.1, 1.1, -6.0, cross)
	var heights: Array[float] = [52.0, 58.0, 58.0, 52.0]
	var old_stone := _tag(0.38, SkylineShapes.Pattern.OPENINGS)
	var new_stone := _tag(0.62, SkylineShapes.Pattern.OPENINGS)
	var top := _tag(0.6, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT2)
	for i in 4:
		var nativity := Vector3(-38.0 + 9.0 * i, 24.0, 10.0)
		var passion := Vector3(11.0 + 9.0 * i, 24.0, 10.0)
		s.lathe(SkylineShapes.spire(3.6, heights[i]), nativity, old_stone)
		s.lathe(SkylineShapes.spire(3.6, heights[i] + 2.0), passion, new_stone)
		s.lathe(_bulb(1.4), nativity + Vector3.UP * (heights[i] - 4.0), top)
		s.lathe(_bulb(1.4), passion + Vector3.UP * (heights[i] - 2.0), top)
	_crane(s, 56.0, 98.0)
	return _instance(s, [SANDSTONE, CRANE, SPIRE_TOPS], 0.22)


## A tower crane at `x`, its jib at `jib_y`, reaching back over the towers.
func _crane(s: SkylineShapes, x: float, jib_y: float) -> void:
	var t := _tag(0.42, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT)
	var thin := _tag(0.35, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT)
	s.bar(Vector2(x, 0), Vector2(x, jib_y + 6.0), 2.2, 2.2, 14.0, t)
	s.bar(Vector2(x - 46.0, jib_y), Vector2(x + 12.0, jib_y), 1.4, 1.4, 14.0, t)
	s.bar(Vector2(x + 8.0, jib_y - 2.0), Vector2(x + 13.0, jib_y - 2.0), 3.0, 2.0, 14.0, thin)
	s.bar(Vector2(x, jib_y + 6.0), Vector2(x - 30.0, jib_y), 0.35, 0.35, 14.0, thin)
	s.bar(Vector2(x, jib_y + 6.0), Vector2(x + 12.0, jib_y), 0.35, 0.35, 14.0, thin)
	s.bar(Vector2(x - 34.0, jib_y), Vector2(x - 34.0, jib_y - 22.0), 0.25, 0.25, 14.0, thin)


## Collserola's two ridges, the Sagrat Cor on the summit with Christ on its
## tower, the Torre de Collserola's needle and the amusement park's wheel.
## `from_afar` off, it is next door on a mountain that is there already: no
## ridges, and the statue in its green bronze.
func _tibidabo(from_afar := true) -> MeshInstance3D:
	var s := SkylineShapes.new(136.0)
	var woods := SkylineShapes.Pattern.WOODS
	var far := PackedVector2Array()
	var near := PackedVector2Array()
	for i in 41:
		var x := -320.0 + 16.0 * i
		var crest := 50.0 + 10.0 * sin(x / 70.0) + 6.0 * sin(x / 23.0 + 1.0)
		far.append(Vector2(x, maxf(0.5, crest * _ends(x, 320.0))))
	for i in 33:
		var x := -256.0 + 16.0 * i
		near.append(Vector2(x, maxf(0.5, _tibidabo_crest(x) * _ends(x, 256.0))))
	if from_afar:
		s.ridge(far, 20.0, -45.0, _tag(0.55, woods, SkylineShapes.Paint.ACCENT, 0.14))
		s.ridge(near, 24.0, 0.0, _tag(0.42, woods, SkylineShapes.Paint.ACCENT))
	var y := _tibidabo_crest(0.0) - 2.0
	s.extrude(_rect(-15, y, 15, y + 10), 20.0, 4.0, _tag(0.6, SkylineShapes.Pattern.WINDOWS))
	var church := PackedVector2Array(
		[
			Vector2(-10, y + 10),
			Vector2(10, y + 10),
			Vector2(10, y + 22),
			Vector2(6, y + 26),
			Vector2(-6, y + 26),
			Vector2(-10, y + 22)
		]
	)
	s.extrude(church, 14.0, 4.0, _tag(0.72, SkylineShapes.Pattern.COURSES))
	var plain := _tag(0.7, SkylineShapes.Pattern.NONE)
	for x: float in [-9.0, 9.0]:
		s.lathe(SkylineShapes.spire(1.0, 10.0), Vector3(x, y + 22.0, 4.0), plain)
	var tower := PackedVector2Array(
		[Vector2(3.4, 0), Vector2(3.2, 12), Vector2(2.4, 14), Vector2(2.4, 18), Vector2(0.6, 21)]
	)
	s.lathe(tower, Vector3(0.0, y + 24.0, 4.0), _tag(0.76, SkylineShapes.Pattern.OPENINGS))
	if from_afar:
		var christ := _tag(0.6, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT2)
		s.bar(Vector2(0, y + 44.5), Vector2(0, y + 52), 1.3, 1.3, 4.0, christ)
		s.bar(Vector2(-3.2, y + 50), Vector2(3.2, y + 50), 0.8, 0.8, 4.0, christ)
	else:
		_statue(s, Vector3(0.0, y + 44.5, 4.0))
	var tx := -80.0
	var grey := _tag(0.5, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.BASE, 0.18)
	s.lathe(_needle(), Vector3(tx, _tibidabo_crest(tx) - 2.0, -6.0), grey)
	var wheel := _tag(0.55, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT2, 0.05)
	var hub := Vector2(30.0, _tibidabo_crest(30.0) + 9.0)
	s.ring(hub, 7.0, 0.7, 18, 1.2, 10.0, wheel)
	for k in 6:
		var d := Vector2.from_angle(PI * k / 6.0) * 7.0
		s.bar(hub - d, hub + d, 0.3, 0.6, 10.0, wheel)
	s.bar(hub, hub + Vector2(-4.5, -10.0), 0.6, 1.0, 10.0, wheel)
	s.bar(hub, hub + Vector2(4.5, -10.0), 0.6, 1.0, 10.0, wheel)
	return _instance(s, [TEMPLE_STONE, WOODS, WHEEL], 0.38 if from_afar else 0.12)


## The figure on the church's tower, in green bronze: a robe, a head and two
## arms held out and a little up.
func _statue(s: SkylineShapes, at: Vector3) -> void:
	var bronze := _tag(0.5, SkylineShapes.Pattern.NONE, SkylineShapes.Paint.ACCENT)
	var robe := PackedVector2Array(
		[Vector2(1.2, 0), Vector2(0.95, 2.6), Vector2(1.05, 4.9), Vector2(0.4, 5.7)]
	)
	s.lathe(robe, at, bronze)
	s.lathe(_bulb(0.55), at + Vector3.UP * 6.3, bronze)
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector2(at.x + side * 0.5, at.y + 4.9)
		s.bar(shoulder, shoulder + Vector2(side * 2.6, 0.9), 0.65, 0.65, at.z, bronze)


## A ridge sinks into the haze at its ends instead of stopping in a cliff.
static func _ends(x: float, half: float) -> float:
	return smoothstep(half, half - 70.0, absf(x))


## The Garraf behind Sitges: three low ridges of scrub and pale rock.
func _hills() -> MeshInstance3D:
	var s := SkylineShapes.new(90.0)
	for k in 3:
		var line := PackedVector2Array()
		for i in 53:
			var x := -416.0 + 16.0 * i
			var crest := 58.0 - 14.0 * k + 13.0 * sin(x / 88.0 + k * 1.9) + 5.0 * sin(x / 27.0 + k)
			line.append(Vector2(x, maxf(0.5, crest * _ends(x, 416.0))))
		var tone := _tag(
			0.6 - 0.08 * k, SkylineShapes.Pattern.WOODS, SkylineShapes.Paint.ACCENT, 0.2 - 0.08 * k
		)
		s.ridge(line, 20.0, -60.0 + 34.0 * k, tone)
	return _instance(s, [TEMPLE_STONE, WOODS.lerp(CASTLE_STONE, 0.3), SANDSTONE], 0.35)


func _tibidabo_crest(x: float) -> float:
	return maxf(18.0, 64.0 - pow(x / 95.0, 2.0) * 30.0 + 4.0 * sin(x / 17.0))


## Montjuïc from the city: a long slope up from the west, the castle's
## star-fort walls and keep on the summit, the cliff dropping to the port,
## the Palau Nacional's dome on the slope and Calatrava's leaning
## telecommunications needle with its ring.
func _montjuic() -> MeshInstance3D:
	var s := SkylineShapes.new(96.0)
	var hill := PackedVector2Array()
	for i in 27:
		var x := -250.0 + 8.0 * i
		hill.append(Vector2(x, _montjuic_crest(x)))
	s.ridge(hill, 40.0, -10.0, _tag(0.45, SkylineShapes.Pattern.WOODS, SkylineShapes.Paint.ACCENT))
	var top := _montjuic_crest(-115.0) - 1.0
	var walls := PackedVector2Array(
		[
			Vector2(-143, top),
			Vector2(-99, top),
			Vector2(-104, top + 7),
			Vector2(-109, top + 5),
			Vector2(-133, top + 5),
			Vector2(-138, top + 7)
		]
	)
	var courses := SkylineShapes.Pattern.COURSES
	var windows := SkylineShapes.Pattern.WINDOWS
	s.extrude(walls, 30.0, 4.0, _tag(0.52, courses))
	s.extrude(_rect(-124, top + 4, -112, top + 12), 12.0, 2.0, _tag(0.6, windows))
	s.extrude(_rect(-120, top + 12, -116, top + 17), 4.0, 2.0, _tag(0.64, courses))
	var py := _montjuic_crest(-185.0) - 1.0
	s.extrude(_rect(-205, py, -165, py + 9), 16.0, 14.0, _tag(0.62, windows))
	var plain := _tag(0.7, SkylineShapes.Pattern.NONE)
	s.lathe(_dome(5.5), Vector3(-185.0, py + 9.0, 14.0), plain)
	for x: float in [-202.0, -168.0]:
		s.lathe(SkylineShapes.spire(1.4, 9.0), Vector3(x, py + 9.0, 14.0), plain)
	var white := _tag(0.95, SkylineShapes.Pattern.NONE)
	var foot := Vector2(-88.0, _montjuic_crest(-88.0) - 1.0)
	var tip := foot + Vector2(12.0, 52.0)
	var shaft := PackedVector2Array(
		[foot - Vector2(1.6, 0), foot + Vector2(1.6, 0), tip + Vector2(0.3, 0), tip]
	)
	s.extrude(shaft, 1.6, 8.0, white)
	s.ring(foot.lerp(tip, 0.55), 5.5, 0.7, 16, 0.8, 8.0, white)
	var mi := _instance(s, [CASTLE_STONE, WOODS, SANDSTONE], 0.3)
	# Drawn with the cliff to the east; seen from the city, looking south,
	# Montjuïc stands to the right (west) and the port to the left.
	mi.scale.x = -1.0
	return mi


func _montjuic_crest(x: float) -> float:
	var rise := smoothstep(-255.0, -128.0, x)
	var fall := 1.0 - smoothstep(-96.0, -38.0, x)
	return maxf(0.5, 46.0 * minf(rise, fall) + 1.5 * sin(x / 9.0))


## The bullet of glass, its louvred skin blue-grey above a red band.
func _torre_glories() -> MeshInstance3D:
	var s := SkylineShapes.new(57.0)
	var profile := PackedVector2Array(
		[
			Vector2(11.5, 0),
			Vector2(11.2, 30),
			Vector2(10.6, 38),
			Vector2(9.4, 44),
			Vector2(7.6, 49),
			Vector2(5.2, 53),
			Vector2(2.6, 55.5),
			Vector2(0.0, 56.5)
		]
	)
	var louvres := SkylineShapes.Pattern.LOUVRES
	var low := PackedVector2Array([profile[0], profile[1]])
	s.lathe(low, Vector3.ZERO, _tag(0.55, louvres, SkylineShapes.Paint.ACCENT))
	s.lathe(profile.slice(1), Vector3.ZERO, _tag(0.6, louvres))
	return _instance(s, [GLORIES, GLORIES_RED, GLORIES], 0.25)


## The sea beyond Montjuïc, in the group's frame: away from the city is -z.
func _sea() -> MeshInstance3D:
	var sea := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(900.0, 1.0, 220.0)
	sea.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = SEA_COLOR
	m.roughness = 0.3
	sea.material_override = m
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sea.position = Vector3(0.0, -0.5, -SEA_BEYOND)
	return sea


static func _tag(
	tone: float, pattern: SkylineShapes.Pattern, paint := SkylineShapes.Paint.BASE, haze := 0.0
) -> Color:
	return SkylineShapes.tag(tone, pattern, paint, haze)


static func _rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


## A small round finial: Gaudí's crowned tops on the spires.
static func _bulb(r: float) -> PackedVector2Array:
	return PackedVector2Array(
		[Vector2(r * 0.4, 0), Vector2(r, r * 0.8), Vector2(r * 0.9, r * 1.6), Vector2(0, r * 2.4)]
	)


static func _dome(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 7:
		var a := PI * 0.5 * i / 6.0
		out.append(Vector2(r * cos(a), r * sin(a)))
	return out


## The Torre de Collserola: a shaft, its stack of platforms, the mast.
static func _needle() -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(1.6, 0),
			Vector2(1.6, 50),
			Vector2(6.0, 52),
			Vector2(6.0, 54),
			Vector2(3.0, 55),
			Vector2(6.0, 56),
			Vector2(6.0, 58),
			Vector2(3.0, 59),
			Vector2(5.5, 60),
			Vector2(5.5, 63),
			Vector2(1.2, 65),
			Vector2(0.5, 94),
			Vector2(0.0, 95)
		]
	)
