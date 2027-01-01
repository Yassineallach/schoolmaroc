extends SceneTree
## Checks what answers to the player: that it shows, that it ends, that it never holds the
## player up, and that "Less movement" leaves it out.
##   xvfb-run godot --path . --script tests/juice.gd

var _ran := 0
var _bad := 0
var _main: Control
var _progress: Node
var _catalog: GDScript


func _initialize() -> void:
	_run.call_deferred()


func _check(what: String, right: bool) -> void:
	_ran += 1
	if not right:
		_bad += 1
		print("  FAIL: ", what)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _run() -> void:
	create_timer(58.0).timeout.connect(func() -> void:
		print("out of time")
		quit(1))
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_size(Vector2i(892, 412))
	_catalog = load("res://src/core/catalog.gd")
	_progress = root.get_node("Progress")
	_progress.path = "user://test_juice_%d.cfg" % OS.get_process_id()
	_progress._solved = {}
	_progress._resume = {}
	_progress._earned = {}
	_progress.calm = false
	_progress.open_all = false
	_pool()
	_takes()
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(0.5)
	await _buttons()
	await _map_news()
	await _moves()
	await _solving()
	await _menu()
	await _calm()
	print("%d checks, %d failed" % [_ran, _bad])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_progress.path))
	quit(1 if _bad else 0)


func _pool() -> void:
	var sparks: Control = load("res://src/game/sparks.gd").new()
	root.add_child(sparks)
	_check("nothing flies, nothing runs", not sparks.is_processing() and sparks.count() == 0)
	for again in 5:
		for i in 60:
			sparks.burst(-1, Vector2(50, 50), 12, 4.0, 100.0, [Color.RED])
		_check("there is a limit to what flies", sparks.count() == sparks.MOST and sparks._pieces.size() == sparks.MOST)
		for i in 60:
			sparks._process(0.05)
		_check("everything comes down, and it goes to sleep", sparks.count() == 0 and not sparks.is_processing())
	_check("and the same pieces were used each time", sparks._pieces.size() == sparks.MOST)
	sparks.free()


func _takes() -> void:
	var sound := root.get_node("Sound")
	var last := -1
	var same := 0
	for i in 40:
		sound.play("step")
		if sound._last_take["step"] == last:
			same += 1
		last = sound._last_take["step"]
	_check("no step sounds twice in a row", same == 0)
	_check("a long row of steps gets quieter, to a point", is_equal_approx(sound._tired("step"), 5.0))
	_check("a goal does not", sound._tired("cover") == 0.0)


func _buttons() -> void:
	var play: Button = _main._screen._play
	var place := play.get_global_rect()
	play.button_down.emit()
	await _wait(0.08)
	_check("a button sinks under the finger", play.offset_transform_scale.x < 0.97)
	_check("but stays where the finger counts", play.get_global_rect() == place and play.offset_transform_visual_only)
	play.button_up.emit()
	await _wait(0.5)
	_check("and springs back", play.offset_transform_scale.is_equal_approx(Vector2.ONE))


## Solve the first puzzle and go back to the map.
func _map_news() -> void:
	_main._open_game(0, 0, Rect2())
	await _wait(0.5)
	await _play_all(_main._screen)
	await _wait(0.2)
	_main._open_map(Vector2i(0, 0), true)
	await _wait(0.1)
	var map: Control = _main._screen._map
	var news: Array = map._news.keys()
	_check("what has opened still looks shut", news.size() > 0 and news.all(func(b: int) -> bool: return map.is_open(b) and not map._looks_open(b)))
	_check("the tick is on its way", map._new_ticks.has(map.box_for(0, 0)))
	await _wait(2.6)
	_check("then the padlock has given way", news.all(map._looks_open) and map._news.is_empty() and map._new_ticks.is_empty())
	_main._screen.refresh()
	_check("and that is news only once", map._news.is_empty())
	var shut: int = map.box_for(0, 6)
	_main._screen._refuse(shut)
	_check("a locked box rattles", map._rattles.has(shut))
	await _wait(0.5)
	_check("and stops", map._rattles.is_empty() and not map.is_open(shut))


func _at_rest(board: Control) -> bool:
	return board._jolts.is_empty() and board._glows.is_empty() and board._closing.is_empty() and board._party == INF \
			and board._kick_age >= board.KICK_TIME and board.sparks.count() == 0 and board._chips.is_empty()


