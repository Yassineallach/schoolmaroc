class_name EditorScreen
extends Screen
## Making a puzzle: choose a thing on the right, then tap where it goes. What is being made
## is kept after every change.

signal left
signal try_wanted(id: String)

const GAP := 8.0
const SMALL := 104.0
const TOOLS: Array[Array] = [
	["wall", "Wall. Drag to draw a line of it."],
	["floor", "Rub out. Drag to clear a line."],
	["player", "You. Tap a box to start as that box."],
	["block", "A block to push."],
	["room A", "Box A. Tap it again to go inside."],
	["room B", "Box B. Tap it again to go inside."],
	["room C", "Box C. Tap it again to go inside."],
	["room D", "Box D. Tap it again to go inside."],
	["goal", "A place for any box. It may lie under one."],
	["goal @", "A place for you."],
	["room O", "The big room itself, as a box."],
	["stubborn", "A wall you can become."],
	["flip", "Mirror: tap a box to turn it round."],
	["eyes", "Eyes: tap a box you should be able to become."],
	["endless", "Where an endless way out leads. Tap again to change its room."],
	["bottom", "Bottom: tap a box to catch those who fall into another one for ever."],
]

var id := ""  # "" for a new one
var draft: Draft
var room := "O"

var _board: EditorBoard
var _tool := "wall"
var _tiles := {}  # tool -> Button
var _tabs := {}  # room -> Button
var _words: Label
var _plate: PanelContainer
var _back: IconButton
var _play: IconButton
var _undo: IconButton
var _smaller: IconButton
var _bigger: IconButton
var _more: IconButton
var _sheet: PanelContainer
var _shade: ColorRect
var _name: LineEdit
var _past: Array[Draft] = []
var _before: Draft  # as it was when the finger came down, until something changes


func _ready() -> void:
	if id == "":
		draft = Draft.fresh()
		id = Mine.keep("", draft.to_text("new"))
	else:
		draft = Draft.from_text(Mine.text(id))
	Sound.set_tune("workshop")
	_board = EditorBoard.new()
	add_child(_board)
	_board.touched.connect(_on_touched)
	_back = IconButton.make("back", "Back to my puzzles", go_back)
	_play = IconButton.make("play", "Try it", _try)
	_undo = IconButton.make("undo", "Undo", undo, true)
	_smaller = IconButton.make("smaller", "Make this room smaller", func() -> void: _resize(-1))
	_bigger = IconButton.make("bigger", "Make this room bigger", func() -> void: _resize(1))
	_more = IconButton.make("more", "Name and house rules", _open_sheet)
	_words = Kit.label("", 26)
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate = Kit.plate([_words])
	_plate.accessibility_live = AccessibilityServer.LIVE_POLITE
	for part: Control in [_back, _play, _undo, _smaller, _bigger, _more, _plate]:
		add_child(part)
	for tool in TOOLS:
		_tiles[tool[0]] = _tile(tool[0], tool[1], func() -> void: _choose(tool[0]))
	for i in Draft.ROOMS.length():
		_tabs[Draft.ROOMS[i]] = _tile("tab " + Draft.ROOMS[i], "Room %s" % Draft.ROOMS[i] if i > 0 else "The big room", func() -> void: _show_room(Draft.ROOMS[i]))
	_make_sheet()
	resized.connect(_layout)
	_choose("wall")
	refresh()


func refresh() -> void:
	_board.shapes = Progress.shapes
	_board.calm = Progress.calm
	_changed()
	_layout()


