class_name NoteCard
extends PanelContainer
## A page of the story at the foot of the islands. It holds nothing up: one can walk on with it open, and a tap puts it away.

signal shown(told: int)

var _pages: Array[Dictionary] = []  # each with a title, a text and perhaps what Save.told becomes
var _title: Label
var _text: Label
var _words: VBoxContainer
var _scroll: ScrollContainer
var _open := false


func _init() -> void:
	add_theme_stylebox_override("panel", Kit.box(Kit.IVORY, Vector2(28, 16)))
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	offset_transform_enabled = true
	offset_transform_visual_only = true
	custom_minimum_size.x = 820 + 400 * (Save.settings.text_size - 1)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_scroll)
	_words = VBoxContainer.new()
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_constant_override("separation", 2)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_words.minimum_size_changed.connect(_fit)
	_scroll.add_child(_words)
	_title = Kit.wrapped_label("", 34, Kit.INK_SOFT, Kit.display())
	_text = Kit.paragraph("", 30)
	_words.add_child(_title)
	_words.add_child(_text)
	var x := IconButton.make("close", "Close", false)
	x.ink = Kit.INK
	x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	x.pressed.connect(turn)
	row.add_child(x)
	if Save.settings.left_handed:
		row.move_child(x, 0)
	gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and not _long():
			turn())


## As tall as its words, up to what the signs above and the buttons below leave free.
func _fit() -> void:
	if is_inside_tree():
		_scroll.custom_minimum_size.y = minf(_words.get_combined_minimum_size().y, get_viewport_rect().size.y - 190 - 150 * Save.settings.text_size)


## Then a finger on it scrolls, and only the cross puts it away.
func _long() -> bool:
	return _words.get_combined_minimum_size().y > _scroll.custom_minimum_size.y + 1


## Shows these pages one after another, behind those that still wait.
func tell(pages: Array[Dictionary]) -> void:
	for p in pages:
		if not _pages.has(p):
			_pages.append(p)
	if not _open and not _pages.is_empty():
		_show()


func _show() -> void:
	_open = true
	var p := _pages[0]
	_title.text = Words.of(p.title)
	_title.visible = p.title != ""
	_text.text = Words.of(p.text)
	visible = true
	_fit()
	_scroll.scroll_vertical = 0
	Sound.play("unroll", 1.15, -6.0)
	Reader.say(Words.sentences([_title.text, _text.text]))
	Motion.play(self, "told", _slide)
	if p.has("told"):
		shown.emit(p.told)


## On to the next page, or away with the card.
func turn() -> void:
	if not _open:
		return
	_open = false
	_pages.pop_front()
	if not _pages.is_empty():
		_show()
		return
	var t := Motion.play(self, "heard", func(k: float) -> void: _slide(1.0 - k))
	if t:
		t.tween_callback(func() -> void: visible = _open)
	else:
		visible = false


func _slide(k: float) -> void:
	modulate.a = clampf(k, 0, 1)
	offset_transform_position.y = 0.0 if Motion.still() else 54.0 * (1.0 - k)
