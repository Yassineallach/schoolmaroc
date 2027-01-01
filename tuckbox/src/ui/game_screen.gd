class_name GameScreen
extends WalkScreen
## One level being played: animation order, sound, hints, and the solved panel.

signal levels_wanted
signal next_wanted(world: int, index: int)
signal ending_wanted
signal change_wanted  # of a puzzle the player made

const TOAST_ROOM := 180.0
const LANDING := 0.3  # from opening a puzzle until the player lands in it
const LINGER := 0.3  # time to see the last box land before the panel comes
const GOAL_NOTES: Array[int] = [0, 2, 5, 7, 12]  # one higher for every goal. No thirds, so they fit every tune
const PATIENCE := 0.25  # a hint that takes longer than this says that it is being looked for

var world := 0
var index := 0
var own := {}  # a puzzle the player made. The world and index mean nothing then
var being_made := false  # it is being tried out, and the way back leads to the maker

var puzzle: Puzzle
var _title: Label
var _house_rule: Label
var _undo: IconButton
var _redo: IconButton
var _restart: IconButton
var _menu: IconButton
var _hint: IconButton
var _solved_box: PanelContainer
var _covered := 0
var _guide: Guide  # looking for a hint
var _guide_for := 0.0
var _hint_box: PanelContainer
var _hint_words: Label
var _hint_go: Button
var _hint_ad: Button
var _hint_do := Callable()  # what the button under the hint does
var _route := ""  # moves the game is making for the player
var _whole := ""  # the moves from here to the end, while they are on offer
var _whole_paid := false  # an ad was watched for them during this visit
var _style := ""  # that the board is drawn in
var _runs_before := 0  # finished worlds, before this puzzle was solved
var _run_done := false  # it was the last main level of its world
var _leaning := -1  # the way that was last found shut
var _helped_at := 0  # how many places were remembered after the last move the game made


func _ready() -> void:
	_dress()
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
	_hint = IconButton.make("hint", "Hint", hint)
	for button in [_undo, _redo, _restart, _menu, _hint]:
		add_child(button)
	_hint_words = Kit.label("", 28)
	_hint_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_go = Kit.button("", func() -> void: _hint_do.call())
	_hint_ad = Kit.button("", _see_it_all)
	_hint_ad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_ad.add_theme_font_size_override("font_size", 24)  # two lines, above the arrow buttons
	for state in ["normal", "hover", "pressed"]:
		var tight: StyleBox = Kit.theme().get_stylebox(state, "Button").duplicate()
		tight.content_margin_left = 10
		tight.content_margin_right = 10
		_hint_ad.add_theme_stylebox_override(state, tight)
	_hint_ad.hide()
	_hint_box = Kit.plate([_hint_words, _hint_go, _hint_ad], 12)
	_hint_box.accessibility_live = AccessibilityServer.LIVE_POLITE
	_hint_box.hide()
	add_child(_hint_box)
	_solved_box = Kit.plate([], 18)
	add_child(_solved_box)
	_solved_box.resized.connect(_center_solved)
	_plate.resized.connect(_place_hint)
	resized.connect(_layout)
	open_level()


## Put up a board in the style that is wanted, in place of the one there is.
func _dress() -> void:
	var old := board
	_style = Dress.style_of(level())
	board = Dress.board(_style)
	add_child(board)
	move_child(board, 0)
	board.settled.connect(_on_settled)
	if old:
		board.show_puzzle(puzzle)
		board.point_at(old.pointed)
		old.queue_free()


func _exit_tree() -> void:
	_drop_hint()


func level() -> Dictionary:
	return own if not own.is_empty() else Catalog.levels(world)[index]


func open_level() -> void:
	puzzle = LevelFile.build(level())
	var held := Progress.held_place(puzzle.id, puzzle.stamp())
	if puzzle.can_resume(held):
		puzzle.resume(held, Progress.held_moves(puzzle.id))
		_helped_at = 1 if Progress.held_with_help(puzzle.id) else 0
	done = false
	_queued = -1
	_covered = puzzle.covered_count()
	board.show_puzzle(puzzle)
	_title.text = level().title if not own.is_empty() else "%s %s" % [Catalog.WORLDS[world].name, Catalog.level_name(world, index)]
	_solved_box.hide()
	_pick_tune()
	refresh()
	get_tree().create_timer(LANDING).timeout.connect(_land)


func _land() -> void:
	if not done and not paused:
		board.greet()


## Falling out of the world takes its tune away too.
func _pick_tune() -> void:
	Sound.set_tune("void" if puzzle.in_void() else Catalog.tune(world) if own.is_empty() else "workshop")


