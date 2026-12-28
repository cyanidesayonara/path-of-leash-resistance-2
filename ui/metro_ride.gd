class_name MetroRide
extends CanvasLayer
## Stylized Barcelona Metro car transition when traveling via the TransitMap (T)
## (docs/WORLD_MAP.md Principle 2: never a black loading screen). Pure ui/.

signal arrived(mission_path: String)

const RIDE_SECONDS := 2.4
const LINE_INFO: Dictionary[String, Dictionary] = {
	"barceloneta": {"line": "L4", "color": Color("#f5c231"), "stop": "Barceloneta"},
	"gotic": {"line": "L3", "color": Color("#2fa84f"), "stop": "Liceu -- Barri Gòtic"},
	"eixample": {"line": "L3", "color": Color("#2fa84f"), "stop": "Passeig de Gràcia"},
	"sagrada": {"line": "L5", "color": Color("#2a74c9"), "stop": "Sagrada Família"},
	"park_guell": {"line": "L3", "color": Color("#2fa84f"), "stop": "Vallcarca -- Park Güell"},
	"montjuic": {"line": "L3", "color": Color("#2fa84f"), "stop": "Espanya -- Montjuïc"},
	"tibidabo": {"line": "FGC", "color": Color("#e87a24"), "stop": "Tibidabo"},
	"raval": {"line": "L3", "color": Color("#2fa84f"), "stop": "Paral·lel"},
	"poblenou": {"line": "L4", "color": Color("#f2b200"), "stop": "Poblenou"},
	"collserola": {"line": "FGC", "color": Color("#e87a24"), "stop": "Baixador de Vallvidrera"},
	"badalona": {"line": "L2", "color": Color("#8e3f97"), "stop": "Badalona"},
	"santa_coloma": {"line": "L1", "color": Color("#df3638"), "stop": "Santa Coloma"},
	"sant_adria": {"line": "R1", "color": Color("#6fb6dc"), "stop": "Sant Adrià de Besòs"},
	"sitges": {"line": "R2", "color": Color("#4f9d5b"), "stop": "Sitges"},
	"tarragona": {"line": "R16", "color": Color("#c2557a"), "stop": "Tarragona"},
	"gracia": {"line": "L3", "color": Color("#2fa84f"), "stop": "Fontana -- Vila de Gràcia"},
}

var riding := false
var elapsed := 0.0
var _target_path := ""
var _line_code := "L3"
var _line_color := Color("#2fa84f")
var _stop_name := "Fontana -- Vila de Gràcia"
var _canvas: _CarView


class _CarView:
	extends Control

	var ride: MetroRide

	func _draw() -> void:
		if ride == null:
			return
		var s := size
		var t := clampf(ride.elapsed / RIDE_SECONDS, 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, s), Color("#14203d"))
		# Metro car window with streaking tunnel lights
		var win := Rect2(s.x * 0.14, s.y * 0.18, s.x * 0.72, s.y * 0.44)
		draw_rect(win, Color("#0b1224"))
		for i in 7:
			var px := fmod(float(i) * 0.18 - ride.elapsed * 0.95, 1.0)
			if px < 0.0:
				px += 1.0
			var lx := win.position.x + px * win.size.x
			var ly := win.position.y + win.size.y * 0.34
			draw_rect(Rect2(lx, ly, 36.0, 6.0), Color(1.0, 0.92, 0.72, 0.75))
		draw_rect(win, Color("#e7dfd0"), false, 5.0)
		# Swaying metro hand straps
		var sway := sin(ride.elapsed * 5.2) * 10.0
		for sx: float in [0.28, 0.50, 0.72]:
			var top := Vector2(s.x * sx, win.position.y + 8.0)
			var bot := top + Vector2(sway, 42.0)
			draw_line(top, bot, Color("#ffb020"), 3.0)
			draw_circle(bot, 9.0, Color("#ffb020"))
		# Dog silhouette peering out the window
		var dog_base := Vector2(s.x * 0.38, win.position.y + win.size.y - 8.0)
		draw_circle(dog_base + Vector2(0.0, -34.0), 18.0, Color("#c97e3d"))
		draw_circle(dog_base + Vector2(18.0, -48.0), 13.0, Color("#c97e3d"))
		# Line badge & Catalan next-station announcement
		var badge := Rect2(s.x * 0.14, s.y * 0.68, 56.0, 38.0)
		draw_rect(badge, ride._line_color)
		var font := ThemeDB.fallback_font
		draw_string(
			font,
			badge.position + Vector2(13.0, 27.0),
			ride._line_code,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			22,
			Color("#0b1430")
		)
		draw_string(
			font,
			Vector2(badge.position.x + 74.0, badge.position.y + 27.0),
			"Propera estació: %s" % ride._stop_name,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			22,
			Color("#fff1d6")
		)
		# Progress bar
		var bar := Rect2(s.x * 0.14, s.y * 0.80, s.x * 0.72, 8.0)
		draw_rect(bar, Color(1.0, 1.0, 1.0, 0.18))
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * t, bar.size.y)), ride._line_color)
		draw_string(
			font,
			Vector2(bar.position.x, bar.position.y + 28.0),
			"Metro pass validated  --  Space or click to step off early",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			14,
			Color(0.84, 0.80, 0.72, 0.85)
		)


