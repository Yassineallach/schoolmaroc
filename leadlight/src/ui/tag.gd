class_name Tag
extends Button
## A paper label with a drawn icon and a word. The paper is slim, what can be touched is not.

const TRIM := 16.0  # touchable space above and below the paper
const ICON := 26.0

var icon_name := ""
var turns := 0.0  # radians its icon swings by when the button is used
var _word := ""
var _pad := 16.0
var _pictured := true
var _nod := 0.0


static func make(icon_id: String, word: String, hint := "") -> Tag:
	var t := Tag.new()
	t.icon_name = icon_id
	t.custom_minimum_size = Vector2(96, 96)
	t.tooltip_text = Words.of(hint if hint else word)
	t.accessibility_name = t.tooltip_text
	t.alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.add_theme_color_override(state, Kit.INK)
	t.add_theme_color_override("font_disabled_color", Color(Kit.INK, 0.45))
	t.add_theme_font_size_override("font_size", Kit.fs(28))
	t.set_word(word)
	t.pressed.connect(func() -> void: Sound.play("tap"))
	t.pressed.connect(t._answer)
	Motion.answer(t)
	return t


func set_word(word: String) -> void:
	_word = Words.of(word)
	text = _word
	_cut()


## Closer margins, the word alone, and then the icon alone where there is less room.
func fit_in(room: float) -> void:
	text = _word
	for step: Array in [[16.0, true], [8.0, true], [14.0, false]]:
		_pad = step[0]
		_pictured = step[1]
		_cut()
		if get_minimum_size().x <= room:
			return
	text = ""
	_pictured = true
	_cut()


func _cut() -> void:
	var rim := 3 if Save.settings.high_contrast else 0
	var fills := {"normal": Kit.IVORY, "hover": Kit.IVORY.lightened(0.3), "pressed": Kit.IVORY_DOWN,
			"hover_pressed": Kit.IVORY_DOWN, "disabled": Kit.IVORY.darkened(0.2)}
	for state: String in fills:
		var s := Kit.box(fills[state], Vector2(_pad, TRIM), Kit.INK, rim)
		s.trim = TRIM
		s.content_margin_left = 0.0 if not text else (_pad + ICON + _pad * 0.6 if _pictured else _pad)
		add_theme_stylebox_override(state, s)
	queue_redraw()


func _answer() -> void:
	Motion.play(self, "nod", func(k: float) -> void:
		_nod = Motion.swing(k)
		queue_redraw())


func _draw() -> void:
	if not _pictured:
		return
	var at := Vector2(_pad + ICON / 2 if text else size.x / 2, size.y / 2)
	draw_set_transform(at, turns * _nod, Vector2.ONE * (1.0 + (0.0 if turns else 0.2 * _nod)))
	Icons.draw(self, icon_name, Vector2.ZERO, ICON, Color(Kit.INK, 0.45 if disabled else 1.0))
	draw_set_transform(Vector2.ZERO)