## Read the settings again.
func refresh() -> void:
	if Dress.style_of(level()) != _style and not done:
		board.finish_now()
		if not done:
			_dress()
	tune_board()
	board.apart = Progress.apart
	board.grid = Progress.grid
	_refresh()
	_layout()  # after what comes and goes, since the hint sits below the title
	if _route != "" and not board.is_animating():
		_follow()  # the menu came in between


func hold_place() -> void:
	if not own.is_empty():
		return  # the place in one of the game's own puzzles is still held
	if done or puzzle.move_count() == 0:
		Progress.drop_place()
	else:
		Progress.hold_place(puzzle.id, puzzle.snapshot(), puzzle.move_count(), was_helped(), puzzle.stamp())


# ---- layout ---------------------------------------------------------------------

## The board fills the screen, with the room being played in the middle. Undo, redo and
## restart sit under the left thumb.
func _layout() -> void:
	var side := lay_out_board()
	var safe := Kit.safe_rect(self).grow(-20.0)
	_plate.position = side.position
	Kit.fit(_title, 40, side.size.x - 28.0)
	Kit.set_wide(_plate, side.size.x)
	Kit.set_wide(_hint_box, side.size.x)
	_place_hint()
	put(_menu, Rect2(safe.position, Vector2(SMALL, SMALL)))
	put(_hint, Rect2(safe.position + Vector2(0, SMALL + GAP), Vector2(SMALL, SMALL)))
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


func _place_hint() -> void:
	_hint_box.position = _plate.position + Vector2(0, _plate.size.y + GAP if _plate.visible else 0.0)


func free_spot() -> Vector3:
	var spot := super()
	if _hint_box.visible:
		spot.y = _hint_box.position.y + _hint_box.size.y + GAP
	return spot


func _act(action: String, echo: bool) -> void:
	match action:
		"undo": undo()
		"redo": redo()
		"restart":
			if not echo:
				restart()
		"hint":
			if not echo:
				hint()


func _pad_button(button: JoyButton, echo: bool) -> bool:
	if button == JOY_BUTTON_BACK:
		go_back()
		return false
	var action := Keys.action_for(button, true)
	_act(action, echo)
	return action in ["undo", "redo"]


func _controls_changed() -> void:
	_refresh()


func go_back() -> bool:
	if being_made:
		change_wanted.emit()
	else:
		levels_wanted.emit()
	return true


# ---- play -----------------------------------------------------------------------

func _press(d: int, fresh := true) -> void:
	if done or paused:
		return
	if not fresh and d == _leaning and not board.is_animating():
		return  # still held against what did not give way: once is enough
	_drop_hint()
	if board.is_animating():
		_queued = d
		return
	_walk(d)


func _walk(d: int) -> void:
	var was := puzzle.snapshot()
	var outcome := puzzle.step(d)
	if outcome == null:
		_leaning = d
		board.bump(d)
		Sound.play("bump", -8.0)
		Progress.buzz(8, 0.25)
		return
	_leaning = -1
	board.play(outcome, d)
	Achievements.stepped(puzzle, outcome, was)
	if outcome.infinite_exit or outcome.infinite_enter:
		Sound.play("endless")
		Sound.play("boom", -3.0)
		Progress.buzz(60, 0.6)
	elif outcome.swallowed:
		Sound.play("eat")
		Sound.play("boom", -9.0)
		Progress.buzz(35, 0.5)
	elif outcome.possessed:
		Sound.play("cover", -4.0)
		Sound.play("shine", -10.0)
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
		Sound.play("cover", -6.0 + minf(covered, 4.0), GOAL_NOTES[mini(covered, GOAL_NOTES.size()) - 1])
		Progress.buzz(18)
	_covered = covered
	_pick_tune()
	_refresh()
	if puzzle.is_solved() and not done:
		_finish()
	elif _queued >= 0:
		var d := _queued
		_queued = -1
		_press(d)
	elif _route != "" and not paused:
		_follow()


func undo() -> void:
	_travel_back(puzzle.undo)


func redo() -> void:
	_travel_back(puzzle.redo)


func restart() -> void:
	_travel_back(puzzle.restart, "rewind")


func _travel_back(change: Callable, sound := "undo") -> void:
	if done or paused:
		return
	_drop_hint()
	_queued = -1
	board.finish_now()
	if done:
		return  # that was the last move, and it has just been solved
	var before := puzzle.snapshot()
	if not change.call():
		return
	_leaning = -1
	Sound.play(sound, -9.0)
	board.play_from(before)
	_covered = puzzle.covered_count()
	_pick_tune()
	_refresh()