func _init() -> void:
	visible = false


func _ready() -> void:
	layer = 30
	_canvas = _CarView.new()
	_canvas.ride = self
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_canvas)


static func destination_for(mission_path: String) -> Dictionary:
	if mission_path.contains("barceloneta") or mission_path.contains("la_gavina"):
		return LINE_INFO["barceloneta"]
	if mission_path.contains("gotic"):
		return LINE_INFO["gotic"]
	if mission_path.contains("eixample"):
		return LINE_INFO["eixample"]
	if mission_path.contains("sagrada"):
		return LINE_INFO["sagrada"]
	if mission_path.contains("park_guell"):
		return LINE_INFO["park_guell"]
	if mission_path.contains("montjuic"):
		return LINE_INFO["montjuic"]
	if mission_path.contains("badalona"):
		return LINE_INFO["badalona"]
	if mission_path.contains("sant_adria"):
		return LINE_INFO["sant_adria"]
	if mission_path.contains("sitges"):
		return LINE_INFO["sitges"]
	if mission_path.contains("tarragona"):
		return LINE_INFO["tarragona"]
	if mission_path.contains("santa_coloma"):
		return LINE_INFO["santa_coloma"]
	if mission_path.contains("raval"):
		return LINE_INFO["raval"]
	if mission_path.contains("poblenou"):
		return LINE_INFO["poblenou"]
	if mission_path.contains("collserola"):
		return LINE_INFO["collserola"]
	if mission_path.contains("tibidabo"):
		return LINE_INFO["tibidabo"]
	return LINE_INFO["gracia"]


func start_ride(mission_path: String) -> void:
	_target_path = mission_path
	var info := destination_for(mission_path)
	_line_code = info["line"]
	_line_color = info["color"]
	_stop_name = info["stop"]
	elapsed = 0.0
	riding = true
	visible = true
	if _canvas != null:
		_canvas.queue_redraw()


func step_ride(dt: float) -> void:
	if not riding:
		return
	elapsed += maxf(dt, 0.0)
	if _canvas != null:
		_canvas.queue_redraw()
	if elapsed >= RIDE_SECONDS:
		finish_now()


func finish_now() -> void:
	if not riding:
		return
	riding = false
	visible = false
	arrived.emit(_target_path)


func _process(delta: float) -> void:
	if riding:
		step_ride(delta)


func _input(event: InputEvent) -> void:
	if not riding:
		return
	if event is InputEventKey:
		var k: InputEventKey = event
		if k.pressed and not k.echo and k.keycode in [KEY_SPACE, KEY_ENTER, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			finish_now()
	elif event is InputEventJoypadButton and event.is_pressed():
		get_viewport().set_input_as_handled()
		finish_now()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed:
			get_viewport().set_input_as_handled()
			finish_now()
