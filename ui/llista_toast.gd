class_name LlistaToast
extends CanvasLayer
## A Llista item met (docs/specs/llista.md): a card slides in at the top
## right with the item and the count, holds, and slides out. Items met
## together show one after another. Pure ui/.

## Seconds a card holds on screen.
const HOLD := 2.6
const SLIDE := 0.28

var _queue: Array[Dictionary] = []
var _card: PanelContainer
var _kicker: Label
var _text: Label
var _count: Label
var _busy := false


func _ready() -> void:
	layer = 15
	_card = PanelContainer.new()
	var sb := UiTheme.panel_box(UiTheme.NAVY, Color(UiTheme.SAFFRON, 0.7), UiTheme.RADIUS_SMALL)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(16)
	_card.add_theme_stylebox_override("panel", sb)
	_card.custom_minimum_size = Vector2(340, 0)
	_card.visible = false
	add_child(_card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	_card.add_child(col)
	_kicker = Label.new()
	_kicker.theme_type_variation = "Kicker"
	col.add_child(_kicker)
	_text = Label.new()
	_text.theme_type_variation = "Subhead"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(300, 0)
	col.add_child(_text)
	_count = Label.new()
	_count.theme_type_variation = "Muted"
	col.add_child(_count)


## Queues a card: the item's label, and how many of how many are met.
func show_item(label: String, met: int, total: int, found := false) -> void:
	var note := Words.t("%d of %d on the list") % [met, total]
	show_card("FOUND ONE" if found else "LA LLISTA", label, note)


## Queues any other card.
func show_card(kicker: String, text: String, note: String, hold := HOLD) -> void:
	_queue.append({"kicker": kicker, "text": text, "note": note, "hold": hold})
	if not _busy:
		_next()


func pending() -> int:
	return _queue.size() + (1 if _busy else 0)


func _next() -> void:
	if _queue.is_empty() or _card == null or not is_inside_tree():
		_busy = false
		return
	_busy = true
	var it: Dictionary = _queue.pop_front()
	_kicker.text = it["kicker"]
	_text.text = it["text"]
	_count.text = it["note"]
	_card.visible = true
	_card.reset_size()
	var vw := get_viewport().get_visible_rect().size.x
	var shown_x := vw - _card.size.x - 24.0
	_card.position = Vector2(vw + 10.0, 24.0)
	var tw := create_tween()
	tw.tween_property(_card, "position:x", shown_x, SLIDE).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	var hold: float = it["hold"]
	tw.tween_interval(hold)
	tw.tween_property(_card, "position:x", vw + 10.0, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(
		Tween.EASE_IN
	)
	tw.tween_callback(_next)