## A block button with a picture of the thing on it.
func _tile(what: String, spoken: String, action: Callable) -> Button:
	var b := Button.new()
	b.tooltip_text = spoken
	b.accessibility_name = spoken
	b.toggle_mode = true
	Juice.button(b)
	b.pressed.connect(func() -> void:
		Sound.play("tap", -4.0)
		action.call())
	var tab := what.begins_with("tab ")
	var picture := Sample.make("wall" if what == "tab O" else what.replace("tab", "room"), Catalog.scheme_of(id))
	b.add_child(picture)
	b.draw.connect(func() -> void:
		var down := b.button_pressed
		var side := minf(b.size.x, b.size.y) * (0.5 if tab else 0.6)
		picture.size = Vector2(side, side)
		picture.visible = not tab or draft.sizes.has(what[4])
		if not picture.visible:  # a room there could be
			var c := b.size * 0.5 - Vector2(0, 0.0 if down else 5.0)
			b.draw_line(c - Vector2(15, 0), c + Vector2(15, 0), Palette.INK_SOFT, 7.0)
			b.draw_line(c - Vector2(0, 15), c + Vector2(0, 15), Palette.INK_SOFT, 7.0)
		picture.position = Vector2((b.size.x - side) * 0.5, (b.size.y - side) * 0.5 - (0.0 if down else 5.0))
		if down:
			b.draw_style_box(Kit.focus_ring(), Rect2(Vector2.ZERO, b.size)))
	add_child(b)
	return b


func _layout() -> void:
	var safe := Kit.safe_rect(self).grow(-20.0)
	var buttons := [_back, _play, _undo, _smaller, _bigger, _more]
	var step := minf(SMALL + 12.0, (safe.size.y - SMALL) / (buttons.size() - 1))
	for i in buttons.size():
		_put(buttons[i], Rect2(safe.position.x, safe.position.y + i * step, SMALL, SMALL))
	var tile := Kit.TOUCH
	var wide := tile * 4 + GAP * 3
	var right := safe.end.x - wide
	var low := safe.end.y - tile
	for i in Draft.ROOMS.length():
		var across := (wide - GAP * 4) / 5
		_put(_tabs[Draft.ROOMS[i]], Rect2(right + i * (across + GAP), low, across, tile))
	var top := low - 14.0 - tile * 4 - GAP * 3
	for i in TOOLS.size():
		_put(_tiles[TOOLS[i][0]], Rect2(right + (i % 4) * (tile + GAP), top + (i / 4) * (tile + GAP), tile, tile))
	_plate.position = Vector2(right, safe.position.y)
	Kit.set_wide(_plate, wide)
	var left_edge := safe.position.x + SMALL + 20.0
	_put(_board, Rect2(left_edge, safe.position.y, right - 20.0 - left_edge, safe.size.y))
	_shade.size = size
	_sheet.size = Vector2(minf(safe.size.x, 760.0), 0.0)
	_sheet.position = Vector2((size.x - _sheet.size.x) * 0.5, safe.position.y)
	queue_redraw()


func _put(control: Control, rect: Rect2) -> void:
	control.custom_minimum_size = Vector2.ZERO
	control.position = rect.position
	control.size = rect.size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.PAPER_DEEP)  # a workbench, not a board


func free_spot() -> Vector3:
	return Vector3(_plate.position.x, _plate.position.y, _plate.size.x)


# ---- choosing -------------------------------------------------------------------

func _choose(tool: String) -> void:
	_tool = tool
	for other: String in _tiles:
		_tiles[other].set_pressed_no_signal(other == tool)
		_tiles[other].queue_redraw()
	for line in TOOLS:
		if line[0] == tool:
			_say(line[1])


func _say(words: String) -> void:
	_words.text = words


func _show_room(name_of: String) -> void:
	if not draft.sizes.has(name_of):
		_remember()
		draft.add_room(name_of, 5)
	room = name_of
	_say("Inside the big room." if room == "O" else "Inside box %s." % room)
	_changed()


## Draw it as it is now, and keep it.
func _changed() -> void:
	if not draft.sizes.has(room):
		room = "O"
	Mine.keep(id, draft.to_text(id))
	var there := Array(Draft.ROOMS.split("")).filter(func(r: String) -> bool: return draft.sizes.has(r))
	_board.show_draft(LevelFile.build(LevelFile.parse(draft.to_text(id))[0]), there.find(room))
	for r: String in _tabs:
		_tabs[r].set_pressed_no_signal(r == room)
		_tabs[r].accessibility_name = "The big room" if r == "O" else "Room %s" % r if draft.sizes.has(r) else "Add room %s" % r
		_tabs[r].queue_redraw()
	if _past.size() > 100:
		_past.pop_front()
	_undo.disabled = _past.is_empty()
	_smaller.disabled = draft.sizes[room] <= (3 if room == "O" else 1)
	_bigger.disabled = draft.sizes[room] >= Draft.LARGEST


