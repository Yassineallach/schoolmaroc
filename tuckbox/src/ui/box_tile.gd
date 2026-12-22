class_name BoxTile
extends Button
## A toy box that stands for a world or a level. Open ones show the real puzzle
## through the lid; locked ones are shut.

var color := Palette.BONE
var caption := ""
var pips := 0  # one bar per main level
var pips_done := 0
var dots := 0  # one dot per extra level
var dots_done := 0
var solved := false
var caption_size := 30
var _view: BoardView


static func make(tile_color: Color, text: String, spoken: String, puzzle: Puzzle) -> BoxTile:
	var t := BoxTile.new()
	t.color = tile_color
	t.caption = text
	t.accessibility_name = spoken
	t.mouse_filter = Control.MOUSE_FILTER_PASS  # lets a drag that starts here scroll
	t.focus_mode = Control.FOCUS_ALL
	if puzzle:
		t._view = BoardView.new()
		t._view.preview = true
		t._view.shapes = Progress.shapes
		t.add_child(t._view)
		t._view.show_puzzle(puzzle)
	else:
		t.disabled = true
	return t


func _ready() -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	resized.connect(_place_view)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	_place_view()


func _foot() -> float:
	return caption_size * 1.45 + (22.0 if pips + dots > 0 else 0.0)


func _place_view() -> void:
	if _view == null:
		return
	var pad := size.x * 0.06
	var area := Rect2(pad, pad, size.x - pad * 2.0, size.y - pad - _foot() - 14.0)
	var side := minf(area.size.x, area.size.y)
	_view.size = Vector2(side, side)
	_view.position = area.position + (area.size - _view.size) * 0.5
	if button_pressed:
		_view.position.y += 6.0


func _draw() -> void:
	_place_view()
	var shut := _view == null
	var face := color.lerp(Palette.PAPER_DEEP, 0.72) if shut else color
	if is_hovered() and not shut:
		face = face.lightened(0.06)
	draw_style_box(Kit.block(face, button_pressed), Rect2(Vector2.ZERO, size))
	var ink := Palette.text_on(face)
	var foot := size.y - _foot() - (6.0 if button_pressed else 12.0)
	if shut:
		_draw_lid(Rect2(Vector2.ZERO, Vector2(size.x, foot)), Color(Palette.INK, 0.3))
	var pad := size.x * 0.07
	var font := Kit.DISPLAY
	draw_string(font, Vector2(pad, foot + caption_size * 1.05), caption, HORIZONTAL_ALIGNMENT_LEFT, size.x - pad * 2.0, caption_size, ink)
	if solved:
		var c := Vector2(size.x - pad - caption_size * 0.45, foot + caption_size * 0.68)
		var s := caption_size * 0.42
		draw_polyline(PackedVector2Array([c + Vector2(-0.8, 0.0) * s, c + Vector2(-0.2, 0.6) * s, c + Vector2(0.9, -0.7) * s]), ink, s * 0.42, true)
	if pips + dots > 0:
		var gap := 5.0
		var dot := 11.0
		var w := minf(24.0, (size.x - pad * 2.0 - (dot + gap) * dots) / maxi(pips, 1) - gap)
		var at := Vector2(pad, foot + caption_size * 1.45)
		for i in pips:
			draw_rect(Rect2(at, Vector2(w, dot)), ink if i < pips_done else Color(ink, 0.24))
			at.x += w + gap
		for i in dots:
			draw_circle(at + Vector2.ONE * dot * 0.5, dot * 0.5, ink if i < dots_done else Color(ink, 0.24), true, -1.0, true)
			at.x += dot + gap


func _draw_lid(area: Rect2, line: Color) -> void:
	var c := area.get_center() + Vector2(0, area.size.y * 0.06)
	var s := minf(area.size.x, area.size.y) * 0.2
	draw_arc(c + Vector2(0, -s * 0.35), s * 0.5, PI, TAU, 16, line, s * 0.24, true)
	draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.35), Vector2(s * 1.6, s * 1.2)), line)