func _refresh() -> void:
	var words := "\n".join(level().rules.map(func(rule: String) -> String: return Catalog.HOUSE_RULES[rule]))
	if words == "" and not Progress.arrows and not Progress.has_solved_any():
		words = "Move with the stick or the arrows. %s takes a move back." % Keys.words_for("undo", true) if by_pad else "Swipe anywhere to move. Leave your finger down to keep going."
	_house_rule.text = words
	_house_rule.visible = words != ""
	_undo.disabled = not puzzle.can_undo()
	_redo.disabled = not puzzle.can_redo()
	_restart.disabled = not puzzle.can_undo()
	_hint.disabled = level().solution == ""  # a puzzle from somebody else that nobody has solved
	for button in [_undo, _redo, _restart, _menu, _hint]:
		button.visible = not done
	for button in _pad:
		button.visible = Progress.arrows and not done
	_plate.visible = not done and not (_hint_box.visible and Progress.arrows)  # there is no room for both


# ---- hints ----------------------------------------------------------------------

## Point at what comes next. Asked again, make the moves.
func hint() -> void:
	if done or paused or _hint.disabled or _guide or _route != "":
		return
	if _hint_box.visible:
		_hint_do.call()
		return
	_queued = -1
	board.finish_now()
	if done:
		return
	_guide_for = 0.0
	_guide = Guide.new(level(), puzzle)
	_guide.start()


func _process(delta: float) -> void:
	super(delta)
	_offer_ad()
	if _guide == null:
		return
	_guide_for += delta
	if _guide.is_ready():
		_guide.finish()
		var answer := _guide
		_guide = null
		_tell(answer)
	elif _guide_for > PATIENCE and not _hint_box.visible:
		_say("Looking for a way on.", "", Callable())


func _tell(answer: Guide) -> void:
	if answer.found == Guide.Found.WAY:
		var stretch := Guide.next_stretch(puzzle, answer.way)
		board.point_at(stretch.box)
		Sound.play("shine", -14.0)
		_say(Guide.words(stretch), "Show me", _play_out.bind(stretch.moves))
		if own.is_empty() and stretch.moves != answer.way:
			_whole = answer.way
			_offer_ad()
		return
	board.shake_head()
	Sound.play("nope", -8.0)
	var words := "It can no longer be solved from here." if answer.found == Guide.Found.DEAD_END else "I found no way on from here."
	if answer.back == 0:
		_say(words, "", Callable())
		return
	var moves := answer.back
	var where := "the start" if moves == puzzle.past().size() else "1 move ago" if moves == 1 else "%d moves ago" % moves
	_say("%s The last good place was %s." % [words, where], "Go back there", func() -> void:
		_travel_back(func() -> bool:
			for i in moves:
				puzzle.undo()
			return true, "rewind"))


func _say(words: String, button: String, then: Callable) -> void:
	_hint_words.text = words
	_hint_go.text = button
	_hint_go.visible = button != ""
	_hint_do = then
	Kit.fit(_hint_go, 32, _side.size.x - 84.0)
	if _hint_box.visible:
		Juice.nudge(_hint_box, 1.03)
	else:
		_hint_box.show()
		Juice.slide_in(_hint_box, Vector2(40, 0))
	_refresh()
	Kit.set_wide(_hint_box, _side.size.x)
	_place_hint()


## The button for the whole solution is there only while it can keep its promise.
func _offer_ad() -> void:
	var on_offer := _whole != "" and (_whole_paid or Ads.can_watch("full_solution"))
	if on_offer == _hint_ad.visible:
		return
	_hint_ad.text = "Show the whole solution" if _whole_paid else "Watch an ad: see the whole solution"
	_hint_ad.visible = on_offer
	Kit.set_wide(_hint_box, _side.size.x)


func _see_it_all() -> void:
	var moves := _whole
	if moves == "":
		return  # hiding a button while it is being tapped presses it again
	if _whole_paid:
		_play_out(moves)
		return
	Ads.watch("full_solution", func() -> void:
		_whole_paid = true
		if _whole == moves:
			_play_out(moves), _on_ad_gone)


func _on_ad_gone() -> void:
	if not _whole_paid and _hint_box.visible:
		_hint_words.text = "The ad did not play to its end, so the whole solution stays hidden."
		Juice.refuse(_hint_words)


func _play_out(moves: String) -> void:
	_drop_hint()
	_route = moves
	_follow()


func _drop_hint() -> void:
	_route = ""
	_whole = ""
	_hint_ad.hide()
	if _hint_box.visible:
		_hint_box.hide()
		_plate.visible = not done
	board.point_at(-1)
	if _guide:
		_guide.finish()
		_guide = null


func _follow() -> void:
	var d := Puzzle.DIR_NAMES.find(_route[0])
	_route = _route.substr(1)
	_walk(d)
	_helped_at = puzzle.past().size()


## Whether the game made some of the moves since the start.
func was_helped() -> bool:
	return _helped_at > puzzle.begun_at()


# ---- the end of it --------------------------------------------------------------