func _moves() -> void:
	_main._open_game(0, 1, Rect2())
	await _wait(0.9)
	var game: Control = _main._screen
	var board: Control = game.board
	var blocked := -1
	for d in 4:
		if game.puzzle.step(d) == null:
			blocked = d
		else:
			game.puzzle.undo()
	board.show_puzzle(game.puzzle)
	if blocked >= 0:
		game._press(blocked)
		_check("bumping into something shows", not board._jolts.is_empty() and board.sparks.count() > 0)
		_check("and holds nobody up", not board.is_animating())
		await _wait(0.5)
		game._press(blocked, false)
		_check("leaning on it goes quiet", board._jolts.is_empty())
	var first := "urdl".find(game.level().solution[0])
	game._press(first)
	while board.is_animating():
		await process_frame
	_check("a move lands", not board._jolts.is_empty())
	var moves: int = game.puzzle.move_count()
	game._press("urdl".find(game.level().solution[1]))
	_check("the next one does not wait for that", game.puzzle.move_count() == moves + 1)
	await _wait(1.3)
	_check("then everything is still", _at_rest(board))
	var spare: int = board._spare.size()
	for i in 30:
		game.undo()
		board.finish_now()
		game.redo()
		board.finish_now()
	_check("taking back and forth leaves nothing behind", board._spare.size() <= spare and board._jolts.size() <= board.puzzle.boxes.size())


func _play_all(game: Control) -> void:
	while game.puzzle.can_undo():
		game.undo()
		game.board.finish_now()
	for c: String in game.level().solution:
		game._press("urdl".find(c))
		game.board.finish_now()


func _solving() -> void:
	var game: Control = _main._screen
	var board: Control = game.board
	await _play_all(game)
	_check("solving is a party", board._party < INF and board.sparks.count() > 0)
	_check("the way on is there at once", game._solved_box.visible)
	await _wait(0.9)
	_check("and can be seen soon", game._solved_box.modulate.a == 1.0)
	await _wait(1.6)
	var lines: Array = game._solved_box.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	_check("the count ends at the truth", lines[0] == "Solved in %d moves" % game.puzzle.move_count())
	_check("the best there is gets said", lines[1] == "It cannot be done in fewer.")
	_check("so is how much is done", lines[2] == "2 of %d" % _catalog.main_count(0))
	var bar: Control = game._solved_box.get_child(0).get_child(2).get_child(0)
	_check("the strip has filled", is_equal_approx(bar._at, 2.0 / _catalog.main_count(0)))
	_check("the panel stays on the screen", Rect2(Vector2.ZERO, game.size).encloses(game._solved_box.get_global_rect()))
	await _wait(0.6)
	_check("the party ends", _at_rest(board))


func _menu() -> void:
	var before := _main.get_child_count()
	for i in 3:  # as fast as can be
		_main._open_menu()
		_main._close_menu()
	_main._open_menu()
	await _wait(0.5)
	var menu: Control = _main._menu
	_check("a menu opened in a hurry is all there", menu != null and menu.modulate.a == 1.0 and menu._panel.modulate.a == 1.0 and menu._panel.offset_transform_scale.is_equal_approx(Vector2.ONE))
	_check("the ones before it are gone", _main.get_child_count() == before + 1)
	_main._close_menu()
	await _wait(0.3)
	_check("and so is this one", _main.get_child_count() == before)


func _calm() -> void:
	_progress.calm = true
	_main._open_game(0, 2, Rect2())
	await _wait(0.5)
	var game: Control = _main._screen
	var flew := 0
	var moved := 0
	for c: String in game.level().solution:
		game._press("urdl".find(c))
		while game.board.is_animating():
			await process_frame
		flew += game.board.sparks.count()
		moved += game.board._jolts.size() + game.board._glows.size()
	_check("with less movement it is solved all the same", game.done and game._solved_box.visible)
	_check("nothing flies, squashes or flashes", flew == 0 and moved == 0 and game.board._party == INF)
	var first: Button = game._solved_box.find_children("*", "Button", true, false)[0]
	first.button_down.emit()
	await _wait(0.1)
	_check("buttons keep their size", first.offset_transform_scale == Vector2.ONE)
	_check("the count is simply there", game._solved_box.find_children("*", "Label", true, false)[0].text.contains(str(game.puzzle.move_count())))
	await _wait(0.5)
	_check("and the panel can be seen", game._solved_box.modulate.a == 1.0)
	_main._open_map(Vector2i(0, 2), true)
	await _wait(0.4)
	_check("on the map it is open without a fuss", _main._screen._map._news.is_empty() and _main._screen._map._new_ticks.is_empty())
