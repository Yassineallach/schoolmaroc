class_name IconButton
extends Button
## A button with a drawn icon and, below it, its name.

var icon_name := ""
var caption := ""
var ink := Kit.IVORY
var quiet := false  # a toggle that shows its state in the icon alone
var _fill := Color.TRANSPARENT


static func make(icon_id: String, text: String, show_text := true, toggles := false) -> IconButton:
	var b := IconButton.new()
	b.icon_name = icon_id
	b.caption = text if show_text else ""
	b.tooltip_text = text
	b.accessibility_name = text
	b.toggle_mode = toggles
	b.custom_minimum_size = Vector2(96, 112 if show_text else 96)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(func() -> void: Sound.play("tap"))
	return b


func _draw() -> void:
	var mode := get_draw_mode()
	var on := toggle_mode and button_pressed and not quiet
	var fill := _fill
	var line := ink
	if on:
		fill = Kit.AMBER
		line = Kit.INK
	elif mode == DRAW_PRESSED and not quiet:
		fill = Color(ink, 0.22)
	elif mode == DRAW_HOVER:
		fill = Color(ink, 0.1)
	elif mode == DRAW_DISABLED:
		line = Color(ink, 0.35)
	if fill.a > 0:
		draw_style_box(Kit.box(fill), Rect2(Vector2.ZERO, size))
	var centre := Vector2(size.x / 2, size.y / 2 - (16 if caption else 0))
	Icons.draw(self, icon_name + ("_off" if quiet and not button_pressed else ""), centre, 44, line)
	if caption:
		var w := Kit.bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		draw_string(Kit.bold, Vector2((size.x - w) / 2, size.y - 14), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, line)
