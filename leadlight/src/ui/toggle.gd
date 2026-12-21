class_name Toggle
extends Button
## A full-width on/off row. The state is written out as well as drawn.

var _title := ""
var _detail := ""


static func make(title: String, detail: String, on: bool, changed: Callable) -> Toggle:
	var t := Toggle.new()
	t._title = title
	t._detail = detail
	t.toggle_mode = true
	t.button_pressed = on
	t.accessibility_name = title
	t.accessibility_description = detail
	t.custom_minimum_size.y = 96 if detail else 80
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "pressed", "hover_pressed"]:
		t.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	t.add_theme_stylebox_override("hover", Kit.box(Color(Kit.INK, 0.05), Vector2.ZERO))
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t.toggled.connect(func(v: bool) -> void:
		Sound.play("tap")
		changed.call(v))
	return t


func _draw() -> void:
	var y := 40.0 if _detail else size.y / 2 + 10
	draw_string(Kit.bold, Vector2(0, y), _title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 150, 30, Kit.INK)
	if _detail:
		draw_string(Kit.body, Vector2(0, y + 34), _detail, HORIZONTAL_ALIGNMENT_LEFT, size.x - 140, 25, Kit.INK_SOFT)
	var r := Rect2(size.x - 124, size.y / 2 - 26, 120, 52)
	draw_style_box(Kit.box(Kit.INK if button_pressed else Kit.IVORY, Vector2.ZERO, Kit.INK, 3), r)
	var knob := Rect2(r.position + Vector2(74 if button_pressed else 8, 8), Vector2(38, 36))
	draw_style_box(Kit.box(Kit.AMBER if button_pressed else Kit.INK, Vector2.ZERO), knob)
	var c := Kit.IVORY if button_pressed else Kit.INK
	draw_string(Kit.bold, Vector2(r.position.x + (18 if button_pressed else 56), size.y / 2 + 9), "On" if button_pressed else "Off", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, c)
