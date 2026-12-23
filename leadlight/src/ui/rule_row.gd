class_name RuleRow
extends Button
## One rule on the ivory strip: its stud, its sentence, and shapes when it has a bank.

var type := ""
var tall := 58.0:  # least height, set by the list so that it fills its room
	set(v):
		tall = v
		_fit()
var rule := {}
var _clue := {}
var _text: Label
var _shapes: Array = []
var _state := ""  # "", "held" or "broken"
var _drawn := 1.0  # how much of the mark the pen has drawn
var _frame := 0.0  # ink left in the frame of a broken rule


static func make(t: String, pane: Pane) -> RuleRow:
	var r := RuleRow.new()
	r.type = t
	r.rule = pane.rule(t)
	r._shapes = r.rule.get("shapes", [])
	r._clue = {"palisade": {"t": "palisade", "n": 2}, "poly": {"t": "poly", "shape": "XX/X."},
			"area": {"t": "area", "n": 4}, "watch": {"t": "watch", "n": 3}, "gemini": {"t": "gemini"},
			"delta": {"t": "delta"}, "ineq": {"t": "ineq", "n": 1, "d": 0}, "diff": {"t": "diff", "n": 2},
			"compass": {"t": "compass", "reach": [2, 0, 1, 3]}}.get(t, {})
	r.accessibility_name = "%s. %s" % [RuleBook.NAMES[t], RuleBook.describe(t, r.rule)]
	r.tooltip_text = "Show an example"
	r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	r.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	r.add_theme_stylebox_override("hover", Kit.box(Color(Kit.INK, 0.06), Vector2.ZERO))
	r.add_theme_stylebox_override("pressed", Kit.box(Color(Kit.INK, 0.14), Vector2.ZERO))
	r._text = Kit.paragraph(RuleBook.describe(t, r.rule), 28)
	r._text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r._text.clip_text = true
	r._text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r.add_child(r._text)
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
	if was == "broken":
		Motion.play(self, "rub_out", _rub_out)
	accessibility_description = {"held": "Holds so far", "broken": "Broken"}.get(to, "")
	queue_redraw()


func _draw_on(k: float) -> void:
	_drawn = k
	queue_redraw()


func _rub_out(k: float) -> void:
	if _state != "broken":
		_frame = 1.0 - k
		queue_redraw()


func is_broken() -> bool:
	return _state == "broken"


## Whether the shapes lie under the sentence, because beside it they would squeeze it.
func _under() -> bool:
	return _shapes.size() > 3 or (_shapes.size() > 0 and size.x - 74 - _shapes.size() * 58 < 230)


func _fit() -> void:
	var left := 66.0
	var right := 8.0 if _under() else 8.0 + _shapes.size() * 58.0
	_text.position = Vector2(left, 0)
	_text.size = Vector2(size.x - left - right, 0)
	var high := maxf(tall, Kit.text_height(_text) + 12)
	if _under():
		high += 56
	custom_minimum_size.y = high
	_text.size.y = high - (56 if _under() else 0)
	queue_redraw()


func _draw() -> void:
	var at := Vector2(33, _text.size.y / 2)
	if _clue:
		var big: bool = type in ["area", "poly", "palisade"]
		Tokens.draw(self, _clue, at, 72 if type == "compass" else (66 if big else 96))
	else:
		_draw_mark(at)
	var badge := Vector2(16, at.y - 19)
	if _state == "held":
		var pop := 1.0 if Motion.still() else lerpf(0.2, 1.0, _drawn) + 0.45 * sin(PI * _drawn)
		draw_circle(badge, 15 * pop, Kit.INK, true, -1, true)
		draw_circle(badge, 12.5 * pop, Kit.IVORY, true, -1, true)
		_mark(func(share: float, c: Color) -> void: Pen.tick(self, badge, 21, share, c), Kit.INK, 1.0)
	if _frame > 0:
		var red := Color(Pen.RED, _frame)
		_mark(func(share: float, c: Color) -> void: Pen.frame(self, Rect2(Vector2.ZERO, size).grow(-3), share, c, 4), Pen.RED, _frame)
		draw_circle(badge, 15, red, true, -1, true)
		draw_line(badge + Vector2(0, -8), badge + Vector2(0, 2), Color(Kit.IVORY, _frame), 4)
		draw_circle(badge + Vector2(0, 8), 2.4, Color(Kit.IVORY, _frame), true, -1, true)
	for i in _shapes.size():
		var x := size.x - 8 - (_shapes.size() - i) * 58 + 29
		var y := size.y / 2
		if _under():
			x = 66 + 29 + i * 66
			y = size.y - 32
		Tokens.shape(self, Shapes.parse(_shapes[i]), Vector2(x, y), 46, Kit.INK)


