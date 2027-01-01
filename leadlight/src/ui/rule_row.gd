class_name RuleRow
extends Button
## One rule on its own scroll: a small glass picture, its name and its sentence.

const NAME := 30
const TEXT := 26
const PICTURE := Vector2(96, 60)  # how wide a picture is, and in a list that is short of room

var type := ""
var rule := {}
var close := false:  # no name and a smaller picture, for a list that is short of room
	set(v):
		close = v
		_fit()
var open := 1.0:  # how far the scroll is unrolled
	set(v):
		open = v
		for s: ScrollBox in _paper:
			s.open = v
		_ink.modulate.a = smoothstep(0.84, 1.0, v)
		_glass.modulate.a = _ink.modulate.a
		_name.modulate.a = _ink.modulate.a
		_text.modulate.a = _ink.modulate.a
var _paper: Array[ScrollBox] = []
var _name: Label
var _text: Label
var _glass: Control
var _ink: Control
var _picture: RulePicture
var _shapes: Array = []
var _state := ""  # "", "held" or "broken"
var _drawn := 1.0  # how much of the mark the pen has drawn
var _frame := 0.0  # ink left in the frame of a broken rule


static func make(t: String, pane: Pane) -> RuleRow:
	var r := RuleRow.new()
	r.type = t
	r.rule = pane.rule(t)
	r._shapes = r.rule.get("shapes", [])
	r.accessibility_name = Words.sentences([Words.of(RuleBook.NAMES[t]), RuleBook.describe(t, r.rule)])
	r.tooltip_text = Words.of("Show an example")
	r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed"]:
		var s := ScrollBox.make()
		s.held = state == "pressed"
		r._paper.append(s)
		r.add_theme_stylebox_override(state, s)
	if r._shapes.is_empty():
		r._picture = RulePicture.new(t, r.rule)
	r._glass = Kit.glass_layer(r, r._draw_glass)
	r._ink = Control.new()
	r._ink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r._ink.set_anchors_preset(Control.PRESET_FULL_RECT)
	r._ink.draw.connect(r._draw_ink)
	r.add_child(r._ink)
	r._name = Kit.wrapped_label(RuleBook.heading(t, r.rule), NAME, Kit.INK, Kit.display())
	r._text = Kit.paragraph(RuleBook.describe(t, r.rule), TEXT)
	for l: Label in [r._name, r._text]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.clip_text = true
		l.add_theme_constant_override("line_spacing", -2)
		r.add_child(l)
	r.mouse_filter = Control.MOUSE_FILTER_PASS
	r.resized.connect(r._fit)
	r.pressed.connect(func() -> void: Sound.play("tap"))
	Motion.answer(r)
	return r


## "held" while the board obeys the rule as it stands, "broken" for a mistake, else "".
func set_state(to: String) -> void:
	if to == _state:
		return
	var was := _state
	_state = to
	if to:
		_frame = 1.0 if to == "broken" else 0.0
		Motion.play(self, "pen" if to == "broken" else "tick", _draw_on)
	if to == "broken":
		Motion.refuse(self)
	if was == "broken":
		Motion.play(self, "rub_out", _rub_out)
	accessibility_description = Words.of({"held": "Holds so far", "broken": "Broken"}.get(to, ""))
	_ink.queue_redraw()


func _draw_on(k: float) -> void:
	_drawn = k
	_ink.queue_redraw()


func _rub_out(k: float) -> void:
	if _state != "broken":
		_frame = 1.0 - k
		_ink.queue_redraw()


func is_broken() -> bool:
	return _state == "broken"


func _wide() -> float:
	return PICTURE.y if close else PICTURE.x


func _fit() -> void:
	var left := ScrollBox.ROLL + 12
	left += _wide() + 12 if _picture else 16.0  # clear of the tick
	var room := size.x - left - ScrollBox.ROLL - 8
	if room < 20:
		return
	var pad := 10.0 if close else 13.0
	_name.visible = not close
	var y := pad
	if not close:
		_name.position = Vector2(left, y)
		Kit.fit_words(_name, NAME, room)
		_name.size = Vector2(room, 0)
		_name.size.y = Kit.text_height(_name)
		y += _name.size.y - 1
	_text.position = Vector2(left, y)
	_text.size = Vector2(room, 0)
	_text.size.y = Kit.text_height(_text) + 2
	y += _text.size.y
	if _shapes:
		y += 54
	var high := maxf(y + pad, 60.0)
	if _picture:
		high = maxf(high, _picture.high(_wide()) + 2 * pad + 2)
	if close and _shapes.is_empty():
		_text.position.y = (high - _text.size.y) / 2
	if not is_equal_approx(custom_minimum_size.y, high):
		custom_minimum_size.y = high
	_glass.queue_redraw()
	_ink.queue_redraw()


func _picture_at() -> Vector2:
	return Vector2(ScrollBox.ROLL + 12, (custom_minimum_size.y - _picture.high(_wide())) / 2)


func _draw_glass() -> void:
	if _picture:
		_picture.draw_glass(_glass, _picture_at(), _wide())


func _draw_ink() -> void:
	if _picture:
		_picture.draw_ink(_ink, _picture_at(), _wide())
	for i in _shapes.size():
		var step := minf(62, (size.x - 2 * ScrollBox.ROLL - 20) / _shapes.size())
		Tokens.shape(_ink, Shapes.parse(_shapes[i]), Vector2(ScrollBox.ROLL + 12 + (i + 0.5) * step, custom_minimum_size.y - 38), minf(46, step - 6), Kit.INK)
	var badge := Vector2(ScrollBox.ROLL + 4, 17)
	if _state == "held":
		var pop := 1.0 if Motion.still() else lerpf(0.2, 1.0, _drawn) + 0.45 * sin(PI * _drawn)
		_ink.draw_circle(badge, 16 * pop, Kit.INK, true, -1, true)
		_ink.draw_circle(badge, 13.5 * pop, Kit.IVORY, true, -1, true)
		_mark(func(share: float, c: Color) -> void: Pen.tick(_ink, badge, 22, share, c), Kit.INK, 1.0)
	if _frame > 0:
		_mark(func(share: float, c: Color) -> void: Pen.frame(_ink, Rect2(Vector2.ZERO, size).grow(-4), share, c, 4), Pen.RED, _frame)
		_ink.draw_circle(badge, 16, Color(Pen.RED, _frame), true, -1, true)
		_ink.draw_line(badge + Vector2(0, -8), badge + Vector2(0, 2), Color(Kit.IVORY, _frame), 4)
		_ink.draw_circle(badge + Vector2(0, 8), 2.4, Color(Kit.IVORY, _frame), true, -1, true)


## A stroke that grows, or fades in whole with "Reduce motion".
func _mark(pen: Callable, c: Color, ink: float) -> void:
	if Motion.still():
		pen.call(1.0, Color(c, ink * _drawn))
	else:
		pen.call(_drawn, Color(c, ink))
