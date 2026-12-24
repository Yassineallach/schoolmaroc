class_name GameScreen
extends WalkScreen
## One level being played: animation order, sound, and the solved panel.

signal levels_wanted
signal next_wanted(world: int, index: int)

const TOAST_ROOM := 180.0

var world := 0
var index := 0

var puzzle: Puzzle
var _title: Label
var _house_rule: Label
var _undo: IconButton
var _redo: IconButton
var _restart: IconButton
var _menu: IconButton
var _solved_box: PanelContainer
var _covered := 0


func _ready() -> void:
	board = BoardView.new()
	add_child(board)
	board.settled.connect(_on_settled)
	_title = Kit.label("", 40, true)
	_house_rule = Kit.label("", 28)
	_house_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate = Kit.plate([_title, _house_rule])
	add_child(_plate)
	add_pad()
	_undo = IconButton.make("undo", "Undo", undo, true)
	_redo = IconButton.make("redo", "Redo", redo, true)
	_restart = IconButton.make("restart", "Start this puzzle again", restart)
	_menu = IconButton.make("menu", "Menu", func() -> void: menu_wanted.emit())
	for button in [_undo, _redo, _restart, _menu]:
		add_child(button)
	_solved_box = Kit.plate([], 18)
	add_child(_solved_box)
	_solved_box.resized.connect(_center_solved)
	resized.connect(_layout)
	open_level()


func open_level() -> void:
	var level: Dictionary = Catalog.levels(world)[index]
	puzzle = LevelFile.build(level)
	var held := Progress.held_place(level.id)
	if puzzle.can_resume(held):
		puzzle.resume(held)
	done = false
	_queued = -1
	_covered = puzzle.covered_count()
	board.show_puzzle(puzzle)
	_title.text = "%s %s" % [Catalog.WORLDS[world].name, Catalog.level_name(world, index)]
	_solved_box.hide()
	_pick_tune()
	refresh()


## Falling out of the world takes its tune away too.
func _pick_tune() -> void:
	Sound.set_tune("void" if puzzle.in_void() else Catalog.tune(world))


## Read the settings again.
func refresh() -> void:
	board.shapes = Progress.shapes
	board.calm = Progress.calm
	_layout()
	_refresh()


func hold_place() -> void:
	if done or puzzle.move_count() == 0:
		Progress.drop_place()
	else:
		Progress.hold_place(puzzle.id, puzzle.snapshot())


# ---- layout ---------------------------------------------------------------------

## The board fills the screen, with the room being played in the middle. Undo, redo and
## restart sit under the left thumb.
func _layout() -> void:
	var side := lay_out_board()
	var safe := Kit.safe_rect(self).grow(-20.0)
	_plate.position = side.position
	Kit.fit(_title, 40, side.size.x - 28.0)
	Kit.set_wide(_plate, side.size.x)
	put(_menu, Rect2(safe.position, Vector2(SMALL, SMALL)))
	var low := [_undo, _redo, _restart]
	for i in low.size():
		put(low[i], Rect2(safe.position.x, safe.end.y - SMALL - i * (SMALL + GAP), SMALL, SMALL))
	for line: Control in _solved_box.get_child(0).get_children():
		if line is Button:
			Kit.fit(line, 36 if line.theme_type_variation == "Primary" else 32, side.size.x - 84.0)
	_solved_box.position.x = side.position.x
	Kit.set_wide(_solved_box, side.size.x)
	_center_solved()


func _center_solved() -> void:
	# In the middle, but with room for a Toast above it where there is any.
	var low := size.y - _solved_box.size.y
	_solved_box.position.y = maxf(0.0, maxf(low * 0.5, minf(TOAST_ROOM, low - 20.0)))


func _other_key(code: Key, echo: bool) -> void:
	match code:
		KEY_Z, KEY_U: undo()
		KEY_Y: redo()
		KEY_R:
			if not echo:
				restart()


func _pad_button(button: JoyButton, echo: bool) -> bool:
	match button:
		JOY_BUTTON_B, JOY_BUTTON_LEFT_SHOULDER: undo()
		JOY_BUTTON_RIGHT_SHOULDER: redo()
		JOY_BUTTON_Y:
			if not echo:
				restart()
			return false
		JOY_BUTTON_BACK:
			levels_wanted.emit()
			return false
		_: return false
	return true


func _controls_changed() -> void:
	_refresh()


# ---- play -----------------------------------------------------------------------

func _press(d: int, _fresh := true) -> void:
	if done or paused:
		return
	if board.is_animating():
		_queued = d
		return
	var was := puzzle.snapshot()
	var outcome := puzzle.step(d)
	if outcome == null:
		board.bump(d)
		Sound.play("bump", -8.0)
		return
	board.play(outcome, d)
	Achievements.stepped(puzzle, outcome, was)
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
	_pick_tune()
	_refresh()
	if puzzle.is_solved() and not done:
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
	if done or paused:
		return
	board.finish_now()
	_queued = -1
	var before := puzzle.snapshot()
	if not change.call():
		return
	Sound.play("undo", -9.0)
	board.play_from(before)
	_pick_tune()
	_refresh()


func _refresh() -> void:
	var words := "\n".join(Catalog.levels(world)[index].rules.map(func(rule: String) -> String: return Catalog.HOUSE_RULES[rule]))
	if words == "" and not Progress.arrows and not Progress.has_solved_any():
		words = "Move with the stick or the arrows. B takes a move back." if by_pad else "Swipe anywhere to move. Leave your finger down to keep going."
	_house_rule.text = words
	_house_rule.visible = words != ""
	_undo.disabled = not puzzle.can_undo()
	_redo.disabled = not puzzle.can_redo()
	_restart.disabled = not puzzle.can_undo()
	for button in [_undo, _redo, _restart, _menu]:
		button.visible = not done
	for button in _pad:
		button.visible = Progress.arrows and not done
	_plate.visible = not done


func _finish() -> void:
	done = true
	release_all()
	Progress.mark_solved(puzzle.id, puzzle.move_count())
	Achievements.review()
	Sound.play("solve")
	Progress.buzz(40)
	board.celebrate()
	_refresh()
	var column := _solved_box.get_child(0)
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	var whole := Catalog.is_complete(world)
	var words := "Solved in %d moves" % puzzle.move_count()
	if whole:
		words = "All of %s is solved" % Catalog.WORLDS[world].name
	var line := Kit.label(words, 38, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(line)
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
	column.add_child(levels)
	_solved_box.show()
	_layout()
	(forward if forward else levels).grab_focus.call_deferred(true)


func _way_on(text: String, to_world: int, to_index: int, main: bool) -> Button:
	var button := Kit.button(text, func() -> void: next_wanted.emit(to_world, to_index), main)
	_solved_box.get_child(0).add_child(button)
	return button
