class_name Toggle
extends Button
## A full-width on/off row. The state is written out as well as drawn.

var _title: Label
var _detail: Label
var _switch := Vector2.ZERO
var _slid := 0.0  # where the knob is, 1 for on


static func make(title: String, detail: String, on: bool, changed: Callable) -> Toggle:
	var t := Toggle.new()
	t.toggle_mode = true
	t.button_pressed = on
	t._slid = 1.0 if on else 0.0
	t.accessibility_name = Words.of(title)
	t.accessibility_description = Words.of(detail)
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "pressed", "hover_pressed"]:
		t.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	t.add_theme_stylebox_override("hover", Kit.box(Color(Kit.INK, 0.05), Vector2.ZERO))
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	t._title = Kit.paragraph(title, 30)
	t._title.add_theme_font_override("font", Kit.bold)
	t._detail = Kit.paragraph(detail, 25, Kit.INK_SOFT)
	t._switch = Vector2(44 + maxf(_wide("On"), _wide("Off")) + 34, maxf(52, Kit.fs(27) * 1.4))
	for l: Label in [t._title, t._detail]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true  # or the label keeps the height of an earlier, narrower layout
		t.add_child(l)
	t.custom_minimum_size.y = 96
	Motion.answer(t)
	t.resized.connect(t._fit)
	t.toggled.connect(func(v: bool) -> void:
		Sound.play("tap", 1.15 if v else 0.88)
		t._slide(v)
		changed.call(v))
	return t


static func _wide(word: String) -> float:
	return Kit.bold.get_string_size(Words.of(word), HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(27)).x


func _slide(on: bool) -> void:
	var from := _slid
	Motion.play(self, "knob", func(k: float) -> void:
		_slid = lerpf(from, 1.0 if on else 0.0, k)
		queue_redraw())


func _fit() -> void:
	var wide := size.x - _switch.x - 24
	_title.size = Vector2(wide, 0)
	_detail.size = Vector2(wide, 0)
	var a := Kit.text_height(_title)
	var b := Kit.text_height(_detail) if _detail.text else 0.0
	custom_minimum_size.y = maxf(96, a + b + 16)
	var top := (maxf(size.y, custom_minimum_size.y) - a - b) / 2
	_title.position = Vector2(0, top)
	_title.size.y = a
	_detail.position = Vector2(0, top + a)
	_detail.size.y = b
	queue_redraw()


func _draw() -> void:
	var on := _slid > 0.5
	var r := Rect2(Vector2(size.x - _switch.x - 4, (size.y - _switch.y) / 2), _switch)
	draw_style_box(Kit.box(Kit.INK if on else Kit.IVORY, Vector2.ZERO, Kit.INK, 3), r)
	# It stretches on its way across.
	var long := 14.0 * sin(PI * _slid)
	var knob := Rect2(r.position + Vector2(lerpf(8.0, r.size.x - 46 - long, _slid), 8), Vector2(38 + long, r.size.y - 16))
	draw_style_box(Kit.box(Kit.AMBER if on else Kit.INK, Vector2.ZERO), knob)
	var c := Kit.IVORY if on else Kit.INK
	var s := Kit.fs(27)
	draw_string(Kit.bold, Vector2(r.position.x + (16 if on else 54), size.y / 2 + s * 0.34), Words.of("On" if on else "Off"), HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
