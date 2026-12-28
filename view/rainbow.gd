class_name Rainbow
extends MeshInstance3D
## The bow over the roofs when the sun comes out after a shower
## (docs/specs/weather.md, Rain): opposite the sun, as far off as the haze, and
## it goes when the street has dried. WeatherView says how strong it is.

const SHADER := preload("res://view/shaders/rainbow.gdshader")
const AWAY := 170.0  # m
const RADIUS := 105.0  # m
const WIDE := 13.0  # m
const SUNK := 34.0  # m its middle lies under the street
const STEPS := 64
const BRIGHTEST := 0.42

var _mat := ShaderMaterial.new()


func _init() -> void:
	name = "Rainbow"
	mesh = _arch()
	_mat.shader = SHADER
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Shows `strength` (0 to 1) of it, seen from `focus` with the sun toward
## `to_sun`.
func show_from(focus: Vector3, to_sun: Vector3, strength: float) -> void:
	visible = strength > 0.01
	if not visible:
		return
	_mat.set_shader_parameter("strength", strength * BRIGHTEST)
	var off := Vector3(-to_sun.x, 0.0, -to_sun.z).normalized()
	position = focus + off * AWAY + Vector3.DOWN * SUNK
	rotation.y = atan2(-off.x, -off.z)


static func _arch() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in STEPS + 1:
		var along := float(k) / STEPS
		var way := Vector3(cos(along * PI), sin(along * PI), 0.0)
		for side in 2:
			st.set_uv(Vector2(side, along))
			st.add_vertex(way * (RADIUS + WIDE * side))
	return st.commit()