# ---- making ---------------------------------------------------------------------

func _remember() -> void:
	_past.push_back(draft.copy())


func undo() -> void:
	if _past.is_empty():
		return
	Sound.play("undo", -9.0)
	draft = _past.pop_back()
	_changed()


func _resize(by: int) -> void:
	Sound.play("tap", -4.0)
	_remember()
	draft.resize(room, draft.sizes[room] + by)
	_say("%d cells across." % draft.sizes[room])
	_changed()


func _on_touched(at: Vector2i, first: bool) -> void:
	if not first and not _tool in ["wall", "floor"]:
		return
	var cell := Vector3i(Draft.ROOMS.find(room), at.x, at.y)
	var thing := draft.thing_at(cell)
	if _tool.begins_with("room ") and thing and thing.kind in ["room", "twin"] and thing.room == _tool[5]:
		Sound.play("enter", -3.0)
		_show_room(thing.room)
		return
	if first:
		_before = draft.copy()
	var was := draft.to_text(id)
	var words := _apply(cell, thing)
	if _before and draft.to_text(id) != was:  # one undo takes back a whole line
		_past.push_back(_before)
		_before = null
	if words != "":
		_say(words)
	Sound.play("push" if first else "step", -8.0)
	_changed()
	if draft.to_text(id) != was:
		_board.set_down(at, first)


## Do what the chosen tool does to a cell. Returns something to say about it, or "".
func _apply(cell: Vector3i, thing: Draft.Thing) -> String:
	var box := thing and thing.kind in ["room", "twin"]
	if thing == null and draft.things.size() >= Draft.MOST_BOXES and (_tool in ["player", "block", "stubborn", "endless"] or _tool.begins_with("room ")):
		return "There is room for %d boxes, and that is all of them." % Draft.MOST_BOXES
	match _tool:
		"wall":
			draft.clear(cell)
			draft.walls[cell] = true
		"floor":
			draft.clear(cell)
		"goal", "goal @":
			var type := "@" if _tool == "goal @" else "*"
			if draft.goals.get(cell, "") == type:
				draft.goals.erase(cell)
			else:
				draft.walls.erase(cell)
				draft.goals[cell] = type
		"player":
			if box:
				thing.player = not thing.player
				return "You start as this box." if thing.player else "Now it is only a box."
			_make_way_for_player()
			draft.put("player", cell)
		"block", "stubborn":
			draft.put(_tool, cell)
		"flip":
			if not box:
				return "Only a box can be turned round."
			thing.flip = not thing.flip
			return "Left and right are swapped inside." if thing.flip else "It is the right way round again."
		"eyes":
			if not box and not (thing and thing.kind == "block"):
				return "Only a box or a block can have eyes."
			thing.eyes = not thing.eyes
			return "Lean on it when it cannot move, and you become it." if thing.eyes else "Nobody is at home in it now."
		"endless":
			var others := _boxed_rooms()
			if others.is_empty():
				return "Put in a box first. An endless way out needs one."
			var next: String = others[0]
			if thing and thing.kind == "endless":
				if others.find(thing.room) == others.size() - 1:
					draft.clear(cell, false)
					return "Taken away."
				next = others[others.find(thing.room) + 1]
			draft.put("endless", cell, next)
			return "An endless way out of %s ends here." % _called(next)
		"bottom":
			if thing == null or thing.kind != "room":
				return "Only a box can be the bottom of another one."
			var others := _boxed_rooms().filter(func(r: String) -> bool: return r != thing.room)
			var next := others.find(thing.bottom) + 1
			thing.bottom = others[next] if next < others.size() else ""
			return "Whoever falls into %s for ever lands in here." % _called(thing.bottom) if thing.bottom != "" else "It catches nobody now."
		_:
			draft.put("room", cell, _tool[5])
			if draft.thing_at(cell).kind == "twin":
				return "A twin: two boxes, one room inside."
	return ""


