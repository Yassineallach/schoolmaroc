class_name Swatch
extends Button
## A glass sample or a note stamp on the tool shelf.

var colour := Color.TRANSPARENT
var text_mark := ""
var icon_name := ""  # "auto" shows every colour, others are drawn by Icons


func _init() -> void:
	toggle_mode = true
	custom_minimum_size = Vector2(60, 60)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	pressed.connect(func() -> void: Sound.play("tap"))


func _draw() -> void:
	var on := button_pressed
	var r := Rect2(Vector2.ZERO, size).grow(-5)
	if text_mark:
		draw_style_box(Kit.box(Kit.AMBER if on else Kit.STONE_UP), r)
		var w := Kit.bold.get_string_size(text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		draw_string(Kit.bold, Vector2((size.x - w) / 2, size.y / 2 + 12), text_mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Kit.INK if on else Kit.IVORY)
		return
	if icon_name and icon_name != "auto":
		draw_style_box(Kit.box(Kit.AMBER if on else Kit.STONE_UP), r)
		Icons.draw(self, icon_name, size / 2, 38, Kit.INK if on else Kit.IVORY)
		return
	draw_rect(r, Kit.IVORY if on else Kit.LEAD)
	if on:
		draw_rect(r.grow(-6), Kit.LEAD)
	var glass := r.grow(-10 if on else -4)
	if icon_name == "auto":
		var wide := glass.size.x / Kit.GLASS.size()
		for i in Kit.GLASS.size():
			draw_rect(Rect2(glass.position + Vector2(i * wide, 0), Vector2(wide, glass.size.y)), Kit.GLASS[i])
		return
	draw_rect(glass, colour)
