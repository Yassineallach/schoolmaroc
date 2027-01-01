class_name Swatch
extends Button
## A square of glass on the colour ring, or a paper tile for a note stamp or the eraser.

var colour := -1  # number in the palette
var text_mark := ""
var icon_name := ""  # "auto" shows every colour, others are drawn by Icons
var _glass: Control
var _over: Control  # the tracery on the chosen one
var _up := 0.0  # how far the chosen one stands out


func _init() -> void:
	toggle_mode = true
	custom_minimum_size = Vector2(60, 60)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(func() -> void: Sound.play("tap"))
	Motion.answer(self)
	_glass = Kit.glass_layer(self, _draw_glass)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.draw.connect(_draw_over)
	add_child(_over)
	toggled.connect(_choose)


func _ready() -> void:
	_lift(1.0 if button_pressed else 0.0)


func _choose(on: bool) -> void:
	var from := _up
	Motion.play(self, "tool", func(k: float) -> void: _lift(lerpf(from, 1.0 if on else 0.0, k)))


func _lift(to: float) -> void:
	_up = to
	queue_redraw()
	_glass.queue_redraw()
	_over.queue_redraw()


func _square() -> Rect2:
	var half := minf(size.x, size.y) / 2 - 5 + 4 * _up
	return Rect2(size / 2 - Vector2(half, half), Vector2(half, half) * 2)


func _draw() -> void:
	var on := button_pressed
	var r := _square()
	if text_mark or not _is_glass():
		draw_style_box(Kit.box(Kit.AMBER if on else Kit.IVORY), r)
		if text_mark:
			var w := Kit.bold.get_string_size(text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
			draw_string(Kit.bold, Vector2((size.x - w) / 2, size.y / 2 + 12), text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Kit.INK)
		else:
			Icons.draw(self, icon_name, size / 2, 36, Kit.INK)
		return
	draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0.05, 0.02, 0.1, 0.35))
	var edge := CutBox.outline(r.grow(1.5))
	draw_colored_polygon(edge, CutBox.LINE)
	edge.append(edge[0])
	draw_polyline(edge, CutBox.LINE, 1.2, true)
	if on:
		draw_rect(r.grow(-2), Kit.IVORY)


func _is_glass() -> bool:
	return colour >= 0 or icon_name == "auto"


## The strip of lead round a sample, lit from the upper left like the lead on the board.
static func lead_frame(ci: CanvasItem, r: Rect2) -> void:
	ci.draw_rect(r, Kit.LEAD)
	var mid := r.grow(-2)
	ci.draw_polyline([Vector2(mid.position.x, mid.end.y), mid.position, Vector2(mid.end.x, mid.position.y)], Kit.LEAD_SHINE, 1.6)


func _draw_glass() -> void:
	if text_mark or not _is_glass():
		return
	var r := _square().grow(-3.5 - 3.5 * _up)
	if colour >= 0:
		_glass.draw_rect(r, Kit.glass(colour))
		return
	# Every colour in turn round the middle.
	var c := r.get_center()
	var half := r.size.x / 2
	var order: Array[int] = [2, 7, 3, 5, 1, 4, 0, 6]
	for i in Kit.GLASSES:
		var a := _rim(i * TAU / 8) * half
		var b := _rim((i + 1) * TAU / 8) * half
		_glass.draw_colored_polygon([c, c + a, c + b], Kit.glass(order[i]))


## Where a ray from the middle of a square meets its side.
static func _rim(turn: float) -> Vector2:
	var way := Vector2.UP.rotated(turn)
	return way / maxf(absf(way.x), absf(way.y))


## Lead tracery like a small rose window marks the one in use.
func _draw_over() -> void:
	if text_mark or not _is_glass():
		return
	var r := _square().grow(-3.5 - 3.5 * _up)
	var c := r.get_center()
	var half := r.size.x / 2
	if icon_name == "auto":
		for i in 4:
			var way := _rim(i * TAU / 8) * half
			_over.draw_line(c - way, c + way, Kit.LEAD, 2.0, true)
	if _up <= 0.05:
		return
	var ink := Color(Kit.LEAD, _up)
	for k in 4:
		var way := Vector2.UP.rotated(k * TAU / 4)
		var turn := way.angle()
		_over.draw_arc(c + way * half * 0.44, half * 0.42, turn - 1.95, turn + 1.95, 24, ink, 3.2, true)
	_over.draw_circle(c, half * 0.17, ink, false, 3.0, true)
