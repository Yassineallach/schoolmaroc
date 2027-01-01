class_name MineScreen
extends Screen
## The puzzles the player has made or been sent.

signal left
signal edit_wanted(id: String)
signal play_wanted(id: String)

var _back: IconButton
var _new: Button
var _paste: Button
var _news: Label
var _plate: PanelContainer
var _scroll: ScrollContainer
var _asking := ""  # the puzzle that is about to be thrown away
var _last := ""  # the one that was last asked about


func _ready() -> void:
	Sound.set_tune("workshop")
	_back = IconButton.make("back", "Back to the map", go_back)
	_new = Kit.button("Make a puzzle", func() -> void: edit_wanted.emit(""), true)
	_paste = Kit.button("Paste a puzzle", _take_in)
	_news = Kit.label("", 28)
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate = Kit.plate([Kit.label("My puzzles", 40, true), _news], 6)
	_plate.accessibility_live = AccessibilityServer.LIVE_POLITE
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	for part: Control in [_back, _new, _paste, _plate, _scroll]:
		add_child(part)
	resized.connect(_layout)
	_say("Make one, solve it, then copy it and send it to somebody.")
	_fill()
	_new.grab_focus.call_deferred(true)


func refresh() -> void:
	_fill()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER_DEEP)


func _say(words: String) -> void:
	_news.text = words


func _layout() -> void:
	var safe := Kit.safe_rect(self).grow(-20.0)
	_back.position = safe.position
	_back.size = Vector2(104, 104)
	var wide := 360.0
	var right := safe.end.x - wide
	_plate.position = Vector2(right, safe.position.y)
	Kit.set_wide(_plate, wide)
	_new.size = Vector2(wide, Kit.TOUCH)
	_paste.size = Vector2(wide, Kit.TOUCH)
	_paste.position = Vector2(right, safe.end.y - Kit.TOUCH)
	_new.position = _paste.position - Vector2(0, Kit.TOUCH + 14.0)
	_scroll.position = Vector2(safe.position.x + 124.0, safe.position.y)
	_scroll.size = Vector2(right - 24.0 - _scroll.position.x, safe.size.y)
	queue_redraw()


func free_spot() -> Vector3:
	return Vector3(_plate.position.x, _plate.position.y + _plate.size.y + 12.0, _plate.size.x)


func _fill() -> void:
	var down := _scroll.scroll_vertical
	var focused := get_viewport().gui_get_focus_owner()
	var had_focus := focused != null and _scroll.is_ancestor_of(focused)
	for child in _scroll.get_children():
		_scroll.remove_child(child)
		child.queue_free()
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	_scroll.add_child(list)
	for id in Mine.ids():
		list.add_child(_row(id))
	if list.get_child_count() == 0:
		var none := Kit.label("Nothing here yet. Make a puzzle, or paste one that somebody sent you.", 32)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(none)
	_layout()
	_settle.call_deferred(down, had_focus)


## The list is made anew after every change. Stay where it was, and keep the focus in it.
func _settle(down: int, had_focus: bool) -> void:
	if had_focus:
		var next := _button_in(_scroll, "Keep " if _asking != "" else "Delete ")
		(next if next else _new).grab_focus(true)
	await get_tree().process_frame
	_scroll.scroll_vertical = down


func _button_in(from: Node, verb: String) -> Button:
	for child in from.get_children():
		if child is Button and child.accessibility_name.begins_with(verb) and child.get_meta("id") == _last:
			return child
		var found := _button_in(child, verb)
		if found:
			return found
	return null


func _row(id: String) -> Control:
	var level := Mine.level(id)
	var row := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Palette.PAPER
	paper.set_corner_radius_all(18)
	paper.set_content_margin_all(16)
	row.add_theme_stylebox_override("panel", paper)
	var across := HBoxContainer.new()
	across.add_theme_constant_override("separation", 18)
	row.add_child(across)
	var ready_to_play := Draft.trouble_in(Mine.text(id)) == ""
	across.add_child(_picture(level, ready_to_play))
	var half := VBoxContainer.new()
	half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	half.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	half.add_theme_constant_override("separation", 6)
	across.add_child(half)
	var title := Kit.label(level.title, 34, true)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	half.add_child(title)
	var about := "Not finished" if not ready_to_play else Kit.solved_in(Mine.solution(id).length()) if Mine.is_solved(id) else "Not solved yet"
	if not Mine.is_own(id):
		about += ", sent to you"
	half.add_child(Kit.label(about, 26))
	var ways := HFlowContainer.new()
	ways.add_theme_constant_override("h_separation", 10)
	ways.add_theme_constant_override("v_separation", 8)
	half.add_child(ways)
	if _asking == id:
		half.get_child(1).text = "Throw it away? It cannot be brought back."
		ways.add_child(_small("Keep it", id, "Keep", func() -> void: _ask("")))
		ways.add_child(_small("Throw away", id, "Throw away", func() -> void:
			Mine.remove(id)
			_say("Thrown away.")
			_ask(""), true))
		return row
	if ready_to_play:
		ways.add_child(_small("Play", id, "Play", func() -> void: play_wanted.emit(id), true))
	if Mine.is_own(id):
		ways.add_child(_small("Change", id, "Change", func() -> void: edit_wanted.emit(id)))
	ways.add_child(_small("Copy", id, "Copy", func() -> void: _copy(id)))
	ways.add_child(_small("Delete", id, "Delete", func() -> void: _ask(id)))
	return row


func _small(text: String, id: String, verb: String, action: Callable, primary := false) -> Button:
	var b := Kit.button(text, action, primary)
	b.add_theme_font_size_override("font_size", 28)
	b.accessibility_name = "%s %s" % [verb, Mine.level(id).title]
	b.set_meta("id", id)
	return b


func _picture(level: Dictionary, playable: bool) -> Control:
	var view: BoardView = BoardView.new() if playable else EditorBoard.new()
	view.preview = true
	view.custom_minimum_size = Vector2(132, 132)
	view.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	view.ready.connect(func() -> void:
		view.focus_mode = Control.FOCUS_NONE
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if playable:
			view.show_puzzle(LevelFile.build(level))
		else:
			(view as EditorBoard).show_draft(LevelFile.build(level), 0))
	return view


func _ask(id: String) -> void:
	_last = id if id != "" else _asking
	_asking = id
	_fill()


func _copy(id: String) -> void:
	if not Mine.is_solved(id) or Mine.solution(id) == "":
		_say("Solve it first. Then whoever gets it knows that it can be done.")
		_no()
		return
	DisplayServer.clipboard_set(Mine.to_send(id))
	_say("Copied. Paste it into a message to send it.")
	Sound.play("cover", -8.0)
	Juice.nudge(_plate, 1.04)


func _no() -> void:
	Sound.play("nope", -8.0)
	Juice.refuse(_plate)


func _take_in() -> void:
	var got := Mine.take_in(DisplayServer.clipboard_get())
	_say(got[1] if got[1] != "" else "Here it is: %s." % Mine.level(got[0]).title)
	if got[1] != "":
		_no()
	_fill()


func go_back() -> bool:
	if _asking != "":
		_ask("")
		return true
	left.emit()
	return true