## A stroke that grows, or fades in whole with "Reduce motion".
func _mark(pen: Callable, c: Color, ink: float) -> void:
	if Motion.still():
		pen.call(1.0, Color(c, ink * _drawn))
	else:
		pen.call(_drawn, Color(c, ink))


func _draw_mark(at: Vector2) -> void:
	var c := Kit.INK
	match type:
		"precision", "range":
			var text := str(int(rule.n)) if type == "precision" else "%d-%d" % [rule.lo, rule.hi]
			var s := 36 if type == "precision" else 27
			var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
			draw_rect(Rect2(at - Vector2(23, 19), Vector2(46, 38)), c, false, 3)
			draw_string(Kit.bold, at + Vector2(-w / 2, s * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, c)
		"minimum", "maximum":
			# The number stands on its limit: a floor under it or a ceiling above it.
			var text := str(int(rule.n))
			var up := 1 if type == "minimum" else -1
			var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			draw_line(at + Vector2(-22, up * 19), at + Vector2(22, up * 19), c, 5)
			draw_string(Kit.bold, at + Vector2(-w / 2, 11 - up * 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, c)
		"nonboxy":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-20, -18), at + Vector2(2, -18), at + Vector2(2, -1),
					at + Vector2(20, -1), at + Vector2(20, 18), at + Vector2(-20, 18)]), c)
		"loopy":
			draw_polyline(PackedVector2Array([at + Vector2(-20, -18), at + Vector2(20, -18), at + Vector2(20, 18),
					at + Vector2(-20, 18), at + Vector2(-20, -20)]), c, 4)
			draw_rect(Rect2(at - Vector2(9, 8), Vector2(18, 16)), c, false, 4)
		"boxy":
			draw_rect(Rect2(at - Vector2(21, 13), Vector2(42, 26)), c)
		"bank":
			Tokens.shape(self, Shapes.parse("XX/X."), at, 34, c)
		"mingle":
			draw_rect(Rect2(at + Vector2(-19, -14), Vector2(19, 28)), c)
			draw_rect(Rect2(at + Vector2(2, -4), Vector2(18, 18)), c, false, 3)
		"rose":
			for i in 3:
				Tokens.symbol(self, i, at + Vector2(0, -12).rotated(i * TAU / 3), 9)
		"solitude":
			draw_rect(Rect2(at - Vector2(19, 19), Vector2(38, 38)), c, false, 3)
			Tokens.symbol(self, 0, at, 9)
		"match", "mismatch":
			Tokens.shape(self, Shapes.parse("XX/X."), at + Vector2(-12, 0), 28, c)
			Tokens.shape(self, Shapes.parse("XX/X." if type == "match" else "XXX"), at + Vector2(14, 0), 28, c)
		"sizesep":
			draw_rect(Rect2(at + Vector2(-21, -15), Vector2(26, 30)), c)
			draw_rect(Rect2(at + Vector2(8, -5), Vector2(13, 20)), c)
		"bricky":
			for k in [[-22, -9, 22, -9], [-22, 9, 22, 9], [-8, -9, -8, 9], [8, -20, 8, -9], [8, 9, 8, 20]]:
				draw_line(at + Vector2(k[0], k[1]), at + Vector2(k[2], k[3]), c, 4)
