class_name UiMotion
extends RefCounted
## Motion on every UI change (ART_DIRECTION.md, UI): a screen eases in
## from below as it fades up, and a button leans in when hovered or
## focused. Short on purpose, so a key press is never kept waiting.

## Seconds a screen takes to come in.
const IN_TIME := 0.22
## Pixels it rises while it does, and the scale it grows from.
const IN_RISE := 18.0
const IN_SCALE := 0.97
## A hovered or focused button's scale.
const LEAN := 1.035
const LEAN_TIME := 0.09


## Fades `ctrl` up from transparent and lifts it into place.
static func enter(ctrl: Control, delay := 0.0) -> void:
	if ctrl == null or not ctrl.is_inside_tree():
		return
	# Containers own position, so the rise is a scale about the bottom edge.
	ctrl.modulate.a = 0.0
	ctrl.pivot_offset = Vector2(ctrl.size.x * 0.5, ctrl.size.y + IN_RISE * 4.0)
	ctrl.scale = Vector2.ONE * IN_SCALE
	var tw := ctrl.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "modulate:a", 1.0, IN_TIME).set_delay(delay)
	tw.tween_property(ctrl, "scale", Vector2.ONE, IN_TIME).set_delay(delay)


## Each child of `parent` comes in a beat after the one before it.
static func cascade(parent: Control, step := 0.035) -> void:
	var i := 0
	for c in parent.get_children():
		var ctrl := c as Control
		if ctrl != null and ctrl.visible:
			enter(ctrl, i * step)
			i += 1


## Buttons under `root` lean in on hover and focus. Safe to call twice.
static func lean_buttons(root: Node) -> void:
	for c in root.find_children("*", "BaseButton", true, false):
		var b := c as BaseButton
		if b == null or b.has_meta("ui_lean"):
			continue
		b.set_meta("ui_lean", true)
		b.mouse_entered.connect(func() -> void: _lean(b, true))
		b.mouse_exited.connect(func() -> void: _lean(b, b.has_focus()))
		b.focus_entered.connect(func() -> void: _lean(b, true))
		b.focus_exited.connect(func() -> void: _lean(b, false))


static func _lean(b: Control, on: bool) -> void:
	if not b.is_inside_tree():
		return
	b.pivot_offset = b.size * 0.5
	var tw := b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "scale", Vector2.ONE * (LEAN if on else 1.0), LEAN_TIME)
