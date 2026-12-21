extends Node
## Plays the real game beside the main scene: reading aloud by touch, new looks in the middle
## of a pane, backups and clearing.
## Run: godot --headless -s tests/drive_main.gd -- node=play

var passed := 0
var failed := 0
var heard: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _main() -> Control:
	return get_tree().root.get_node("Main")


func _puzzle() -> PuzzleScreen:
	return _main()._page as PuzzleScreen


func _frames(n := 4) -> void:
	for _i in n:
		await get_tree().process_frame


func _secs(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _run() -> void:
	await _frames()
	Save.path = "user://play_test_%d.json" % OS.get_process_id()
	Save.settings.merge({"reduced_motion": true, "sounds": 0.0, "music": 0.0, "ambience": 0.0}, true)
	for t in RuleBook.ORDER:
		Save.rules_seen[t] = true
	Reader.spoke.connect(func(text: String) -> void: heard.append(text))
	ratings()
	await reading()
	await looks()
	await data()
	DirAccess.remove_absolute(Save.path)
	print("play: %d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _touch(at: Vector2, down: bool, id := 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = id
	e.position = at
	e.pressed = down
	get_viewport().push_input(e, true)


func _slide(at: Vector2, by := Vector2.ZERO, id := 0) -> void:
	var e := InputEventScreenDrag.new()
	e.index = id
	e.position = at
	e.relative = by
	get_viewport().push_input(e, true)


func _hear(at: Vector2) -> String:
	heard.clear()
	_touch(at, true)
	await _secs(0.25)
	_touch(at, false)
	return heard[-1] if not heard.is_empty() else ""


func _twice(at: Vector2) -> void:
	for _i in 2:
		_touch(at, true)
		_touch(at, false)
	await _frames()


func _flick(way: Vector2) -> String:
	heard.clear()
	_touch(Vector2(600, 400), true)
	_slide(Vector2(600, 400) + way, way)
	_touch(Vector2(600, 400) + way, false)
	await _frames(2)
	return heard[-1] if not heard.is_empty() else ""


func _button(text: String) -> Control:
	for b: Button in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and text in [b.text, b.accessibility_name]:
			return b
	return null


func _spot(x: float, y: float) -> Vector2:
	var b := _puzzle().board
	return b.global_position + b.board_rect().position + Vector2(x, y) * b.cell_size()


func ratings() -> void:
	var numbers := {}
	for id: String in Levels.panes:
		var p: Pane = Levels.panes[id]
		check(p.difficulty >= 1 and p.difficulty <= 7, id + " has a difficulty from 1 to 7")
		check(p.number().length() == 5 and not numbers.has(p.number()), id + " has a number of its own")
		numbers[p.number()] = true
	check(Levels.panes["1-1"].number() == "26256", "numbers stay the same between versions")
	check(Levels.tier(2) != Levels.tier(3) and Levels.tier(5) != Levels.tier(6), "tiers change after 2 and 5")


func reading() -> void:
	var go := _button("Restore the first pane").get_global_rect().get_center()
	await _hear(Vector2(200, 200))
	check(heard.is_empty(), "nothing is spoken until it is turned on")
	Save.set_setting("read_aloud", true)
	check(await _hear(go) == "Restore the first pane, button", "holding reads the button")
	check(_main()._title != null, "holding does not press it")
	await _twice(Vector2(1000, 600))
	check(_main()._title == null and _puzzle() != null, "two taps anywhere press the button read last")
	check(heard.any(func(t: String) -> bool: return "Every piece has exactly 3 cells" in t), "a new pane reads its rules")
	var s := _puzzle().state
	check("Row 1, column 1. Blank" in await _hear(_spot(.5, .5)), "a cell reads its place and paint")
	await _twice(_spot(.5, .5))
	check(s.colours[0] >= 0 and "piece of 1 cell" in heard[-1], "two taps paint the cell and say so")
	await _hear(_spot(1.5, .5))
	await _twice(_spot(1.5, .5))
	check(s.group_size(0) == 2 and "piece of 2 cells" in heard[-1], "the next cell joins the piece")
	await _twice(_spot(1.5, .5))
	check("Piece finished with 2 cells" in heard[-1], "two taps on the piece finish it")
	await _hear(_spot(2.5, .5))
	await _twice(_spot(2.5, .5))
	check(s.group_size(0) == 2, "the cell after that starts a new piece")
	await _hear(_button("Lead").get_global_rect().get_center())
	check(heard[-1] == "Lead, not chosen", "a tool says if it is chosen")
	await _twice(Vector2(1000, 600))
	check(_puzzle().board.tool == "cut" and heard[-1] == "Lead, chosen", "two taps choose the tool")
	var line := await _hear(_spot(2.5, 2.0))
	check("Line below row 2, column 3. No lead" == line, "the lead tool reads lines")
	await _twice(Vector2(1000, 600))
	check(heard[-1].ends_with(". Lead"), "two taps lay the lead")
	await _hear(_button("Undo").get_global_rect().get_center())
	var next := await _flick(Vector2(200, 0))
	check(next.begins_with("Redo"), "a flick right goes to the next thing")
	check((await _flick(Vector2(-200, 0))).begins_with("Undo"), "a flick left goes back")
	_puzzle()._pause.start()
	heard.clear()
	var sheet := SettingsSheet.open(_main())
	await _frames()
	await _secs(0.6)
	check(heard[-1].begins_with("Settings"), "a sheet reads its title and nothing behind it talks over it: %s" % [heard])
	var spot := sheet.get_global_rect().get_center()
	_touch(spot, true)
	_touch(spot + Vector2(80, 0), true, 1)
	for k in 6:
		_slide(spot - Vector2(0, 40 * k), Vector2(0, -40))
		_slide(spot + Vector2(80, -40 * k), Vector2(0, -40), 1)
	_touch(spot, false)
	_touch(spot, false, 1)
	check(sheet.scrolled() > 150, "two fingers scroll")
	sheet.close()
	Save.set_setting("read_aloud", false)
	await _secs(0.4)


func looks() -> void:
	_main().open_pane("1-2")
	await _frames()
	_puzzle().board.read_at(_spot(.5, .5))
	_puzzle()._pick_tool("brush")
	_puzzle().board.read_at(_spot(.5, .5))
	_puzzle().board.read_act()
	var old := _puzzle()
	check(old.state.can_undo(), "a painted cell can be undone")
	SettingsSheet.open(_main())
	Save.set_setting("text_size", 2.0)
	await _frames(6)
	check(_puzzle() != old and _puzzle().state.can_undo(), "undo survives a new text size")
	check(get_tree().get_nodes_in_group("sheets").size() == 1, "settings stay open")
	(get_tree().get_nodes_in_group("sheets")[0] as Sheet).close()
	RuleCard.open(_puzzle(), "precision", {"t": "precision", "n": 4}, true)
	await _frames(8)
	check((get_tree().get_nodes_in_group("sheets")[-1] as Sheet).scrolled() == 0, "a card opens at its top")
	(get_tree().get_nodes_in_group("sheets")[-1] as Sheet).close()
	await _frames()
	Save.set_setting("show_check", false)
	check(not _puzzle()._check.visible, "the check button can be hidden at once")
	Save.set_setting("show_check", true)
	Save.set_setting("text_size", 1.0)
	await _frames()


func data() -> void:
	Save.solved = {"1-1": true, "1-2": true}
	var code := Save.backup()
	check(Save.read_backup(code).solved.size() == 2, "a backup reads back")
	for bad: String in ["", "LEADSAVE1.", "LEADSAVE1.abcd", code.left(-9), code.substr(4), "LEADSAVE1.W10="]:
		check(Save.read_backup(bad).is_empty(), "a damaged backup is refused: " + bad.left(16))
	Save.clear_progress()
	check(Save.solved.is_empty() and Save.boards.is_empty(), "clearing forgets the panes")
	Save.restore(Save.read_backup(code))
	check(Save.solved.size() == 2, "a backup brings them back")
	Save.restore({"solved": {}, "boards": {"1-1": {"colours": "x"}, "1-2": 4}, "player": {"x": "a"}, "custom": [3, {}]})
	check(Save.boards.is_empty() and Save.custom.is_empty(), "broken parts of a backup are dropped")
	_main().start_again()
	await _frames(6)
	check(_main()._title != null and not get_viewport().disable_3d, "the islands show again after starting over")
	var file := FileAccess.open(Save.path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"settings": {"mark_mistakes": false, "text_size": 9.0, "quality": "best"}}))
	file.close()
	Save.load_file()
	check(Save.settings.errors == "off", "the old mistakes switch carries over")
	check(Save.settings.text_size == 1.0 and Save.settings.quality == "best", "settings out of range are ignored")
