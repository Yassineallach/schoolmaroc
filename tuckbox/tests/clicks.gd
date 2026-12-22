extends SceneTree
## Works every control with real touch, mouse and key events and checks what happened.
##   xvfb-run godot --path . --script tests/clicks.gd -- menus|play

var _main: Control
var _progress: Node
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(50.0).timeout.connect(func() -> void:
		print("timed out")
		quit(1))
	OS.low_processor_usage_mode = false
	_progress = root.get_node("Progress")
	_progress.path = "user://test_progress.cfg"
	_progress._solved = {}
	_progress._resume = {}
	_progress.open_all = false
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(0.4)

	# Two halves that can run side by side.
	if "play" in OS.get_cmdline_user_args():
		await _play()
	else:
		await _menus()
	print("%d failed" % _failed)
	quit(1 if _failed else 0)


func _menus() -> void:
	print("Home")
	_check("a locked world is shut", _named(_main, "Odds and ends, locked").disabled)
	await _tap(_named(_main, "Settings"))
	_check("menu button opens settings", _main._menu != null)
	for key in ["Music", "Sounds", "Vibration", "Marks on boxes", "Less movement", "Open all (test build)"]:
		var field: String = {"Music": "music", "Sounds": "sounds", "Vibration": "vibration", "Marks on boxes": "shapes", "Less movement": "calm"}.get(key, "open_all")
		var was: bool = _progress.get(field)
		await _tap(_named(_main._menu, key))
		_check("%s switches" % key, _progress.get(field) != was)
		await _tap(_named(_main._menu, key))
		_check("%s switches back" % key, _progress.get(field) == was)
	await _tap(_named(_main._menu, "Forget my progress"))
	_check("forgetting asks first", _named(_main._menu, "Forget it all") != null)
	await _tap(_named(_main._menu, "Keep my progress"))
	_check("keeping goes back to the settings", _named(_main._menu, "Close") != null)
	_progress._solved = {"push-1": 3}
	await _tap(_named(_main._menu, "Forget my progress"))
	await _tap(_named(_main._menu, "Forget it all"))
	_check("forgetting clears progress", _progress._solved.is_empty())
	await _tap(_named(_main._menu, "Close"))
	_check("Close shuts settings", _main._menu == null)
	await _tap(_named(_main, "Settings"))
	await _touch(Vector2(6, 6))
	_check("tapping outside shuts settings", _main._menu == null)
	await _tap(_named(_main, "Settings"))
	await _key(KEY_ESCAPE)
	_check("Escape shuts settings", _main._menu == null)
	await _tap(_starts(_main, "Blocks,"))
	await _wait(0.5)
	_check("a world opens its levels", _main._screen.has_signal("level_chosen") and "world" in _main._screen)
	_check("extras start locked", _named(_main, "Extra 4, locked").disabled)
	await _tap(_named(_main, "Back to the worlds"))
	await _wait(0.5)
	_check("Back returns to the worlds", _main._screen.has_signal("world_chosen"))

	print("Main path and extras")
	_progress._solved = {"push-1": 3, "push-2": 3, "push-3": 12, "push-4": 11, "push-5": 12}
	await _tap(_starts(_main, "Blocks,"))
	await _wait(0.5)
	_check("the main path opens the extras", _named(_main, "Extra 4, open") != null)
	await _tap(_named(_main, "Back to the worlds"))
	await _wait(0.5)
	_check("Play leaves the extras for later", _named(_main, "Play Toy box 1") != null)
	_check("a world counts its extras apart", _named(_main, "Blocks, 5 of 5 solved, 0 of 4 extras") != null)
	_progress._solved = {"itself-1": 5}
	var catalog: GDScript = load("res://src/core/catalog.gd")
	_check("a world with solved levels stays open", catalog.is_world_open(4) and not catalog.is_world_open(3))
	for w in catalog.WORLDS.size():
		for level in catalog.levels(w):
			if not level.side:
				_progress._solved[level.id] = 9
	_check("after the path, Play offers the extras", catalog.next_unsolved() == Vector2i(0, 5))
	for w in catalog.WORLDS.size():
		_check("%s is open after the main path" % catalog.WORLDS[w].name, catalog.is_world_open(w))

	print("Following the phone")
	_progress._phone_calm = true
	_progress.calm = true
	_progress.save()
	var file := ConfigFile.new()
	file.load(_progress.path)
	_check("the phone's own setting is not stored", not file.has_section_key("settings", "calm"))
	_progress.calm = false
	_progress.save()
	file.load(_progress.path)
	_check("the player's choice is", file.get_value("settings", "calm") == false)
	_progress._phone_calm = false
	_progress.save()

