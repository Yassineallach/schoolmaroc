class_name GameScreen
extends Control
## One level being played: input, animation order, sound, and the solved panel.

signal menu_wanted
signal levels_wanted
signal next_wanted(world: int, index: int)

const SWIPE := 56.0  # 28 dp of finger travel per step
const FIRST_REPEAT := 0.25
const NEXT_REPEAT := 0.13

var world := 0
var index := 0
var paused := false

var puzzle: Puzzle
var board: BoardView
var _title: Label
var _house_rule: Label
var _pad: Array[IconButton] = []
var _undo: IconButton
var _redo: IconButton
var _restart: IconButton
var _menu: IconButton
var _solved_box: VBoxContainer
var _queued := -1
var _done := false
var _covered := 0
var _thumbs := {}  # touch index -> pad direction
var _swipes := {}  # touch index -> where the current stroke started
var _held_dir := -1
var _held_for := 0.0


func _ready() -> void:
	board = BoardView.new()
	add_child(board)
	board.settled.connect(_on_settled)
	_title = Kit.label("", 40, true)
	add_child(_title)
	_house_rule = Kit.label("", 28)
	_house_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_house_rule)
	for d in 4:
		var button := IconButton.make(["up", "right", "down", "left"][d], ["Move up", "Move right", "Move down", "Move left"][d], _press.bind(d))
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE  # touches are read in _input
		add_child(button)
		_pad.push_back(button)
	_undo = IconButton.make("undo", "Undo", undo, true)
	_redo = IconButton.make("redo", "Redo", redo, true)
	_restart = IconButton.make("restart", "Start this puzzle again", restart)
	_menu = IconButton.make("menu", "Menu", func() -> void: menu_wanted.emit())
	for button in [_undo, _redo, _restart, _menu]:
		add_child(button)
	_solved_box = VBoxContainer.new()
	_solved_box.add_theme_constant_override("separation", 18)
	_solved_box.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(_solved_box)
	resized.connect(_layout)
	open_level()


func open_level() -> void:
	var level: Dictionary = Catalog.levels(world)[index]
	puzzle = LevelFile.build(level)
	var held := Progress.held_place(level.id)
	if puzzle.can_resume(held):
		puzzle.resume(held)
	_done = false
	_queued = -1
	_covered = puzzle.covered_count()
	apply_settings()
	board.show_puzzle(puzzle)
	_title.text = "%s %s" % [Catalog.WORLDS[world].name, Catalog.level_name(world, index)]
	_house_rule.text = "\n".join(level.rules.map(func(rule: String) -> String: return Catalog.HOUSE_RULES[rule]))
	_solved_box.hide()
	Sound.set_mood(Catalog.WORLDS[world].mood)
	_layout()
	_refresh()


func apply_settings() -> void:
	board.shapes = Progress.shapes
	board.calm = Progress.calm
	board.queue_redraw()


func hold_place() -> void:
	if _done or puzzle.move_count() == 0:
		Progress.drop_place()
	else:
		Progress.hold_place(puzzle.id, puzzle.snapshot())


# ---- layout ---------------------------------------------------------------------

## Board in the middle, arrows under the right thumb, the other actions under the left.
func _layout() -> void:
	var safe := Kit.safe_rect(self).grow(-20.0)
	var gap := 12.0
	var key := clampf((safe.size.y - 220.0) / 3.0, Kit.TOUCH, 136.0)
	var pad := Vector2.ONE * (key * 3 + gap * 2)
	var side := Rect2(safe.end.x - pad.x, safe.position.y, pad.x, safe.size.y)
	_title.position = side.position
	_title.size = Vector2(side.size.x, 50)
	_house_rule.position = side.position + Vector2(0, 62)
	_house_rule.size = Vector2(side.size.x, 120)
	_put_pad(side.end - pad, key, gap)
	var small := 104.0
	_put(_menu, Rect2(safe.position, Vector2(small, small)))
	var low := [_undo, _redo, _restart]
	for i in low.size():
		_put(low[i], Rect2(safe.position.x, safe.end.y - small - i * (small + gap), small, small))
	board.position = Vector2(safe.position.x + small + 24.0, 0)
	board.size = Vector2(side.position.x - 24.0 - board.position.x, size.y)
	_solved_box.position = side.position
	_solved_box.size = side.size


func _put_pad(at: Vector2, key: float, gap: float) -> void:
	var cells := [Vector2(1, 0), Vector2(2, 1), Vector2(1, 2), Vector2(0, 1)]
	for d in 4:
		_put(_pad[d], Rect2(at + cells[d] * (key + gap), Vector2(key, key)))


func _put(control: Control, rect: Rect2) -> void:
	control.custom_minimum_size = Vector2.ZERO
	control.position = rect.position
	control.size = rect.size


# ---- input ----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if paused or not is_visible_in_tree():
		return
	if event is InputEventKey:
		_on_key(event)
	elif event is InputEventScreenTouch:
		if event.pressed:
			var d := _pad_at(event.position)
			if d >= 0:
				_thumbs[event.index] = d
				_pad[d].thumb_down = true
				_hold(d)
				_press(d)
			elif board.get_rect().has_point(event.position):
				_swipes[event.index] = event.position
		else:
			_swipes.erase(event.index)
			_release(event.index)
	elif event is InputEventScreenDrag:
		if _swipes.has(event.index):
			var travel: Vector2 = event.position - _swipes[event.index]
			if maxf(absf(travel.x), absf(travel.y)) >= SWIPE:
				_swipes[event.index] = event.position
				_press((1 if travel.x > 0 else 3) if absf(travel.x) > absf(travel.y) else (2 if travel.y > 0 else 0))
		elif _thumbs.has(event.index):
			# A thumb may slide from one arrow to another without lifting.
			var d := _pad_at(event.position)
			if d >= 0 and d != _thumbs[event.index]:
				_release(event.index)
				_thumbs[event.index] = d
				_pad[d].thumb_down = true
				_hold(d)
				_press(d)


