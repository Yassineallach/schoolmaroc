class_name IconButton
extends Button
## A button with a drawn icon and, below it, its name.

const CAPTION := 24
const TILE := 5.0  # a tool that is not in hand is smaller by this on each side

var icon_name := ""
var caption := ""
var ink := Kit.IVORY
var tile := false:  # drawn in ink on a square of paper
	set(v):
		tile = v
		ink = Kit.INK if v else Kit.IVORY
		if caption and v:
			custom_minimum_size = Vector2(96, maxf(96, 78 + Kit.fs(CAPTION)))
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
	text = Words.of(text)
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


func _inset() -> float:
	if not tile:
		return 0.0
	return TILE * (1.0 - clampf((_grown - 1.0) / (Motion.TOOL - 1.0), 0, 1)) if grows else TILE


func _caption_width(s := Kit.fs(CAPTION)) -> float:
	return Kit.bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x


## The size of its name: smaller where a tile is narrower than the word.
func caption_size() -> int:
	var s := Kit.fs(CAPTION)
	return s if not tile else mini(s, int(s * (size.x - 2 * TILE - 6) / maxf(1, _caption_width())))


func _draw() -> void:
	var mode := get_draw_mode()
	var on := toggle_mode and button_pressed and not quiet
	var fill := Kit.IVORY if tile else _fill
	var line := ink
	if on:
		fill = Kit.AMBER
		line = Kit.INK
	elif mode == DRAW_PRESSED and not quiet:
		fill = Kit.IVORY_DOWN if tile else Color(ink, 0.22)
	elif mode == DRAW_HOVER:
		fill = Kit.IVORY.lightened(0.3) if tile else Color(ink, 0.1)
	elif mode == DRAW_DISABLED:
		line = Color(ink, 0.35)
	var rim := 3 if Save.settings.high_contrast else 0
	if fill.a > 0 or rim:
		draw_style_box(Kit.box(fill, Vector2.ZERO, line, rim), Rect2(Vector2.ZERO, size).grow(-_inset()))
	var s := caption_size()
	var centre := Vector2(size.x / 2, (size.y - (s + (4 if tile else 8) if caption else 0)) / 2)
	draw_set_transform(centre, turns * _nod, Vector2.ONE * (1.0 + (0.0 if turns else 0.2 * _nod)))
	Icons.draw(self, icon_name + ("_off" if quiet and not button_pressed else ""), Vector2.ZERO, 44 * _grown, line, dip if on else Color.TRANSPARENT)
	draw_set_transform(Vector2.ZERO)
	if caption:
		draw_string(Kit.bold, Vector2((size.x - _caption_width(s)) / 2, size.y - (12 if tile else 8) - s * 0.25), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, s, line)