func _called(r: String) -> String:
	return "the big room" if r == "O" else "box " + r


## There can be two of the player. A third takes the place of the first.
func _make_way_for_player() -> void:
	var here := draft.things.filter(func(t: Draft.Thing) -> bool: return t.kind == "player")
	if here.size() >= 2:
		draft.things.erase(here[0])


## The rooms that have a box of their own.
func _boxed_rooms() -> Array:
	return Array(Draft.ROOMS.split("")).filter(func(r: String) -> bool: return draft.things.any(func(t: Draft.Thing) -> bool: return t.kind == "room" and t.room == r))


func _try() -> void:
	Sound.play("tap", -4.0)
	var ready_to_play := draft.copy()
	ready_to_play.tidy()
	var wrong := ready_to_play.trouble()
	if wrong != "":
		_say(wrong)
		Sound.play("nope", -8.0)
		Juice.refuse(_plate)
		return
	Mine.keep(id, ready_to_play.to_text(id))
	try_wanted.emit(id)


func go_back() -> bool:
	if _sheet.visible:
		_close_sheet()
		return true
	Sound.play("tap", -4.0)
	if draft.to_text(id) == Draft.fresh().to_text(id):
		Mine.remove(id)  # nothing was made
	left.emit()
	return true


# ---- its name and the house rules -------------------------------------------------

func _make_sheet() -> void:
	_shade = ColorRect.new()
	_shade.color = Color(Palette.INK, 0.55)
	_shade.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			_close_sheet())
	_sheet = PanelContainer.new()
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	_sheet.add_child(column)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	line.add_child(Kit.label("Name", 32, true))
	column.add_child(line)
	_name = LineEdit.new()
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.max_length = Draft.LONGEST_TITLE
	_name.select_all_on_focus = true  # the first thing typed takes the place of "My puzzle"
	_name.custom_minimum_size.y = Kit.TOUCH
	_name.accessibility_name = "Name of the puzzle"
	_name.text_submitted.connect(func(_to: String) -> void: _close_sheet())
	line.add_child(_name)
	column.add_child(Kit.label("House rules", 32, true))
	for rule: String in Catalog.HOUSE_RULES:
		var b := Button.new()
		b.toggle_mode = true
		b.text = Catalog.HOUSE_RULES[rule].trim_prefix("House rule: ").left(1).to_upper() + Catalog.HOUSE_RULES[rule].trim_prefix("House rule: ").substr(1)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = Kit.TOUCH
		b.set_meta("rule", rule)
		MenuOverlay.dress_switch(b)
		Juice.button(b)
		b.add_theme_font_size_override("font_size", 26)
		b.toggled.connect(func(on: bool) -> void:
			_remember()
			draft.rules.erase(rule)
			if on:
				draft.rules.push_back(rule)
			Sound.play("tap", -4.0)
			_changed())
		column.add_child(b)
	column.add_child(Kit.button("Done", _close_sheet, true))
	for part: Control in [_shade, _sheet]:
		part.hide()
		add_child(part)


func _open_sheet() -> void:
	Sound.play("tap", -4.0)
	_name.text = draft.title
	for b in _sheet.get_child(0).get_children():
		if b.has_meta("rule"):
			b.set_pressed_no_signal(draft.rules.has(b.get_meta("rule")))
			b.queue_redraw()
	_shade.show()
	_sheet.show()
	_layout()
	Juice.pop_in(_sheet, 0.0, 0.9)
	_sheet.get_child(0).get_child(-1).grab_focus.call_deferred(true)


func _close_sheet() -> void:
	_sheet.hide()
	_shade.hide()
	var wanted := " ".join(_name.text.strip_edges().split(" ", false))
	draft.title = wanted if wanted != "" else "My puzzle"
	_changed()
	_more.grab_focus.call_deferred(true)


func _unhandled_input(event: InputEvent) -> void:
	if paused or _sheet.visible or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and (event.keycode == KEY_Z or event.keycode == KEY_U):
		get_viewport().set_input_as_handled()
		undo()
