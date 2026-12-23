class_name Swatch
extends Button
## A glass sample or a note stamp on the tool shelf.

var colour := -1  # number in the palette
var text_mark := ""
var icon_name := ""  # "auto" shows every colour, others are drawn by Icons
var _glass: Control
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


func _draw() -> void:
	var on := button_pressed
	var r := Rect2(Vector2.ZERO, size).grow(-5)
	var ink := Kit.INK if on else Kit.IVORY
	if text_mark or not _is_glass():
		draw_style_box(Kit.box(Kit.AMBER if on else Kit.STONE_UP), r)
		if text_mark:
			var w := Kit.bold.get_string_size(text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
			draw_string(Kit.bold, Vector2((size.x - w) / 2, size.y / 2 + 12), text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, ink)
		else:
			Icons.draw(self, icon_name, size / 2, 38, ink)
		return
	if on:
		draw_style_box(Kit.box(Kit.IVORY), r)
	lead_frame(self, r.grow(-6 * _up))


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
	var r := Rect2(Vector2.ZERO, size).grow(-9 - 6 * _up)
	if colour >= 0:
		_glass.draw_rect(r, Kit.glass_code(colour))
		return
	var wide := r.size.x / Kit.GLASSES
	for i in Kit.GLASSES:
		_glass.draw_rect(Rect2(r.position + Vector2(i * wide, 0), Vector2(wide, r.size.y)), Kit.glass_code(i))