func _finish() -> void:
	done = true
	release_all()
	_drop_hint()
	var best := 0
	var first_time := own.is_empty() and not Progress.is_solved(puzzle.id)
	if own.is_empty():
		best = Progress.best(puzzle.id)
		_runs_before = Catalog.finished_worlds()
		Progress.mark_solved(puzzle.id, puzzle.move_count(), was_helped())
		_run_done = Catalog.finished_worlds() > _runs_before
		Ads.round_done()
	else:
		Mine.solved(own, puzzle.route())
	Achievements.review()
	var whole := own.is_empty() and Catalog.is_complete(world)
	var big := _run_done or whole and first_time
	Sound.play("world" if big else "solve")
	Sound.play("puff", -7.0)
	if big:
		Sound.play("boom", -6.0)
	Progress.buzz(90 if big else 40, 0.6 if big else 0.4)
	board.celebrate(big)
	_refresh()
	var column := _solved_box.get_child(0)
	for child in column.get_children():
		column.remove_child(child)
		child.queue_free()
	var words := Kit.solved_in(puzzle.move_count())
	if whole:
		words = "All of %s is solved" % Catalog.WORLDS[world].name
	var line := Kit.label(words, 38, true)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(line)
	var praise := _praise(best)
	if praise != "":
		var extra := Kit.label(praise, 28)
		extra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(extra)
		Juice.pop_in(extra, LINGER + 0.75, 0.6)
		Sound.play_later(LINGER + 0.8, "shine", -9.0)
	if own.is_empty() and not whole:
		_add_progress(column, first_time)
	var first := _ways_from_own() if not own.is_empty() else _ways_on()
	_solved_box.show()
	_layout()
	Juice.pop_in(_solved_box, LINGER, 0.75)
	if not whole:
		Juice.count(line, puzzle.move_count(), func(n: int) -> void: line.text = Kit.counted(n, puzzle.move_count()), LINGER + 0.1)
	Juice.breathe(first)
	first.grab_focus.call_deferred(true)


## Something true and good about the number of moves, or nothing.
func _praise(best: int) -> String:
	if not own.is_empty() or was_helped():
		return ""
	if puzzle.move_count() == level().solution.length():
		return "It cannot be done in fewer."
	if best > 0 and puzzle.move_count() < best:
		return "%d fewer than before." % (best - puzzle.move_count())
	return ""


## How far along this world is, with one more if this was the first time.
func _add_progress(column: Control, first_time: bool) -> void:
	var side := Catalog.is_side(world, index)
	var now := Catalog.solved_count(world, side)
	var all := Catalog.levels(world).size() - Catalog.main_count(world) if side else Catalog.main_count(world)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var bar := GoalBar.make(now - 1 if first_time else now, now, all, Catalog.color(world))
	row.add_child(bar)
	row.add_child(Kit.label("%d of %d%s" % [now, all, " extras" if side else ""], 26))
	column.add_child(row)
	bar.fill(LINGER + 0.45)


## On along the path. The last main level leads to the next world, with the extras on offer,
## and the last lesson of all leads to the ending.
func _ways_on() -> Button:
	var here := index + 1 < Catalog.levels(world).size() and Catalog.is_level_open(world, index + 1)
	var onward := world + 1 < Catalog.WORLDS.size() and Catalog.is_world_open(world + 1)
	var path_ends := here and Catalog.is_side(world, index + 1) and not Catalog.is_side(world, index)
	var forward: Button
	if Vector2i(world, index) == Catalog.last_lesson():
		forward = _way("Now walk out", ending_wanted.emit, true)
	elif here and not (path_ends and onward):
		forward = _way("Next puzzle", _leave.bind(next_wanted.emit.bind(world, index + 1)), true)
	elif onward:
		forward = _way("On to %s" % Catalog.WORLDS[world + 1].name, _leave.bind(next_wanted.emit.bind(world + 1, 0)), true)
	if forward and path_ends and onward:
		_way("Try the extras", _leave.bind(next_wanted.emit.bind(world, index + 1)), false)
	var levels := _way("Choose a level", _leave.bind(levels_wanted.emit), forward == null)
	return forward if forward else levels


## Out of a solved puzzle, by one of the buttons. This is where an ad may come in between.
func _leave(on: Callable) -> void:
	Ads.between_puzzles(_runs_before, _run_done, on)


func _ways_from_own() -> Button:
	var back := _way("My puzzles", levels_wanted.emit, true)
	if Mine.is_own(own.id):
		_way("Change it", change_wanted.emit, false)
	return back


func _way(text: String, then: Callable, main: bool) -> Button:
	var button := Kit.button(text, func() -> void: then.call(), main)
	_solved_box.get_child(0).add_child(button)
	return button
