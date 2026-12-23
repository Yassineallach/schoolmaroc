class_name IconButton
extends Button
## A button with a drawn icon and, below it, its name.

const CAPTION := 24

var icon_name := ""
var caption := ""
var ink := Kit.IVORY
var quiet := false  # a toggle that shows its state in the icon alone
var grows := false  # the tool in hand is drawn larger
var dip := Color.TRANSPARENT:  # colour on the tip of a brush
	set(v):
		dip = v
		queue_redraw()
var _fill := Color.TRANSPARENT
var turns := 0.0  # radians its icon swings by when the button is used
var _grown := 1.0
var _nod := 0.0


static func make(icon_id: String, text: String, show_text := true, toggles := false) -> IconButton:
	var b := IconButton.new()
	b.icon_name = icon_id
	b.caption = text if show_text else ""
	b.tooltip_text = text
	b.accessibility_name = text
	b.toggle_mode = toggles
	b.custom_minimum_size = Vector2(96, 96)
	if show_text:
		b.custom_minimum_size = Vector2(maxf(96, b._caption_width() + 12), 88 + Kit.fs(CAPTION))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.pressed.connect(func() -> void: Sound.play("tap"))
	b.pressed.connect(b._answer)
	Motion.answer(b)
	b.toggled.connect(b._grow)
	return b


func _grow(on: bool) -> void:
	if not grows:
		return
	var from := _grown
	var to := Motion.TOOL if on else 1.0
	Motion.play(self, "tool", func(k: float) -> void:
		_grown = lerpf(from, to, k)
		queue_redraw())


func _answer() -> void:
	Motion.play(self, "nod", func(k: float) -> void:
		_nod = Motion.swing(k)
		queue_redraw())


func widen(to: float) -> void:
	custom_minimum_size.x = maxf(custom_minimum_size.x, to)


func _caption_width() -> float:
	return Kit.bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(CAPTION)).x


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
	var rim := 3 if Save.settings.high_contrast else 0
	if fill.a > 0 or rim:
		draw_style_box(Kit.box(fill, Vector2.ZERO, line, rim), Rect2(Vector2.ZERO, size))
	var s := Kit.fs(CAPTION)
	var centre := Vector2(size.x / 2, (size.y - (s + 8 if caption else 0)) / 2)
	draw_set_transform(centre, turns * _nod, Vector2.ONE * (1.0 + (0.0 if turns else 0.2 * _nod)))
	Icons.draw(self, icon_name + ("_off" if quiet and not button_pressed else ""), Vector2.ZERO, 44 * _grown, line, dip if on else Color.TRANSPARENT)
	draw_set_transform(Vector2.ZERO)
	if caption:
		draw_string(Kit.bold, Vector2((size.x - _caption_width()) / 2, size.y - 8 - s * 0.25), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, s, line)