func _play() -> void:
	await _tap(_named(_main, "Play Blocks 1"))
	await _wait(0.5)
	_check("a level opens", _main._screen.has_signal("next_wanted"))

	print("Play")
	var game: Control = _main._screen
	var start: Array = game.puzzle.pos.duplicate()
	await _tap(game._pad[1])
	_check("right arrow moves", game.puzzle.move_count() == 1)
	await _tap(game._undo)
	_check("undo takes it back", game.puzzle.pos == start)
	await _tap(game._redo)
	_check("redo does it again", game.puzzle.pos != start)
	await _tap(game._pad[3])
	_check("left arrow moves", game.puzzle.move_count() == 2)
	await _tap(game._restart)
	_check("restart goes to the beginning", game.puzzle.pos == start)
	await _tap(game._undo)
	_check("restart itself can be undone", game.puzzle.pos != start)
	await _tap(game._restart)
	var middle: Vector2 = game.board.get_global_rect().get_center()
	await _swipe(middle, middle + Vector2(-90, 8))
	_check("swiping left moves", game.puzzle.pos != start)
	await _tap(game._undo)
	await _key(KEY_RIGHT)
	_check("the right key moves", game.puzzle.pos != start)
	await _key(KEY_Z)
	_check("Z undoes", game.puzzle.pos == start)
	await _tap(game._pad[0])
	await _tap(game._pad[2])
	_check("up and down arrows bump the walls without counting", game.puzzle.pos == start)
	await _tap(game._pad[3])
	var held: Array = game.puzzle.pos.duplicate()
	await _tap(game._menu)
	_check("menu opens in a level", _main._menu != null)
	await _tap(_named(_main._menu, "Back to the puzzle"))
	_check("Back to the puzzle returns", _main._menu == null and _main._screen == game)
	await _tap(game._menu)
	await _tap(_named(_main._menu, "Choose another level"))
	await _wait(0.5)
	_check("Choose another level leaves", _main._screen.has_signal("level_chosen") and "world" in _main._screen)
	await _tap(_named(_main, "Level 1, open"))
	await _wait(0.5)
	game = _main._screen
	_check("a half-played level is kept", game.puzzle.pos == held)
	if game.puzzle.can_undo():
		await _tap(game._restart)
	await _solve(game)
	_check("solving shows the way on", game._solved_box.visible)
	await _tap(_named(game, "Next puzzle"))
	await _wait(0.5)
	_check("Next puzzle goes to level 2", _main._screen.index == 1)
	await _solve(_main._screen)
	await _tap(_named(_main._screen, "Choose a level"))
	await _wait(0.5)
	_check("Choose a level goes to the list", _main._screen.has_signal("level_chosen") and "world" in _main._screen)
	_check("solved levels are marked", _named(_main, "Level 2, solved") != null)
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.5)
	_check("the Android back button goes up", _main._screen.has_signal("world_chosen"))
	await _tap(_named(_main, "Play Blocks 3"))
	await _wait(0.5)
	_check("Play goes to the next puzzle", _main._screen.has_signal("next_wanted") and _main._screen.index == 2)

	print("Keys only")
	_main._go_back()
	await _wait(0.5)
	_check("the first open level has focus", root.gui_get_focus_owner() == _named(_main, "Level 3, open"))
	await _key(KEY_ENTER)
	await _wait(0.5)
	_check("Enter opens it", _main._screen.has_signal("next_wanted"))
	await _solve(_main._screen)
	await _key(KEY_ENTER)
	await _wait(0.5)
	_check("Enter goes on to the next", _main._screen.has_signal("next_wanted") and _main._screen.index == 3)

	print("End of a world")
	_progress._solved = {"push-1": 3, "push-2": 3, "push-3": 12, "push-4": 11}
	_main._open_game(0, 4, Rect2())
	await _wait(0.5)
	await _solve(_main._screen)
	_check("the last main level offers the next world", _named(_main, "On to Toy box") != null)
	await _tap(_named(_main, "Try the extras"))
	await _wait(0.5)
	_check("Try the extras opens the first one", _main._screen.world == 0 and _main._screen.index == 5)
	_main._open_game(3, 0, Rect2())
	await _wait(0.5)
	await _solve(_main._screen)
	_check("a full heavy box is entered and solved", _main._screen._solved_box.visible)

	print("New rules")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	for id in ["next-1", "mirror-1", "company-1", "company-2", "eyes-1", "house-1", "house-3", "house-5"]:
		for w in catalog.WORLDS.size():
			for i in catalog.levels(w).size():
				if catalog.levels(w)[i].id == id:
					_main._open_game(w, i, Rect2())
		await _wait(0.5)
		var rule: Label = _main._screen._house_rule
		_check("%s says when a rule is bent" % id, (rule.text != "") == id.begins_with("house") and rule.visible)
		await _solve(_main._screen)
		_check("%s is solved by touch" % id, _main._screen._solved_box.visible)


func _check(what: String, ok: bool) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _solve(game: Control) -> void:
	for c: String in _solution(game):
		await _tap(game._pad["urdl".find(c)])
	await _wait(0.5)


func _find(node: Node, test: Callable) -> Control:
	if node is BaseButton and node.is_visible_in_tree() and test.call(node.accessibility_name if node.accessibility_name else node.text):
		return node
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		var found := _find(child, test)
		if found:
			return found
	return null


func _named(from: Node, text: String) -> Control:
	return _find(from, func(s: String) -> bool: return s == text)


func _starts(from: Node, text: String) -> Control:
	return _find(from, func(s: String) -> bool: return s.begins_with(text))


func _tap(control: Control) -> void:
	if control == null:
		_check("control is on screen", false)
		return
	await _touch(control.get_global_rect().get_center())


func _touch(at: Vector2) -> void:
	_finger(at, true)
	await _wait(0.03)
	_finger(at, false)
	await _wait(0.25)


func _swipe(from: Vector2, to: Vector2) -> void:
	_finger(from, true)
	await _wait(0.03)
	var drag := InputEventScreenDrag.new()
	drag.position = root.get_final_transform() * to
	Input.parse_input_event(drag)
	await _wait(0.03)
	_finger(to, false)
	await _wait(0.25)


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	e.pressed = down
	Input.parse_input_event(e)


func _key(code: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.03)
	await _wait(0.25)


func _wait(sec: float) -> void:
	await create_timer(sec).timeout


func _solution(game: Control) -> String:
	var catalog: GDScript = load("res://src/core/catalog.gd")
	return catalog.levels(game.world)[game.index].solution
