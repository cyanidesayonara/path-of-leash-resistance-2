class_name DemoGhost
extends Node3D
## The pair of a DemoTrick, drawn as ghosts (docs/specs/first-walk.md): the
## walk's own bodies and leash in one glowing color, fading in and out.

const SHADER := preload("res://view/shaders/ghost.gdshader")
const FADE := 2.5  # 1/s

var demo: DemoTrick
var _bodies := CapsuleView.new()
var _rope := RopeView.new()
var _paint := ShaderMaterial.new()
var _share := 0.0


func _init(p_demo: DemoTrick, breed: String) -> void:
	demo = p_demo
	_paint.shader = SHADER
	add_child(_bodies)
	add_child(_rope)
	_bodies.bind(demo.world)
	_bodies.set_breed(breed)
	_rope.bind(demo.world, _bodies)
	_bodies.scents.visible = false
	_haunt(self)


## Every mesh under `n` in the ghosts' paint, and no words over their heads.
func _haunt(n: Node) -> void:
	for c in n.get_children():
		var label := c as Label3D
		var shape := c as GeometryInstance3D
		if label != null:
			label.visible = false
			label.modulate.a = 0.0
			label.outline_modulate.a = 0.0
		elif shape != null:
			shape.material_override = _paint
			shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_haunt(c)


## Steps the trick by as many ticks as the walk took, then draws it.
func play(ticks: int, dt: float) -> void:
	for _t in ticks:
		_bodies.before_step()
		_rope.before_step()
		demo.step()
	_bodies.draw(1.0, dt)
	_rope.draw(1.0)
	var want := 0.0 if demo.phase == DemoTrick.Phase.OVER else 1.0
	_share = move_toward(_share, want, FADE * dt)
	_paint.set_shader_parameter("share", _share)


func gone() -> bool:
	return demo.phase == DemoTrick.Phase.OVER and _share <= 0.0