func _on_key(event: InputEventKey) -> void:
	var d := -1
	match event.physical_keycode if event.physical_keycode else event.keycode:
		KEY_UP, KEY_W: d = 0
		KEY_RIGHT, KEY_D: d = 1
		KEY_DOWN, KEY_S: d = 2
		KEY_LEFT, KEY_A: d = 3
		KEY_Z, KEY_U:
			if event.pressed: undo()
		KEY_Y:
			if event.pressed: redo()
		KEY_R:
			if event.pressed and not event.echo: restart()
		_: return
	if d < 0:
		return
	if _done:
		return  # arrows move between the buttons of the solved panel
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	if event.pressed:
		_hold(d)
		_press(d)
	elif _held_dir == d:
		_held_dir = -1


func _pad_at(point: Vector2) -> int:
	if _done:
		return -1
	for d in 4:
		if _pad[d].get_rect().grow(6.0).has_point(point):
			return d
	return -1


func _release(touch: int) -> void:
	if not _thumbs.has(touch):
		return
	var d: int = _thumbs[touch]
	_thumbs.erase(touch)
	if not _thumbs.values().has(d):
		_pad[d].thumb_down = false
		if _held_dir == d:
			_held_dir = -1


func release_all() -> void:
	for touch in _thumbs.keys():
		_release(touch)
	_swipes.clear()
	_held_dir = -1
	_queued = -1


func _hold(d: int) -> void:
	_held_dir = d
	_held_for = -FIRST_REPEAT


func _process(delta: float) -> void:
	if _held_dir < 0 or paused or _done:
		return
	_held_for += delta
	if _held_for >= NEXT_REPEAT:
		_held_for = 0.0
		if not board.is_animating():
			_press(_held_dir)


# ---- play -----------------------------------------------------------------------

func _press(d: int) -> void:
	if _done or paused:
		return
	if board.is_animating():
		_queued = d
		return
	var outcome := puzzle.step(d)
	if outcome == null:
		board.bump(d)
		Sound.play("bump", -8.0)
		return
	board.play(outcome, d)
	if outcome.infinite_exit or outcome.infinite_enter:
		Sound.play("endless")
		Progress.buzz(60)
	elif outcome.swallowed:
		Sound.play("eat")
		Progress.buzz(35)
	elif outcome.possessed:
		Sound.play("cover", -4.0)
		Progress.buzz(20)
	elif outcome.entered:
		Sound.play("enter", -3.0)
	elif outcome.exited:
		Sound.play("exit", -3.0)
	elif outcome.pushed:
		Sound.play("push", -4.0)
		Progress.buzz(12)
	else:
		Sound.play("step", -10.0)


func _on_settled() -> void:
	var covered := puzzle.covered_count()
	if covered > _covered and not puzzle.is_solved():
		Sound.play("cover", -6.0)
	_covered = covered
	_refresh()
	if puzzle.is_solved() and not _done:
		_finish()
	elif _queued >= 0:
		var d := _queued
		_queued = -1
		_press(d)


func undo() -> void:
	_travel_back(puzzle.undo)


func redo() -> void:
	_travel_back(puzzle.redo)


func restart() -> void:
	_travel_back(puzzle.restart)


func _travel_back(change: Callable) -> void:
	if _done or paused:
		return
	board.finish_now()
	_queued = -1
	var before := puzzle.snapshot()
	if not change.call():
		return
	Sound.play("undo", -9.0)
	board.play_from(before)
	_refresh()


func _refresh() -> void:
	_undo.disabled = not puzzle.can_undo()
	_redo.disabled = not puzzle.can_redo()
	_restart.disabled = not puzzle.can_undo()
	for button in [_undo, _redo, _restart, _menu]:
		button.visible = not _done
	for button in _pad:
		button.visible = not _done
	_house_rule.visible = not _done


func _finish() -> void:
	_done = true
	release_all()
	Progress.mark_solved(puzzle.id, puzzle.move_count())
	Sound.play("solve")
	Progress.buzz(40)
	board.celebrate()
	_refresh()
	for child in _solved_box.get_children():
		child.queue_free()
	var whole := Catalog.is_complete(world)
	var words := "Solved in %d moves" % puzzle.move_count()
	if whole:
		words = "All of %s is solved" % Catalog.WORLDS[world].name
	var line := Kit.label(words, 38, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_solved_box.add_child(line)
	# On along the path. The last main level leads to the next world, with the extras on offer.
	var here := index + 1 < Catalog.levels(world).size() and Catalog.is_level_open(world, index + 1)
	var onward := world + 1 < Catalog.WORLDS.size() and Catalog.is_world_open(world + 1)
	var path_ends := here and Catalog.is_side(world, index + 1) and not Catalog.is_side(world, index)
	var forward: Button
	if here and not (path_ends and onward):
		forward = _way_on("Next puzzle", world, index + 1, true)
	elif onward:
		forward = _way_on("On to %s" % Catalog.WORLDS[world + 1].name, world + 1, 0, true)
		if path_ends:
			_way_on("Try the extras", world, index + 1, false)
	var levels := Kit.button("Choose a level", func() -> void: levels_wanted.emit(), forward == null)
	_solved_box.add_child(levels)
	_solved_box.show()
	(forward if forward else levels).grab_focus.call_deferred(true)


func _way_on(text: String, to_world: int, to_index: int, main: bool) -> Button:
	var button := Kit.button(text, func() -> void: next_wanted.emit(to_world, to_index), main)
	_solved_box.add_child(button)
	return button
