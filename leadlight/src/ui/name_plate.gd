class_name NamePlate
extends Button
## The small scroll in the corner: how hard the pane is and its name. Opens the sheet with the rest.

const TITLE_SIZE := 36
const TRIM := 12.0

var _title: Label
var _badge: Badge


static func make() -> NamePlate:
	var n := NamePlate.new()
	n.custom_minimum_size = Vector2(96, 96)
	n.tooltip_text = Words.of("More")
	n.accessibility_name = Words.of("More")
	n.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	n.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "pressed"]:
		var s := ScrollBox.make(Vector2(8, 4), TRIM)
		s.held = state == "pressed"
		n.add_theme_stylebox_override(state, s)
	n._badge = Badge.make(1)
	n.add_child(n._badge)
	n._title = Kit.label("", TITLE_SIZE, Kit.INK, Kit.display())
	n._title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n._title.clip_text = true
	n._title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	n._title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_child(n._title)
	n.resized.connect(n._fit)
	n.pressed.connect(func() -> void: Sound.play("tap"))
	Motion.answer(n)
	return n


func show_pane(title: String, difficulty: int) -> void:
	_title.text = title
	_badge.visible = difficulty > 0
	_badge.difficulty = maxi(1, difficulty)
	_badge.queue_redraw()
	accessibility_name = Words.fill("More about {pane}", {"pane": title})
	if difficulty > 0:
		accessibility_name = Words.sentences([accessibility_name, Words.fill("Difficulty: {rating}", {"rating": Levels.rating_text(difficulty)})])
	_fit()


func _left() -> float:
	return ScrollBox.ROLL + 12 + (_badge.custom_minimum_size.x + 10 if _badge.visible else 0.0)


## A long or high name gets smaller letters before it is cut.
func _fit() -> void:
	var font := Kit.display()
	var wide := func(s: int) -> float: return font.get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + 4
	var ends := _left() + ScrollBox.ROLL + 34
	custom_minimum_size.y = maxf(96, Kit.fs(TITLE_SIZE) * 1.3 + 2 * TRIM + 12)
	var s := Kit.fs(TITLE_SIZE)
	while s > Kit.TITLE_LEAST and (wide.call(s) + ends > size.x or font.get_height(s) > custom_minimum_size.y - 2 * TRIM + 6):
		s -= 1
	_title.add_theme_font_size_override("font_size", s)
	_badge.size = _badge.custom_minimum_size
	_badge.position = Vector2(ScrollBox.ROLL + 12, (size.y - _badge.size.y) / 2)
	_title.position = Vector2(_left(), TRIM + 2)
	_title.size = Vector2(size.x - ends, size.y - 2 * TRIM - 4)
	queue_redraw()


## The width it would like, up to what there is.
func widen(most: float) -> void:
	var text := Kit.display().get_string_size(_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Kit.fs(TITLE_SIZE)).x + 8
	custom_minimum_size.x = clampf(_left() + ScrollBox.ROLL + 34 + text, 96, most)


func _draw() -> void:
	Icons.draw(self, "more", Vector2(size.x - ScrollBox.ROLL - 17, size.y / 2), 30, Kit.INK)
