extends SceneTree
## Works every control with real touch, mouse and key events and checks what happened.
##   xvfb-run godot --path . --script tests/clicks.gd -- menus|map|play|pad|rules|rules2|sound|awards|proofs|hints|ending|maker|gallery|glitches|ads|more|lists

var _main: Control
var _mine: GDScript
var _progress: Node
var _failed := 0
var _ran := 0
var _finger_at := Vector2.ZERO


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(58.0).timeout.connect(func() -> void:
		print("timed out")
		quit(1))
	OS.low_processor_usage_mode = false
	_progress = root.get_node("Progress")
	_progress.path = "user://test_%s.cfg" % OS.get_cmdline_user_args()[0]  # the parts run side by side
	_progress._solved = {}
	_progress._resume = {}
	_progress._earned = {}
	_progress._helped = {}
	_progress.speed = 1
	_progress.open_all = false
	_progress.arrows = false
	_mine = load("res://src/core/mine.gd")
	_mine.path = "user://test_mine_%s.cfg" % OS.get_cmdline_user_args()[0]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_mine.path))
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)
	await _wait(0.4)

	# Parts that can run side by side.
	match OS.get_cmdline_user_args()[0]:
		"play": await _play()
		"rules": await _rules(["twins-1", "round-1", "lost-1", "next-3", "open-1", "long-1", "mirror-1", "nuts-20"])
		"rules2": await _rules(["small-1", "company-1", "company-12", "eyes-1", "walls-1", "swap-1", "tray-1", "house-1", "house-3", "house-4"])
		"sound": await _sound()
		"awards": await _awards()
		"proofs": await _proofs()
		"pad": await _pad()
		"hints": await _hints()
		"ending": await _ending()
		"maker": await _maker()
		"gallery": await _gallery()
		"glitches": await _glitches()
		"ads": await _ads()
		"more": await _more()
		"lists": await _lists()
		"map":
			await _walk()
			await _way_through()
		"menus":
			await _menus()
			await _check_shapes()
	print("%d checks, %d failed" % [_ran, _failed])
	quit(1 if _failed or _ran == 0 else 0)


func _menus() -> void:
	print("Home")
	_check("a locked world is shut", _named(_main, "Toy box, locked").disabled)
	await _tap(_named(_main, "Settings"))
	_check("menu button opens settings", _main._menu != null)
	for key in ["Vibration", "Marks on boxes", "Arrow buttons", "Less movement"]:
		var field: String = {"Vibration": "vibration", "Marks on boxes": "shapes", "Arrow buttons": "arrows", "Less movement": "calm"}[key]
		var was: bool = _progress.get(field)
		await _tap(_named(_main._menu, key))
		_check("%s switches" % key, _progress.get(field) != was)
		await _tap(_named(_main._menu, key))
		_check("%s switches back" % key, _progress.get(field) == was)
	for key: String in ["music", "sounds"]:
		var bar := _named(_main._menu, key.capitalize() + " volume")
		await _slide(bar, 0.0)
		_check("%s goes down to silent" % key, _progress.get(key) == 0.0)
		await _slide(bar, 0.5)
		_check("%s goes to the middle" % key, is_equal_approx(_progress.get(key), 0.5))
		await _slide(bar, 1.0)
		_check("%s goes all the way up" % key, _progress.get(key) == 1.0)
	var speed := _named(_main._menu, "Speed of movement")
	await _slide(speed, 1.0)
	_check("speed goes up to very fast", _progress.pace() == 3.5)
	await _slide(speed, 0.0)
	_check("and down to slower", _progress.pace() == 0.6)
	await _slide(speed, 0.25)
	_check("and back to the usual", _progress.pace() == 1.0)
	var rect := _named(_main._menu, "Music volume").get_global_rect()
	_finger(rect.get_center() + Vector2(rect.size.x * 0.4, 0), true)
	await _wait(0.03)
	for i in 5:
		_drag(rect.get_center() + Vector2(rect.size.x * (0.4 - i * 0.2), 0))
		await _wait(0.03)
	_finger(rect.get_center() - Vector2(rect.size.x * 0.4, 0), false)
	await _wait(0.1)
	_check("a volume can be dragged", _progress.music < 0.2)
	_check("old saves keep music on or off", _progress._volume(true, 0.7) == 0.7 and _progress._volume(false, 0.7) == 0.0 and _progress._volume(0.3, 0.7) == 0.3)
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


func _page(name_of: String) -> Control:
	if _main._menu == null:
		await _tap(_named(_main, "Settings") if _named(_main, "Settings") else _named(_main, "Menu"))
	await _tap_far(name_of)
	return _main._menu


## Scroll to it first, as a finger would.
func _tap_far(text: String) -> void:
	var control := _named(_main._menu, text)
	if control == null:
		_check("%s is there" % text, false)
		return
	_main._menu._scroll.ensure_control_visible(control)
	await _wait(0.06)
	await _tap(control)


func _more() -> void:
	print("More settings")
	var menu: Control = await _page("More settings")
	for key: String in ["Boxes side by side", "Lines between cells", "Flying chips", "Moving eyes", "Open every puzzle"]:
		var field: String = {"Boxes side by side": "apart", "Lines between cells": "grid", "Flying chips": "flying", "Moving eyes": "eyes", "Open every puzzle": "open_all"}[key]
		var was: bool = _progress.get(field)
		await _tap_far(key)
		_check("%s switches" % key, _progress.get(field) != was)
		if field != "open_all":
			await _tap_far(key)
			_check("%s switches back" % key, _progress.get(field) == was)
	_check("every puzzle is open, also far along", not _find(_main._screen, func(s: String) -> bool: return s.begins_with("Gallery,")).disabled)
	await _tap_far("Open every puzzle")
	_check("and shut again", _find(_main._screen, func(s: String) -> bool: return s.begins_with("Gallery,")).disabled)
	menu._scroll.scroll_vertical = 0
	await _wait(0.06)
	await _slide(_named(menu, "Speed of zooming, at the far left none"), 0.0)
	_check("zooming can be switched off", _progress.zoom_pace() == 0.0)
	await _slide(_named(menu, "Speed of walking on while holding"), 0.0)
	_check("walking on can be slow", _progress.hold == 0)
	await _tap_far("Drawn as: Painted wood")
	_check("the style goes on to the next", _progress.style == "letters" and _named(menu, "Drawn as: Letters") != null)
	_progress.apart = true
	_progress.save()
	_progress.style = ""
	_progress._ready()
	_check("all of it is kept", _progress.apart and _progress.style == "letters" and _progress.zoom == 0 and _progress.hold == 0 and not _progress.open_all)
	await _key(KEY_ESCAPE)
	_check("Escape goes back one page", _main._menu != null and _named(_main._menu, "More settings") != null)
	await _key(KEY_ESCAPE)

	print("Styles and views in a level")
	_progress.style = ""
	_progress.apart = false
	_progress.zoom = 2
	_progress.hold = 3
	_progress.open_all = true
	var at := _level("enter-1")
	_main._open_game(at.x, at.y, Rect2())
	await _wait(0.5)
	var game: Control = _main._screen
	await _step(game, "urdl".find(_solution(game)[0]))
	var place: Array = game.puzzle.snapshot()
	await _page("More settings")
	await _tap_far("Drawn as: Painted wood")
	await _key(KEY_ESCAPE)
	await _key(KEY_ESCAPE)
	_check("a level changes its style at once", "_under" in game.board and game.puzzle.snapshot() == place and game.board.get_index() == 0)
	for c: String in _solution(game).substr(1):
		await _step(game, "urdl".find(c))
	await _wait(0.5)
	_check("and is solved in it", game._solved_box.visible)
	at = _level("gallery-4")
	_main._open_game(at.x, at.y, Rect2())
	await _wait(0.5)
	_check("a level with a style of its own keeps it", _main._screen._style == _main._screen.level().style and _main._screen._style != "letters")
	_progress.style = ""
	_progress.apart = true
	_progress.speed = 4
	for id in ["enter-1", "itself-1", "mirror-1", "in-1", "out-1", "twins-1", "swallow-1", "company-1", "walls-1", "long-1"]:
		at = _level(id)
		_main._open_game(at.x, at.y, Rect2())
		await _wait(0.45)
		game = _main._screen
		var ok := true
		for c: String in _solution(game):
			game._press("urdl".find(c))
			while game.board.is_animating():
				await process_frame
			await process_frame
			var here: int = game.puzzle.player_room()
			var spot: Vector4 = game.board._rooms_at.get(here, Vector4.ZERO)
			var wide: float = game.board._crop(here).z * spot.z
			ok = ok and spot.z > 8.0 and wide <= game.size.y + 1.0 and not game.board._cam_from.is_zero_approx()
		_check("%s is solved with its boxes side by side" % id, ok and game.puzzle.is_solved())
	await _wait(0.4)
	_progress.apart = false

	print("No zooming, slow and quick holding")
	_progress.speed = 1
	_progress.zoom = 0
	at = _level("enter-1")
	_main._open_game(at.x, at.y, Rect2())
	await _wait(0.45)
	game = _main._screen
	var longest := 0.0
	var still := true
	for c: String in _solution(game):
		var room: int = game.puzzle.player_room()
		game._press("urdl".find(c))
		longest = maxf(longest, game.board._duration)
		if game.puzzle.player_room() != room:
			still = still and game.board._cam_from.is_equal_approx(game.board._full_frame())
		while game.board.is_animating():
			await process_frame
	_check("without zooming the view cuts", still and longest <= 0.121)
	await _wait(0.5)
	_progress.zoom = 2
	var steps := []
	for hold in [0, 4]:
		_progress.hold = hold
		_progress._solved = {}
		at = _level("push-13")
		_progress._resume = {}
		_main._open_game(at.x, at.y, Rect2())
		await _wait(0.5)
		game = _main._screen
		var open := 0
		for d in 4:
			var trial: RefCounted = load("res://src/core/level_file.gd").build(game.level())
			var n := 0
			while trial.step(d) != null and n < 9:
				n += 1
			if n > open:
				open = n
				steps.resize(maxi(steps.size(), 2))
				steps[0 if hold == 0 else 1] = d
		game._hold(steps[0 if hold == 0 else 1])
		game._press(steps[0 if hold == 0 else 1])
		await _wait(0.5)
		game.release_all()
		steps[0 if hold == 0 else 1] = game.puzzle.move_count()
		await _wait(0.3)
	_check("holding goes at the speed that was set, %s steps" % [steps], steps[1] > steps[0])
	_progress.hold = 3
	_progress.flying = false
	game.refresh()
	game.undo()
	await _wait(0.3)
	game._press(game.puzzle.DIRS.find(game.puzzle.DIRS[0]))
	game.board.celebrate(true)
	_check("with the chips off nothing flies", game.board.sparks._flying == 0 and game.board._chips.is_empty())
	_progress.flying = true


## The world list, tough extras, keys of one's own, and progress taken along.
func _lists() -> void:
	print("All worlds")
	await _tap(_named(_main, "All worlds"))
	_check("the list opens", _main._menu != null and _starts(_main._menu, "Blocks, 0 of 13") != null)
	_check("a shut world is shut there too", _named(_main._menu, "Trays, locked").disabled)
	await _key(KEY_ESCAPE)
	_check("Escape closes it", _main._menu == null)
	_progress.open_all = true
	_main._screen.refresh()
	await _tap(_named(_main, "All worlds"))
	await _tap_far(_starts(_main._menu, "Gallery,").accessibility_name)
	await _wait(0.5)
	_check("a tap goes straight there", _main._menu == null and _main._screen.world_here() == 26)
	await _tap(_named(_main, "All worlds"))
	await _tap_far(_starts(_main._menu, "Toy box,").accessibility_name)
	await _wait(0.5)
	_check("also out of another world", _main._screen.world_here() == 1)
	_check("it has tough extras", _named(_main, "Extra 6, tough, open") != null and _named(_main, "Extra 1, open") != null)
	await _touch(_named(_main, "Extra 6, tough, open").get_global_rect().get_center())
	await _wait(0.5)
	_check("and they can be played", _main._screen.get("index") == 14)
	_progress.mark_solved(_main._screen.level().id, 99)
	load("res://src/core/achievements.gd").review()
	_check("solving one is an achievement", _progress.has_earned("tough"))

	print("Keys")
	var keys: GDScript = load("res://src/core/keys.gd")
	await _page("More settings")
	await _tap_far("Keys and buttons")
	await _tap_far("Undo, key Z or U")
	await _key(KEY_K)
	_check("a key can be changed", keys.of("undo", false) == [KEY_K] and _named(_main._menu, "Undo, key K") != null)
	await _tap_far("Hint, key H")
	await _key(KEY_K)
	_check("one that was taken is swapped", keys.of("hint", false) == [KEY_K] and keys.of("undo", false) == [KEY_H])
	await _tap_far("Redo, key Y")
	await _key(KEY_ESCAPE)
	_check("Escape leaves it as it was", keys.of("redo", false) == [KEY_Y] and _main._menu != null)
	_progress._ready()
	_check("they are kept", keys.of("undo", false) == [KEY_H])
	_check("nonsense in a save is left out", keys.read({"undo": ["x"], "redo": 7, "hint": [KEY_ESCAPE], "up": []}, false).is_empty())
	_main._close_menu()
	await _wait(0.3)
	_main._open_game(0, 1, Rect2())
	await _wait(0.5)
	var game: Control = _main._screen
	await _step(game, "urdl".find(_solution(game)[0]))
	await _key(KEY_Z)
	_check("the old key does nothing", game.puzzle.move_count() == 1)
	await _key(KEY_H)
	_check("the new one undoes", game.puzzle.move_count() == 0)
	await _page("More settings")
	load("res://src/ui/walk_screen.gd").by_pad = true  # as if there were one
	await _tap_far("Keys and buttons")
	await _tap_far("Redo, button RB")
	await _button(JOY_BUTTON_A)
	_check("so can a button", keys.of("redo", true) == [JOY_BUTTON_A])
	await _tap_far("As they were")
	_check("and all go back", not keys.are_changed() and keys.of("undo", true).size() == 2)
	_main._close_menu()
	await _wait(0.3)

	print("Progress taken along")
	var luggage: GDScript = load("res://src/core/luggage.gd")
	_progress._solved = {"push-1": 30, "push-11": 0, "enter-1": 90}
	_progress._helped = {"enter-1": true}
	_progress._earned = {"in": true}
	var text: String = luggage.pack()
	_progress._solved = {"push-1": 99, "carry-1": 50}
	_progress._helped = {}
	_progress._earned = {"eat": true}
	_check("it is taken in from a message", luggage.take_in("Here you go:\n%s\nbye!" % text) == 3)
	_check("the better result stays", _progress.best("push-1") == 30 and _progress.best("carry-1") == 50 and _progress.is_solved("push-11"))
	_check("helped ones are still helped", _progress.was_helped("enter-1") and not _progress.was_helped("push-1"))
	_check("achievements come along", _progress.has_earned("in") and _progress.has_earned("eat"))
	_check("a second time adds nothing", luggage.take_in(text) == 0)
	var bad := ["", "hello", luggage.STAMP, luggage.STAMP + "AAAA.", luggage.STAMP + "H4sIAAAAAAAAAAAAAAAAAAAAAAAA.", text.substr(0, 60), text.replace("H4s", "H5s")]
	_check("nonsense is refused", bad.all(func(t: String) -> bool: return luggage.take_in(t) == -1))
	var made_up: String = luggage.STAMP + Marshalls.raw_to_base64(JSON.stringify({"solved": {"push-14": -1, "no-such": 5, "push-15": "x", "push-16": -3}, "helped": [], "earned": ["all-of-it"]}).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)) + "."
	luggage.take_in(made_up)
	_check("impossible results count as solved, unknown ones not at all", _progress.is_solved("push-14") and _progress.best("push-14") == 0 and not _progress.is_solved("no-such") and not _progress.is_solved("push-15") and not _progress.has_earned("all-of-it"))
	_main._open_map(Vector2i(-1, -1), true)
	await _wait(0.5)
	await _page("More settings")
	await _tap_far("Copy my progress")
	_progress._solved = {}
	await _tap_far("Paste progress")
	_check("copy and paste work from the menu", _progress.best("push-1") == 30 and _main._menu._carried.visible)


func _awards() -> void:
	print("Achievements")
	var list: GDScript = load("res://src/core/achievements.gd")
	var everything: Array = list.FINDS + list.DEEDS
	var ids := {}
	for a: Dictionary in everything:
		ids[a.id] = true
	_check("no id is used twice", ids.size() == everything.size())
	_check("a new game has none", list.earned_count() == 0 and _toast() == null)

	_progress.open_all = true
	_main._open_game(1, 0, Rect2())
	await _wait(0.5)
	var game: Control = _main._screen
	await _solve(game)
	_check("going inside a box counts", _progress.has_earned("in"))
	await _wait(1.0)
	var box := _toast()
	_check("a notice says so", box != null and box.accessibility_name == "Achievement: Room for one" and box.modulate.a > 0.9)
	_check("it stays clear of the solved panel", not box.get_global_rect().intersects(game._solved_box.get_global_rect()))
	_check("and of the board", box.position.x > game.size.x * 0.5 + game.board.focus.size.x * 0.5)
	var file := ConfigFile.new()
	file.load(_progress.path)
	_check("it is saved", file.get_value("progress", "earned", {}).has("in"))
	await _wait(3.6)
	_check("the notice leaves by itself", _toast() == null)

	print("  A friend in the box")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var w: int = catalog.WORLDS.find_custom(func(world: Dictionary) -> bool: return world.file == "19_company")
	_main._open_game(w, catalog.levels(w).find_custom(func(level: Dictionary) -> bool: return level.id == "company-7"), Rect2())
	await _wait(0.5)
	for c in "ddu":
		await _step(_main._screen, "urdl".find(c))
	await _wait(0.3)
	_check("giving a friend a lift counts", _progress.has_earned("lift"))
	await _tap(_named(_main._screen, "Undo"))
	_check("undo does not take it away", _progress.has_earned("lift"))

	print("  Replaced puzzles")
	var trip: int = range(catalog.WORLDS.size()).filter(func(i: int) -> bool: return catalog.WORLDS[i].file == "10_round")[0]
	_progress._solved = {}
	_progress.open_all = false
	for i in trip:
		for level: Dictionary in catalog.levels(i):
			_progress._solved[level.id] = 999
	for id in ["round-1", "round-3", "round-5", "round-17"]:
		_progress._solved[id] = 999
	_check("four of nine do not open the next world", not catalog.is_world_open(trip + 1))
	_progress._solved["round-7"] = 999  # both have left the game
	_progress._solved["round-8"] = 999
	_check("a world opened with puzzles since replaced stays open", catalog.is_world_open(trip + 1))
	_check("the new ones are not solved by that", catalog.solved_count(trip, false) == 4 and not _progress.is_solved("round-21"))
	_progress.open_all = true
	_check("those replaced are gone, and those in their place are there", catalog.REPLACED.keys().all(func(id: String) -> bool: return _level(id).x >= 0 and _level(catalog.REPLACED[id]).x < 0))

	print("  Old saves")
	_progress._earned = {}
	_progress._solved = {}
	list.review()
	_check("nothing for nothing", list.earned_count() == 0)
	for i in catalog.WORLDS.size():
		for level: Dictionary in catalog.levels(i).slice(0, 4):
			_progress._solved[level.id] = 999
	_progress._solved["push-0"] = 1  # one that has left the game
	list.review()
	_check("solved levels are credited", ["in", "itself", "eat", "endless_in", "endless_out", "mirror", "eyes", "wall", "solve_25", "solve_100", "everywhere", "nut"].all(_progress.has_earned))
	_check("only for what is certain", not ["lift", "solve_200", "extra_50", "world", "spare", "nuts", "all"].any(_progress.has_earned))
	_check("levels that are gone do not count", list.progress("all") == Vector2i(108, 423))
	var long: Dictionary = catalog.levels(0).filter(func(level: Dictionary) -> bool: return level.solution.length() >= 20)[0]
	_progress._solved[long.id] = long.solution.length() + 1
	list.review()
	_check("one step too many is not the shortest", not _progress.has_earned("spare"))
	_progress._solved[long.id] = long.solution.length()
	list.review()
	_check("the shortest is", _progress.has_earned("spare"))
	for i in catalog.WORLDS.size():
		for level: Dictionary in catalog.levels(i):
			_progress._solved[level.id] = 999
	list.review()
	_check("solving everything earns every deed that is about solving", list.DEEDS.all(func(a: Dictionary) -> bool: return _progress.has_earned(a.id) != (a.id in ["ending", "maker"])))

	print("  The list")
	await _tap(_named(_main._screen, "Menu"))
	await _tap(_starts(_main._menu, "Achievements: %d of 27" % list.earned_count()))
	_check("the button opens the list", _main._menu._page == "awards")
	var lines := _lines(_main._menu)
	_check("every achievement has its line", lines.size() == 27)
	_check("an unfound surprise is not given away", lines.any(func(s: String) -> bool: return s == "Still to find. Look in Company. Not yet") and not lines.any(func(s: String) -> bool: return s.contains("friend")))
	var scroll: ScrollContainer = _main._menu._scroll
	Input.emulate_touch_from_mouse = true  # lists only follow a finger where there is a touchscreen
	var middle := scroll.get_global_rect().get_center()
	await _swipe(middle, middle + Vector2(0, -200))
	_check("a finger scrolls it", scroll.scroll_vertical > 50)
	Input.emulate_touch_from_mouse = false
	await _wait(0.6)
	for i in 14:
		await _button(JOY_BUTTON_DPAD_DOWN)
	_check("a controller walks to the end", scroll.scroll_vertical + scroll.size.y > scroll.get_child(0).size.y - 90)
	_check("the way back is still there", _named(_main._menu, "Back to the settings") != null)
	await _key(KEY_ESCAPE)
	_check("Escape goes back one page", _main._menu != null and _main._menu._page == "")
	await _tap(_starts(_main._menu, "Achievements: "))
	await _tap(_named(_main._menu, "Back to the settings"))
	_check("and so does the button", _named(_main._menu, "Back to the puzzle") != null)
	await _tap(_named(_main._menu, "Back to the puzzle"))
	_progress.forget_everything()
	_check("forgetting forgets these too", list.earned_count() == 0)


## Credit for old saves rests on levels that cannot be solved any other way. Try them all.
func _proofs() -> void:
	print("Proofs")
	var list: GDScript = load("res://src/core/achievements.gd")
	var moments: GDScript = load("res://src/core/moments.gd")
	var reader: GDScript = load("res://src/core/level_file.gd")
	var levels := {}
	var catalog: GDScript = load("res://src/core/catalog.gd")
	for w in catalog.WORLDS.size():
		for level: Dictionary in catalog.levels(w):
			levels[level.id] = level
	for a: Dictionary in list.FINDS:
		for id: String in a.proof:
			_check("%s cannot be solved without: %s" % [id, a.how], levels.has(id) and not moments.avoidable(reader.build(levels[id]), a.id))
			await process_frame
	_check("a surprise that can be avoided is noticed", moments.avoidable(reader.build(levels["enter-1"]), "eat"))


func _level(id: String) -> Vector2i:
	var catalog: GDScript = load("res://src/core/catalog.gd")
	for w in catalog.WORLDS.size():
		for i in catalog.levels(w).size():
			if catalog.levels(w)[i].id == id:
				return Vector2i(w, i)
	return Vector2i(-1, -1)


func _open(id: String) -> Control:
	_main._open_game(_level(id).x, _level(id).y, Rect2())
	await _wait(0.5)
	return _main._screen


## Wait for the hint to be worked out.
func _hint(game: Control) -> void:
	await _tap(_named(game, "Hint"))
	while game._guide:
		await process_frame
	await _wait(0.05)


func _hints() -> void:
	print("Hints")
	_progress.open_all = true
	var game: Control = await _open("carry-10")
	await _hint(game)
	_check("a hint says what to do", game._hint_box.visible and game._hint_words.text.begins_with("Next, "))
	_check("it points at a box", game.board.pointed > 0)
	_check("asking moves nothing", game.puzzle.move_count() == 0 and not game.was_helped())
	_check("it lies clear of the board", game._hint_box.position.x > game.board.focus.end.x)
	await _tap(_named(game, "Show me"))
	await _wait(1.6)
	_check("Show me makes the moves", game.puzzle.move_count() > 0 and game.was_helped())
	_check("and then hands over", game._route == "" and not game._hint_box.visible and game.board.pointed == -1)
	await _hint(game)
	await _step(game, 0)
	_check("a move of your own puts the hint away", not game._hint_box.visible)
	for i in 80:
		if game.done:
			break
		await _hint(game)
		if game._hint_box.visible:
			game._hint_do.call()
		while not game.done and (game._route != "" or game.board.is_animating()):
			await process_frame
	_check("hints lead all the way to the end", game.done and _progress.is_solved("carry-10"))
	_check("which is remembered as helped", _progress.was_helped("carry-10"))
	_progress.mark_solved("carry-10", _progress.best("carry-10"))
	_check("until it is solved alone", not _progress.was_helped("carry-10"))

	print("  Lost")
	var reader: GDScript = load("res://src/core/level_file.gd")
	game = await _open("push-1")
	# One push too many puts the block against the wall.
	game.own = reader.parse("level x\ntitle Stuck\nroom O\n#######\n#.....#\n#.p.y.#\n#...*.#\n#.....#\n#######\n#######\nsolution rurdd")[0]
	game.own.solution = "urrd"
	game.open_level()
	for c in "rr":
		await _step(game, "urdl".find(c))
	await _wait(0.2)
	await _hint(game)
	_check("it knows when all is lost", game._hint_words.text.begins_with("It can no longer be solved") and game._hint_go.text == "Go back there")
	_check("and when it went wrong", game._hint_words.text.ends_with("1 move ago."))
	await _tap(_named(game, "Go back there"))
	_check("one tap goes back", game.puzzle.move_count() == 1)
	await _hint(game)
	_check("from there it can be done", _named(game, "Show me") != null)
	await _key(KEY_ESCAPE)
	await _wait(0.5)

	print("  Speed")
	for speed: int in [0, 4]:
		_progress.speed = speed
		game = await _open("push-2")
		game._press(_first_way(game))
		_check("a step takes as long as the setting says (%d)" % speed, is_equal_approx(game.board._duration, 0.12 / _progress.pace()))
		await _wait(0.4)
	_progress.speed = 1


## Ads from a fake provider, on the real screens. The rules for when are in tests/ads.gd.
func _ads() -> void:
	var ads := root.get_node("Ads")
	_check("without a provider nothing is offered and nothing kept", not ads.is_processing() and not FileAccess.file_exists("user://ads.cfg"))
	var fake: Object = load("res://tests/fake_ads.gd").new()
	var clock: Object = load("res://tests/fake_ads.gd").Clock.new()
	fake.clock = clock
	var placements: Array[String] = ["puzzle_done", "world_done", "full_solution", "quiet_hour"]
	ads.begin(fake, clock, placements)
	_progress.open_all = true
	_progress.speed = 4
	var open: Array[String] = ["shown"]
	fake.on_show = open  # it stays open until the test closes it

	print("The whole solution")
	var game: Control = await _open("carry-10")
	await _hint(game)
	var offer := "Watch an ad: see the whole solution"
	_check("the button says what it gives", _named(game, offer) != null)
	_check("Show me is still free", _named(game, "Show me") != null)
	_check("and nothing hangs over the edge", root.get_visible_rect().encloses(game._hint_box.get_global_rect()))
	_progress.arrows = true
	game.refresh()
	game._hint_words.text = "Next, move right, and the ringed box you are in moves too."  # the longest there is
	await _wait(0.1)
	_check("with arrow buttons it keeps clear of them", game._pad.all(func(b: Control) -> bool: return not b.get_global_rect().intersects(game._hint_box.get_global_rect())))
	_progress.arrows = false
	game.refresh()
	await _wait(0.1)
	await _tap(_named(game, offer))
	_check("the game and its sound stand still for the ad", paused and not game.can_process() and not root.get_node("Sound").can_process())
	await _press_anywhere()
	_check("pressing back, Escape or anything else does nothing under it", paused and _main._screen == game and game.puzzle.move_count() == 0)
	fake.tell("closed", "full_solution")
	await _wait(0.2)
	_check("closed early: no solution, and the game goes on", not paused and game.puzzle.move_count() == 0 and game._route == "" and game._hint_words.text.begins_with("The ad did not play"))
	_check("Show me is still there", _named(game, "Show me") != null)
	_check("and so is the next ad", _named(game, offer) != null)
	await _tap(_named(game, offer))
	fake.tell("show_failed", "full_solution")
	await _wait(0.2)
	_check("failed to show: the game goes on", not paused and game.puzzle.move_count() == 0 and _named(game, "Show me") != null)
	await _step(game, _first_way(game))
	_check("and can be played", game.puzzle.move_count() == 1 and not game._hint_box.visible)
	await _hint(game)
	await _tap(_named(game, offer))
	fake.tell("earned", "full_solution")
	fake.tell("closed", "full_solution")
	await _wait(0.5)
	_check("watched to the end: the game plays on by itself", game._route != "" and game.puzzle.move_count() > 1)
	await _touch(Vector2(640, 360))
	await _step(game, 0)
	_check("a swipe takes over", game._route == "" and not game.done)
	await _hint(game)
	_check("for the rest of the visit it is free", _named(game, "Show the whole solution") != null or _named(game, "Go back there") != null)
	if _named(game, "Go back there"):
		await _tap(_named(game, "Go back there"))
		await _hint(game)
	var watched: int = fake.shows.size()
	await _tap(_named(game, "Show the whole solution"))
	for i in 200:
		if game.done:
			break
		await _wait(0.05)
	_check("to the last move", game.done and fake.shows.size() == watched)
	_check("which counts as helped, like Show me", _progress.was_helped("carry-10"))
	game = await _open("carry-9")
	fake.ready.clear()
	ads._slots["full_solution"].drop()
	fake.auto = ""
	await _hint(game)
	_check("no loaded ad, no button", _named(game, offer) == null and _named(game, "Show me") != null)
	ads._slots["full_solution"]._try_at = 0.0
	fake.answer("full_solution", true)
	await _wait(0.1)
	_check("it appears when one has loaded", _named(game, offer) != null)
	fake.auto = "load"
	await _touch(Vector2(1000, 700))
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.6)
	_check("back leaves the puzzle as before, without an ad", _main._screen != game and fake.shows.size() == watched)

	print("Between puzzles")
	var second: String = load("res://src/core/catalog.gd").levels(0)[1].id
	ads._diary._first_seen -= 1_000_000.0
	clock.pass_time(3600)
	for i in 10:
		ads.round_done()
	_progress._solved = {}
	await _solved("push-1")
	watched = fake.shows.size()
	await _tap(_named(_main, "Next puzzle"))
	await _wait(0.5)
	_check("none in the first run", fake.shows.size() == watched and _is_at(second))
	for level: Dictionary in load("res://src/core/catalog.gd").levels(0):
		_progress._solved[level.id] = 9
	await _solved("push-1")
	var solved: Control = _main._screen
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.6)
	_check("none on the back button", fake.shows.size() == watched and _main._screen != solved)
	await _solved("push-1")
	solved = _main._screen
	await _touch(Vector2(20, 700))
	_check("tapping beside the solved panel does nothing", _main._screen == solved and solved._solved_box.visible)
	await _tap(_named(_main, "Next puzzle"))
	_check("one after Next puzzle", fake.shows.size() == watched + 1 and fake.shows[-1] == "puzzle_done" and paused)
	await _press_anywhere()
	_check("pressing back, Escape or anything else does nothing under it", paused and _main._screen == solved)
	fake.tell("closed", "puzzle_done")
	await _wait(0.6)
	_check("then comes the next puzzle", not paused and _is_at(second))
	await _step(_main._screen, _first_way(_main._screen))
	_check("and it can be played", _main._screen.puzzle.move_count() == 1)
	await _solved("push-1")
	await _tap(_named(_main, "Next puzzle"))
	await _wait(0.6)
	_check("no second one right after it", fake.shows.size() == watched + 1 and _is_at(second))
	for way: String in ["show_failed", "gone"]:
		ads._diary._since = -INF
		ads._diary._rounds = 50
		await _solved("push-1")
		if way == "gone":
			ads._slots["puzzle_done"].drop()
			fake.auto = "fail"
		await _tap(_named(_main, "Choose a level"))
		if way == "show_failed":
			fake.tell("show_failed", "puzzle_done")
		await _wait(0.6)
		_check("%s: the way on is open" % ("an ad that fails to show" if way == "show_failed" else "no ad loaded"), not paused and _main._screen.get_script().resource_path.ends_with("map_screen.gd"))
	fake.auto = "load"
	ads._diary._since = -INF
	ads._diary._shown = 0
	ads._diary._rounds = 50
	ads._diary._first_seen = clock.now()
	for level: Dictionary in load("res://src/core/catalog.gd").levels(1):
		if not level.side:
			_progress._solved[level.id] = 9
	_progress._solved.erase("enter-1")
	await _solved("enter-1")
	watched = fake.shows.size()
	await _tap(_starts(_main, "Next puzzle"))
	_check("on the first day one after the last main puzzle of a world", fake.shows.size() == watched + 1 and fake.shows[-1] == "world_done")
	fake.tell("closed", "world_done")
	await _wait(0.6)
	_check("and on it goes", not paused and _main._screen.puzzle != null and not _main._screen.done)
	ads._diary._since = -INF
	ads._diary._rounds = 50
	ads._diary._first_seen -= 1_000_000.0
	var last: Vector2i = load("res://src/core/catalog.gd").last_lesson()
	await _solved(load("res://src/core/catalog.gd").levels(last.x)[last.y].id)
	watched = fake.shows.size()
	await _tap(_named(_main, "Now walk out"))
	await _wait(0.6)
	_check("none before the ending", fake.shows.size() == watched and _main._screen.get_script().resource_path.ends_with("ending_screen.gd"))
	_main._open_map(Vector2i(-1, -1), false)
	await _wait(0.6)

	print("The quiet hour")
	offer = "Watch an ad: no ads between puzzles for 1 hour"
	await _tap(_named(_main, "Settings"))
	_check("the button says what it gives", _named(_main._menu, offer) != null)
	_check("no privacy button where none is needed", _named(_main._menu, "Privacy choices") == null)
	await _tap(_named(_main._menu, offer))
	await _press_anywhere()
	_check("nothing reaches the menu under the ad", paused and _main._menu != null)
	fake.tell("closed", "quiet_hour")
	await _wait(0.2)
	_check("closed early: nothing gained, and the menu works", not paused and ads.quiet_left() == 0.0 and _main._menu._quiet_words.visible)
	await _tap(_named(_main._menu, offer))
	fake.tell("earned", "quiet_hour")
	fake.tell("closed", "quiet_hour")
	await _wait(0.2)
	_check("watched to the end: an hour", ads.quiet_left() == 3600.0 and _main._menu._quiet_words.text == "No ads between puzzles for 60 more minutes.")
	_check("and the button is gone", _named(_main._menu, offer) == null)
	await _touch(Vector2(6, 6))
	_check("tapping outside shuts the menu", _main._menu == null and not paused)
	fake.must_choose = true
	await _tap(_named(_main, "Settings"))
	_named(_main._menu, "Privacy choices").grab_focus()  # the list scrolls to it
	await _wait(0.2)
	await _tap(_named(_main._menu, "Privacy choices"))
	_check("the privacy button opens Google's form", fake.privacy_asked == 1)
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.2)
	_check("back shuts the menu", _main._menu == null)


## Everything that could disturb a game that waits for an ad.
func _press_anywhere() -> void:
	for at in [Vector2(6, 6), Vector2(640, 360), Vector2(1270, 710), Vector2(60, 60)]:
		await _touch(at)
	await _swipe(Vector2(640, 360), Vector2(740, 360))
	await _key(KEY_ESCAPE)
	await _key(KEY_ENTER)
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.1)


func _solved(id: String) -> void:
	var game: Control = await _open(id)
	game._play_out(_solution(game))
	for i in 400:
		if game.done:
			break
		await _wait(0.02)
	await _wait(0.1)


func _is_at(id: String) -> bool:
	return _main._screen.get("puzzle") != null and _main._screen.puzzle.id == id


func _first_way(game: Control) -> int:
	return "urdl".find(_solution(game)[0])


func _ending() -> void:
	print("The ending")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var last: Vector2i = catalog.last_lesson()
	for w in last.x + 1:
		for i in catalog.main_count(w):
			_progress._solved[catalog.levels(w)[i].id] = 10
	var id: String = catalog.levels(last.x)[last.y].id
	_progress._solved.erase(id)
	_check("without the last lesson the rest is shut", not range(last.x + 1, catalog.WORLDS.size()).any(catalog.is_world_open))
	_main._open_map(Vector2i(-1, -1), false)
	await _wait(0.5)
	await _tap(_named(_main, "Settings"))
	_check("nobody is told that there is an ending", _named(_main._menu, "Walk out again") == null)
	await _tap(_named(_main._menu, "Close"))
	_main._open_game(last.x, last.y, Rect2())
	await _wait(0.5)
	_progress.speed = 4
	_main._screen.refresh()
	await _solve(_main._screen)
	_check("three worlds open", range(last.x + 1, catalog.WORLDS.size()).all(catalog.is_world_open))
	await _tap(_named(_main._screen, "Now walk out"))
	await _wait(0.5)
	var out: Control = _main._screen
	_check("the way out opens", out.has_method("_out") and out._out() == 0)
	_check("with its own tune", root.get_node("Sound").now_playing() == "ending")
	var said := {}
	for i in 60:
		said[out._title.text] = true
		if out._out() == 9:
			break
		await _step(out, _way_out(out))
	_check("one can walk all the way out", out._out() == 9)
	_check("each room says something else", said.size() == 10)
	_check("the count is the real one", said.has("%d puzzles" % _progress._solved.size()))
	_check("the last words name the worlds that opened", ["Hard nuts", "Odds and ends", "Gallery"].all(func(s: String) -> bool: return out._words.text.contains(s)))
	var places := {}
	for b in out.board.puzzle.boxes.size():
		if out.board.puzzle.boxes[b].name == "toy":
			places[out.board.puzzle.pos[b]] = true
	_check("there is a toy for every world", places.size() == catalog.WORLDS.size())
	_check("reaching it is an achievement", _progress.has_earned("ending"))
	await _tap(_named(out, "Back to the map"))
	await _wait(0.5)
	_check("then back to the map", _main._screen.has_signal("level_chosen"))
	await _tap(_named(_main, "Menu") if _named(_main, "Menu") else _named(_main, "Settings"))
	await _tap(_named(_main._menu, "Walk out again"))
	await _wait(0.5)
	_check("it can be seen again from the settings", _main._screen.has_method("_out"))
	await _tap(_named(_main._screen, "Menu"))
	await _tap(_named(_main._menu, "Back to the map"))
	await _wait(0.5)
	_check("and left half way", _main._screen.has_signal("level_chosen"))
	_progress.speed = 1


## Which way to go in the ending: first beside the door, then through it.
func _way_out(out: Control) -> int:
	var p: RefCounted = out.board.puzzle
	var at: Vector3i = p.pos[p.player()]
	var room: RefCounted = p.rooms[at.x]
	var door: int = [1, 2, 3, 0][out._out() % 4]
	var middle: int = room.size / 2
	var off := (at.z if door % 2 == 1 else at.y) - middle
	if off == 0 and p.box_at(at.x, at.y + p.DIRS[door].x, at.z + p.DIRS[door].y) < 0:
		return door
	# Round the box that was just left, which stands in the middle.
	var along: int = (at.y if door % 2 == 1 else at.z) - middle
	var ahead: int = 1 if door in [1, 2] else -1
	if along * ahead > 0:
		return (2 if off < 0 else 0) if door % 2 == 1 else (1 if off < 0 else 3)
	if off == 0:
		return 0 if door % 2 == 1 else 1
	return door


func _gallery() -> void:
	print("Gallery")
	_progress.open_all = true
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var kinds := {}
	var w: int = catalog.WORLDS.size() - 1
	for i in catalog.levels(w).size():
		_main._open_game(w, i, Rect2())
		await _wait(0.45)
		var game: Control = _main._screen
		var kind: String = game.board.get_script().get_global_name()
		kinds[kind] = kinds.get(kind, 0) + 1
		_check("%s is drawn as %s" % [game.puzzle.id, kind], kind.to_lower().begins_with(catalog.levels(w)[i].style))
	_check("three of each", kinds.size() == 3 and kinds.values().all(func(n: int) -> bool: return n == 3))
	_progress.speed = 4
	for i in [0, 3, 6]:
		_main._open_game(w, i, Rect2())
		await _wait(0.45)
		await _hint(_main._screen)
		await _solve(_main._screen)
		_check("%s is solved by touch" % _main._screen.puzzle.id, _main._screen.done)
	_main._open_map(Vector2i(w, -1), false)
	await _wait(0.5)
	_check("the map shows them that way too", _main._screen.board._previews.values().any(func(view: Control) -> bool: return view.get_script().get_global_name() == "PencilBoard"))
	_progress.speed = 1


func _put(cell: Vector2i) -> void:
	var board: Control = _main._screen._board
	await _touch(board.global_position + board.middle_of(cell))


func _maker() -> void:
	print("Making a puzzle")
	var drafts: GDScript = load("res://src/core/draft.gd")
	await _tap(_named(_main, "Settings"))
	await _tap(_named(_main._menu, "My puzzles"))
	await _wait(0.5)
	_check("the list opens, empty", _main._screen.has_signal("edit_wanted") and _mine.ids().is_empty())
	await _tap(_named(_main, "Make a puzzle"))
	await _wait(0.5)
	var maker: Control = _main._screen
	_check("the maker opens", maker.has_signal("try_wanted"))
	await _tap(maker._back)
	await _wait(0.5)
	_check("a puzzle nobody touched is not kept", _mine.ids().is_empty())
	await _tap(_named(_main, "Make a puzzle"))
	await _wait(0.5)
	maker = _main._screen
	var d: RefCounted = maker.draft
	await _put(Vector2i(2, 1))
	_check("a tap puts a wall", d.walls.has(Vector3i(0, 2, 1)))
	var board: Control = maker._board
	var a: Vector2 = board.global_position + board.middle_of(Vector2i(2, 4))
	var b: Vector2 = board.global_position + board.middle_of(Vector2i(4, 4))
	_finger(a, true)
	await _wait(0.03)
	for i in 5:
		_drag(a.lerp(b, i / 4.0))
		await _wait(0.03)
	_finger(b, false)
	await _wait(0.1)
	_check("a drag draws a line of them", [2, 3, 4].all(func(x: int) -> bool: return d.walls.has(Vector3i(0, x, 4))))
	await _tap(maker._undo)
	_check("one undo takes the line away", not maker.draft.walls.has(Vector3i(0, 3, 4)))
	await _tap(maker._tiles["floor"])
	await _put(Vector2i(2, 1))
	_check("rubbing out clears it", not maker.draft.walls.has(Vector3i(0, 2, 1)))
	await _tap(maker._tiles["room A"])
	await _put(Vector2i(3, 1))
	await _put(Vector2i(5, 5))
	_check("a second box A is a twin", maker.draft.thing_at(Vector3i(0, 5, 5)).kind == "twin")
	await _tap(maker._tiles["flip"])
	await _put(Vector2i(5, 5))
	_check("it can be turned round", maker.draft.thing_at(Vector3i(0, 5, 5)).flip)
	await _tap(maker._tiles["eyes"])
	await _put(Vector2i(3, 1))
	_check("and given eyes", maker.draft.thing_at(Vector3i(0, 3, 1)).eyes)
	await _tap(maker._tiles["endless"])
	await _put(Vector2i(1, 5))
	_check("an endless box is for a room", maker.draft.thing_at(Vector3i(0, 1, 5)).room == "A")
	await _tap(maker._tiles["room B"])
	await _put(Vector2i(1, 1))
	await _tap(maker._tiles["bottom"])
	await _put(Vector2i(1, 1))
	_check("a box can catch those who fall", maker.draft.thing_at(Vector3i(0, 1, 1)).bottom == "A")
	await _tap(maker._tiles["floor"])
	await _put(Vector2i(3, 1))
	_check("when a box goes its twin becomes the box", maker.draft.thing_at(Vector3i(0, 5, 5)).kind == "room")
	await _put(Vector2i(1, 1))
	await _put(Vector2i(1, 5))
	await _put(Vector2i(5, 5))
	await _tap(maker._tiles["player"])
	await _put(Vector2i(1, 2))
	await _put(Vector2i(1, 4))
	_check("there are never more than two of you", maker.draft.things.filter(func(t: RefCounted) -> bool: return t.kind == "player").size() == 2)
	await _tap(maker._tiles["floor"])
	await _put(Vector2i(1, 2))
	await _put(Vector2i(1, 4))
	await _tap(maker._play)
	_check("with nobody in it, it cannot be tried", _main._screen == maker and maker._words.text == "Put yourself in it somewhere.")
	await _tap(maker._tiles["player"])
	await _put(Vector2i(1, 3))
	await _tap(maker._bigger)
	_check("rooms grow", maker.draft.sizes["O"] == 8 and maker.draft.walls.has(Vector3i(0, 7, 3)) and not maker.draft.walls.has(Vector3i(0, 6, 3)))
	await _tap(maker._smaller)
	_check("and shrink", maker.draft.sizes["O"] == 7 and maker.draft.walls.has(Vector3i(0, 6, 3)))
	board.grab_focus()
	maker._choose("wall")
	board._cursor = Vector2i(2, 5)
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)
	_check("keys can build too", maker.draft.walls.has(Vector3i(0, 3, 5)))
	await _tap(maker._more)
	maker._name.text = "  First   try "
	await _tap(_named(maker._sheet, "Going in comes before pushing"))
	await _tap(_named(maker._sheet, "Done"))
	_check("it has a name and a house rule", maker.draft.title == "First try" and maker.draft.rules == ["enterfirst"])
	await _tap(maker._play)
	await _wait(0.5)
	var game: Control = _main._screen
	_check("it can be tried", game.has_signal("next_wanted") and game._title.text == "First try")
	_check("without a hint, as nobody knows the way", game._hint.disabled)
	for i in 3:
		await _step(game, 1)
	await _wait(0.5)
	_check("and solved", game.done)
	_check("which is an achievement", _progress.has_earned("maker"))
	_check("but not one of the game's own puzzles", _progress._solved.is_empty())
	await _tap(_named(game, "Change it"))
	await _wait(0.5)
	_check("Change it goes back to the maker", _main._screen.has_signal("try_wanted"))
	await _tap(_main._screen._back)
	await _wait(0.5)

	print("  The list")
	var id: String = _mine.ids()[0]
	_check("its solution is known", _mine.solution(id) == "rrr" and _mine.is_solved(id))
	await _tap(_named(_main, "Copy First try"))
	var sent: String = _mine.to_send(id)
	_check("copying says so", _main._screen._news.text.begins_with("Copied"))
	await _tap(_named(_main, "Delete First try"))
	_check("deleting asks first", _mine.ids().size() == 1)
	await _tap(_named(_main, "Keep First try"))
	await _tap(_named(_main, "Delete First try"))
	await _tap(_named(_main, "Throw away First try"))
	_check("then it is gone", _mine.ids().is_empty())
	var got: Array = _mine.take_in("Hello!\n%s\nHave fun" % sent)
	_check("a pasted puzzle is taken in", got[1] == "" and _mine.level(got[0]).title == "First try" and _mine.solution(got[0]) == "rrr")
	_main._screen._fill()
	await _wait(0.2)
	await _tap(_named(_main, "Play First try"))
	await _wait(0.5)
	game = _main._screen
	_check("and played, with hints", not game._hint.disabled)
	await _solve(game)
	_check("somebody else's cannot be changed", _named(game, "Change it") == null)
	await _tap(_named(game, "My puzzles"))
	await _wait(0.5)

	print("  Nonsense")
	_check("words are not a puzzle", _mine.take_in("Hello")[1].begins_with("There is no Boxwards"))
	_check("a cut one is damaged", _mine.take_in(sent.left(-5))[1].contains("damaged"))
	var text: String = drafts.fresh().to_text("x")
	_check("a fresh one is sound", drafts.trouble_in(text) == "")
	_check("text and draft say the same", drafts.from_text(text).to_text("x") == text)
	var hard := ["", "level", "level x", "level x\nroom O\n", "level x\nroom Q\n.\n", "level x\nroom O\npq\n*.\n", "level x\nroom O\np*.\n...\n",
		"level x\ntwin a B\nroom O\npa\n*.\n", "level x\nroom O\npA\n*.\n", "level x\nroom O\np.\n*.\nover O 9 9 *", "level x\nrule none\nroom O\np.\n*.\n",
		"level x\nroom O\np.\n*.\nsolution xx", "level x\nroom O\n%s" % ("p*..........\n" + "............\n".repeat(11)), "level x\neps A Q\nroom O\npA\n*.\nroom A\n.\n",
		"level x\nroom O\npy\n..\n", "level x\nroom O\n.y\n*.\n", "level x\ninf a A\nroom O\npa\n*.\nroom A\n.\n", "p.\n*.\n", "level x\nroom O\npA\nA*\nroom A\n.\n"]
	_check("broken text is turned away", hard.all(func(t: String) -> bool: return drafts.trouble_in(t) != ""))
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var sane := 0
	for i in 1500:
		var bytes := text.to_ascii_buffer()
		for k in luck.randi_range(1, 4):
			bytes[luck.randi_range(0, bytes.size() - 1)] = " \n.#pyzwAOB@*aflipred019".to_ascii_buffer()[luck.randi_range(0, 23)]
		var spoiled := bytes.get_string_from_ascii()
		if drafts.trouble_in(spoiled) == "":
			sane += 1
			var p: RefCounted = load("res://src/core/level_file.gd").build(load("res://src/core/level_file.gd").parse(spoiled)[0])
			for d2 in 12:
				p.step(d2 % 4)
	_check("what gets through can be played (%d of 1500)" % sane, sane > 0)


## Things that went wrong once, up to version 0.15.0.
func _glitches() -> void:
	_progress.open_all = true
	print("Too quick")
	var game: Control = await _open("push-1")
	var last := _solution(game)
	for c in last.left(-1):
		await _step(game, "urdl".find(c))
	game._press("urdl".find(last[-1]))
	game.undo()
	await _wait(0.4)
	_check("no undo under the solved panel", game.done and game.puzzle.is_solved() and game._solved_box.visible)
	game = await _open("carry-10")
	await _hint(game)
	await _tap(_named(game, "Show me"))
	_main._open_menu()
	await _wait(0.6)
	_check("the menu holds Show me up", _main._menu != null)
	_named(game, "Undo").grab_focus()
	_check("keys and controllers stay in the menu", not _named(game, "Undo").has_focus())
	_main._close_menu()
	_main._close_menu()
	await _wait(1.6)
	_check("closing it twice is fine, and Show me goes on", game._route == "" and _main._menu == null)
	await _hint(game)
	_check("so a hint can be had again", game._hint_box.visible)
	for on in [true, false]:
		_main._open_menu()
		_progress.arrows = on
		_main._close_menu()
		await _wait(0.2)
		_check("arrow buttons %s, the hint keeps clear of the title" % ("on" if on else "off"), not game._plate.visible or not game._plate.get_rect().intersects(game._hint_box.get_rect()))
	game.hint()
	var asked := Time.get_ticks_msec()
	game._press(_first_way(game))
	_check("a move does not wait for the search", Time.get_ticks_msec() - asked < 700)
	await _wait(0.4)

	print("  Counting")
	game = await _open("carry-10")
	var way := _solution(game)
	for c in way.left(4):
		await _step(game, "urdl".find(c))
	game.hold_place()
	game = await _open("carry-10")
	_check("a level taken up again knows its moves", game.puzzle.move_count() == 4)
	var place: Array[Vector3i] = game.puzzle.snapshot()
	for stamp in [7, null]:  # the rooms were others then, or an older version kept the place
		_progress.hold_place("carry-10", place, 4)
		if stamp == null:
			_progress._resume.erase("stamp")
		else:
			_progress._resume.stamp = stamp
		var again: Control = await _open("carry-10")
		_check("a place in a puzzle that has changed since is not taken up", again.puzzle.move_count() == 0)
	game = await _open("carry-10")
	for c in way.left(4):
		await _step(game, "urdl".find(c))
	game.hold_place()
	game = await _open("carry-10")
	for c in way.substr(4):
		await _step(game, "urdl".find(c))
	await _wait(0.4)
	_check("and counts them all when solved", game.done and _progress.best("carry-10") == way.length())
	game = await _open("carry-10")
	await _step(game, _first_way(game))
	game.restart()
	await _wait(0.3)
	_check("a restart counts from nothing", game.puzzle.move_count() == 0)

	print("  Making")
	_main._open_editor("")
	await _wait(0.5)
	var maker: Control = _main._screen
	maker._tool = "floor"
	await _put(Vector2i(2, 1))
	_check("a tap that changes nothing is nothing to undo", maker._past.is_empty())
	maker._resize(1)
	maker._resize(1)
	for tool: String in ["room A", "endless"]:
		maker._tool = tool
		for y in range(1, 8):
			for x in range(1, 8):
				if not maker.draft.thing_at(Vector3i(0, x, y)):
					maker._on_touched(Vector2i(x, y), true)
	_check("there is an end to boxes", maker.draft.things.size() == load("res://src/core/draft.gd").MOST_BOXES)
	_check("and the most of them can be written down", maker.draft.to_text("x") != "")
	await _wait(0.1)
	var left: Control = maker
	_main._open_mine()
	_check("a screen on its way out takes no more taps", left.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED)
	await _wait(0.5)

	print("  The list")
	var text: String = load("res://src/core/draft.gd").fresh().to_text("x")
	for i in 9:
		_mine.keep("", text.replace("title My puzzle", "title Number %d" % i))
	_main._screen._fill()
	await _wait(0.2)
	var list: ScrollContainer = _main._screen._scroll
	list.scroll_vertical = 300
	await _wait(0.1)
	var was := list.scroll_vertical
	_main._screen._ask(_mine.ids()[4])
	await _wait(0.2)
	_check("asking about one leaves the list where it was", was > 0 and list.scroll_vertical == was)
	var count: int = _mine.ids().size()
	_mine.take_in(_mine.to_send(_mine.ids()[0]))
	_check("the same puzzle is not taken in twice", _mine.ids().size() == count)


func _toast() -> Control:
	for child in _main.get_children():
		if child is Control and "place" in child:
			return child._box
	return null


func _lines(node: Node) -> Array:
	var out := []
	for child in node.get_children():
		if child is MarginContainer and child.focus_mode == Control.FOCUS_ALL:
			out.push_back(child.accessibility_name)
		out.append_array(_lines(child))
	return out


## Every place has its own music, and it picks up where it left off.
func _sound() -> void:
	print("Music")
	var sound: Node = root.get_node("Sound")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var heard := {}
	_check("the map has its tune", sound.now_playing() == "map")
	for w in catalog.WORLDS.size():
		_main._open_game(w, 0, Rect2())
		await _wait(0.45)
		_check("%s plays %s" % [catalog.WORLDS[w].name, catalog.tune(w)], sound.now_playing() == catalog.tune(w) and not heard.has(catalog.tune(w)))
		heard[catalog.tune(w)] = true
	var player: AudioStreamPlayer = _music_player(sound)
	await _wait(1.0)
	var at := player.get_playback_position()
	await _tap(_named(_main._screen, "Menu"))
	_check("settings bring the pause tune", sound.now_playing() == "pause")
	await _slide(_named(_main._menu, "Music volume"), 0.0)
	await _wait(0.9)
	_check("Music at nothing is silence", sound._music.all(func(p: AudioStreamPlayer) -> bool: return not p.playing))
	await _slide(_named(_main._menu, "Music volume"), 0.4)
	_check("turning it up brings it back", sound.now_playing() == "pause")
	await _wait(0.3)
	_check("as loud as the bar says", absf(_music_player(sound).volume_linear - 0.16) < 0.01)
	await _tap(_named(_main._menu, "Back to the puzzle"))
	player = _music_player(sound)
	_check("the world's tune goes on from where it was", sound.now_playing() == catalog.tune(catalog.WORLDS.size() - 1) and player.get_playback_position() >= at)
	await _wait(1.0)
	_check("one tune at a time once the fade is over", sound._music.filter(func(p: AudioStreamPlayer) -> bool: return p.playing).size() == 1)

	var game: Control = _main._screen
	game.puzzle = load("res://src/core/level_file.gd").build(load("res://src/core/level_file.gd").parse("level x-1\nroom A\n#####\n#@..#\n#.p.A\n#...#\n#####\n")[0])
	game.board.show_puzzle(game.puzzle)
	for i in 3:
		await _step(game, 1)
	await _wait(0.3)
	_check("falling out of the world brings the void", game.puzzle.in_void() and sound.now_playing() == "void")
	await _tap(_named(game, "Undo"))
	_check("undo brings the world back", not game.puzzle.in_void() and sound.now_playing() == catalog.tune(game.world))


## A game controller does everything without the screen being touched.
func _pad() -> void:
	print("Controller")
	var map: Control = _main._screen
	await _button(JOY_BUTTON_DPAD_RIGHT)
	await _wait(0.4)
	_check("the cross walks into a world", map.world_here() == 0)
	_check("the words fit a controller", not map._line.text.contains("Swipe"))
	await _button(JOY_BUTTON_B)
	await _wait(0.4)
	_check("B leaves the world", map.world_here() == -1)
	await _button(JOY_BUTTON_A)
	await _wait(0.4)
	_check("A goes into the box ahead", map.world_here() == 0)
	await _button(JOY_BUTTON_START)
	_check("Start opens the settings", _main._menu != null)
	_check("they say what the buttons do", _main._menu.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text.begins_with("Controller")))
	var was := 0.0
	for i in 12:
		if root.gui_get_focus_owner() is HSlider:
			break
		await _button(JOY_BUTTON_DPAD_RIGHT if i == 0 else JOY_BUTTON_DPAD_UP)
	_check("the cross reaches a volume", root.gui_get_focus_owner() is HSlider)
	var bar: HSlider = root.gui_get_focus_owner()
	was = bar.value
	await _button(JOY_BUTTON_DPAD_LEFT)
	_check("and turns it down", bar.value < was)
	while root.gui_get_focus_owner() is HSlider:
		await _button(JOY_BUTTON_DPAD_DOWN)
	var switch: Button = root.gui_get_focus_owner()
	var on := switch.button_pressed
	await _button(JOY_BUTTON_A)
	_check("A works a switch", switch.toggle_mode and switch.button_pressed != on)
	await _button(JOY_BUTTON_A)
	await _button(JOY_BUTTON_START)
	_check("Start closes the settings", _main._menu == null)
	await _button(JOY_BUTTON_START)
	await _button(JOY_BUTTON_B)
	_check("so does B", _main._menu == null)

	_main._open_game(0, 1, Rect2())
	await _wait(0.5)
	var game: Control = _main._screen
	var puzzle: RefCounted = game.puzzle
	var way := "urdl".find(_solution(game)[0])
	var start: Array[Vector3i] = puzzle.snapshot()
	await _button([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT][way])
	_check("one press is one step", puzzle.move_count() == 1)
	await _button(JOY_BUTTON_B)
	_check("B takes it back", puzzle.move_count() == 0)
	await _button(JOY_BUTTON_RIGHT_SHOULDER)
	_check("RB does it again", puzzle.move_count() == 1)
	await _button(JOY_BUTTON_Y)
	_check("Y starts again", puzzle.snapshot() == start)
	var count: int = puzzle.move_count()
	_lean_stick([Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][way])
	await _wait(0.1)
	_check("the stick moves", puzzle.move_count() == count + 1)
	_lean_stick(Vector2.ZERO)
	await _wait(0.6)
	_check("and stops when let go", puzzle.move_count() == count + 1)
	await _button(JOY_BUTTON_Y)
	for step in _solution(game):
		await _button([JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT]["urdl".find(step)])
	await _wait(0.3)
	_check("a puzzle is solved with the cross", game._solved_box.visible)
	await _button(JOY_BUTTON_A)
	await _wait(0.6)
	_check("A goes on to the next puzzle", _main._screen != game and "index" in _main._screen)
	await _button(JOY_BUTTON_BACK)
	await _wait(0.6)
	_check("Back returns to the map", "start" in _main._screen)
	await _touch(Vector2(root.get_visible_rect().size.x * 0.5, 4))
	_check("touching the screen brings the touch words back", not _main._screen.by_pad)


func _button(which: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = which
		e.pressed = down
		e.pressure = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await _wait(0.04)
	await _wait(0.22)


func _lean_stick(to: Vector2) -> void:
	for axis in 2:
		var e := InputEventJoypadMotion.new()
		e.axis = axis as JoyAxis
		e.axis_value = to[axis]
		Input.parse_input_event(e)


## Touch a volume bar at a share of its length.
func _slide(bar: Control, share: float) -> void:
	var rect := bar.get_global_rect()
	await _touch(Vector2(lerpf(rect.position.x + 28.0, rect.end.x - 28.0, share), rect.get_center().y))


func _music_player(sound: Node) -> AudioStreamPlayer:
	return sound._music[sound._playing.find(sound.now_playing())]


## The longest names at several screen shapes, with and without the arrows.
func _check_shapes() -> void:
	print("Screen shapes")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	_progress._solved = {}
	var longest := 0
	for w in catalog.WORLDS.size():
		if catalog.WORLDS[w].name.length() > catalog.WORLDS[longest].name.length():
			longest = w
	var last: int = catalog.levels(longest).size() - 1
	for w in longest + 1:
		for level in catalog.levels(w):
			if level.id != catalog.levels(longest)[last].id:
				_progress._solved[level.id] = 9
	for shape in [Vector2i(1280, 720), Vector2i(1366, 1024), Vector2i(1784, 824)]:
		root.size = shape
		for arrows in [false, true]:
			_progress.arrows = arrows
			for screen in ["map", "level"]:
				if screen == "map":
					_main._open_map(Vector2i(longest, last), false)
				else:
					_main._open_game(longest, last, Rect2())
				await _wait(0.45)
				var out := _strays(_main._screen)
				_check("%s at %dx%d, arrows %s%s" % [screen, shape.x, shape.y, "on" if arrows else "off", "" if out == "" else ": " + out], out == "")
	_progress.arrows = false


## Names the words and buttons that are not fully on the screen.
func _strays(screen: Control) -> String:
	var out := PackedStringArray()
	for child in screen.get_children():
		var seen: bool = child is PanelContainer or child is Button and child.mouse_filter != Control.MOUSE_FILTER_PASS
		if seen and child.visible and not root.get_visible_rect().encloses(child.get_global_rect()):
			out.push_back(child.text if child is Button and child.text else str(child.name))
	return ", ".join(out)


func _walk() -> void:
	print("Walking the map")
	var map: Control = _main._screen
	var home: Vector3i = map.board.puzzle.pos[0]
	var first := _starts(_main, "Blocks,")
	await _tap(first)
	await _wait(0.4)
	_check("tapping a world goes in", map.world_here() == 0)
	_check("extras start locked", _named(_main, "Extra 4, tough, locked").disabled)
	await _touch(_named(_main, "Extra 4, tough, locked").get_global_rect().get_center())
	_check("a locked level does not open", _main._screen == map)
	await _tap(_named(_main, "Back to the worlds"))
	await _wait(0.4)
	_check("Back returns to the worlds", map.world_here() < 0 and map.board.puzzle.pos[0] == home)
	_check("the back button is only shown inside a world", _named(_main, "Back to the worlds") == null)
	await _step(map, 1)
	await _wait(0.4)
	_check("walking against a world goes in", map.world_here() == 0)
	await _step(map, 3)
	await _wait(0.4)
	_check("walking out of its doorway comes back", map.world_here() < 0 and map.board.puzzle.pos[0] == home)
	await _step(map, 1)
	await _wait(0.4)
	await _key(KEY_ESCAPE)
	await _wait(0.4)
	_check("Escape comes back out too", map.world_here() < 0)
	var middle: Vector2 = _starts(_main, "Blocks,").get_global_rect().get_center()
	await _swipe(middle, middle + Vector2(-8, 90))
	_check("a swipe that starts on a box walks", map.board.puzzle.pos[0] == home + Vector3i(0, 0, 1) and map.world_here() < 0)
	await _swipe(middle, middle + Vector2(60, 0))
	_check("and does not also tap it", map.world_here() < 0)
	for d in [1, 1, 0]:  # along the floor, then up against the second world
		await _step(map, d)
	_check("walls and shut boxes stop the player", map.world_here() < 0)
	_main._open_map(Vector2i(0, 1), false)
	await _wait(0.5)
	map = _main._screen
	_check("coming back lands beside the level", map.world_here() == 0 and map._title.text == "Blocks 2")
	_check("no preview or button strays outside the open world", _named(_main, "Toy box, locked") == null)
	map._press(0, false)
	await _wait(0.4)
	_check("holding an arrow does not start a level", _main._screen == map)
	await _step(map, 0)
	await _wait(0.5)
	_check("pushing into a level starts it", _main._screen.has_signal("next_wanted") and _main._screen.index == 1)
	_main._go_back()
	await _wait(0.5)
	await _tap(_named(_main, "Level 1, open"))
	await _wait(0.5)
	_check("tapping a level starts it", _main._screen.has_signal("next_wanted") and _main._screen.index == 0)
	_main._open_map(Vector2i(-1, -1), true)
	await _wait(0.5)
	map = _main._screen
	for w: int in (load("res://src/core/catalog.gd") as GDScript).WORLDS.size():
		_check_reach(map, w)


func _way_through() -> void:
	print("Main path and extras")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var main: int = catalog.main_count(0)
	_progress._solved = {}
	for i in main:
		_progress._solved[catalog.levels(0)[i].id] = 9
	_main._screen.refresh()
	await _tap(_starts(_main, "Blocks,"))
	await _wait(0.5)
	_check("the main path opens the extras", _named(_main, "Extra 4, tough, open") != null)
	await _tap(_named(_main, "Back to the worlds"))
	await _wait(0.5)
	_check("Play leaves the extras for later", _named(_main, "Play Toy box 1") != null)
	_check("a world counts its extras apart", _named(_main, "Blocks, %d of %d solved, 0 of %d extras" % [main, main, catalog.levels(0).size() - main]) != null)
	_progress._solved = {"itself-1": 5}
	_check("a world with solved levels stays open", catalog.is_world_open(4) and not catalog.is_world_open(3))
	var finale: int = catalog.WORLDS.find_custom(func(world: Dictionary) -> bool: return world.file == catalog.CHALLENGE)
	for w in finale - 1:
		for level in catalog.levels(w):
			_progress._solved[level.id] = 9
	_check("the challenge and the world after it are shut until the path is done", not catalog.is_world_open(finale) and not catalog.is_world_open(finale + 1))
	for level in catalog.levels(finale - 1):
		_progress._solved[level.id] = 9
	_check("they open together", catalog.is_world_open(finale) and catalog.is_world_open(finale + 1))
	_check("the challenge's extras are open from the start", catalog.is_level_open(finale, catalog.main_count(finale)) and not catalog.is_level_open(finale, 2))
	_main._open_map(Vector2i(finale, 0), false)
	await _wait(0.6)
	var big: Control = _main._screen
	var began: Vector2 = big.board.box_rects[big.board.box_for(finale, 0)].position
	await _touch(big.board.box_rects[big.board.box_for(finale, 1)].get_center())
	await _wait(0.6)
	_check("a level in the big room opens with a tap", _main._screen.get("world") == finale)
	_main._open_map(Vector2i(finale, catalog.main_count(finale) - 1), false)
	await _wait(0.6)
	big = _main._screen
	_check("the big room's view follows the player", big.board.box_rects[big.board.box_for(finale, 0)].position.y < began.y - 50.0)
	_check("the last level of the big room is in view", root.get_visible_rect().encloses(big.board.box_rects[big.board.box_for(finale, catalog.main_count(finale) - 1)]))
	_main._open_map(Vector2i(-1, -1), true)
	await _wait(0.6)
	for w in catalog.WORLDS.size():
		for level in catalog.levels(w):
			if not level.side:
				_progress._solved[level.id] = 9
			else:
				_progress._solved.erase(level.id)
	_check("after the path, Play offers the extras", catalog.next_unsolved() == Vector2i(0, main))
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
	_check("no arrows until asked for", not game._pad.any(func(b: Control) -> bool: return b.visible))
	_check("the first level says how to move", game._house_rule.is_visible_in_tree() and game._house_rule.text.begins_with("Swipe"))
	var room: Rect2 = game.board.focus
	_check("the room is in the middle of the screen", is_equal_approx(room.get_center().x, game.size.x * 0.5))
	var from: Vector2 = game.size * Vector2(0.9, 0.7)  # where the arrows used to be
	_finger(from, true)
	await _wait(0.03)
	_drag(from + Vector2(-90, 0))
	await _wait(0.2)
	_check("one stroke is one step", game.puzzle.move_count() == 1)
	await _wait(0.6)
	_check("a finger left down keeps going", game.puzzle.move_count() > 1)
	_finger(from + Vector2(-90, 0), false)
	await _wait(0.2)
	var after: int = game.puzzle.move_count()
	await _wait(0.4)
	_check("lifting it stops", game.puzzle.move_count() == after)
	await _tap(game._restart)
	await _tap(game._menu)
	await _tap(_named(_main._menu, "Arrow buttons"))
	await _tap(_named(_main._menu, "Back to the puzzle"))
	_check("switching the arrows on shows them at once", game._pad.all(func(b: Control) -> bool: return b.visible))
	_check("the hint makes way for them", not game._house_rule.visible)
	game.puzzle._history.clear()
	game.puzzle._future.clear()
	game._refresh()
	var start: Array = game.puzzle.pos.duplicate()
	await _step(game, 1)
	_check("right arrow moves", game.puzzle.move_count() == 1)
	await _tap(game._undo)
	_check("undo takes it back", game.puzzle.pos == start)
	await _tap(game._redo)
	_check("redo does it again", game.puzzle.pos != start)
	await _step(game, 3)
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
	await _step(game, 0)
	await _step(game, 2)
	_check("up and down arrows bump the walls without counting", game.puzzle.pos == start)
	await _step(game, 3)
	var held: Array = game.puzzle.pos.duplicate()
	await _tap(game._menu)
	_check("menu opens in a level", _main._menu != null)
	await _tap(_named(_main._menu, "Back to the puzzle"))
	_check("Back to the puzzle returns", _main._menu == null and _main._screen == game)
	await _tap(game._menu)
	await _tap(_named(_main._menu, "Choose another level"))
	await _wait(0.5)
	_check("Choose another level leaves", _main._screen.has_signal("level_chosen") and _main._screen.world_here() == 0)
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
	_check("Choose a level goes to the map", _main._screen.has_signal("level_chosen") and _main._screen.world_here() == 0)
	_check("solved levels are marked", _named(_main, "Level 2, solved") != null)
	_main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.5)
	_check("the Android back button goes up", _main._screen.world_here() < 0)
	await _tap(_named(_main, "Play Blocks 3"))
	await _wait(0.5)
	_check("Play goes to the next puzzle", _main._screen.has_signal("next_wanted") and _main._screen.index == 2)

	_progress.arrows = false
	print("Keys only")
	_main._go_back()
	await _wait(0.5)
	_check("Play has focus", root.gui_get_focus_owner() == _named(_main, "Play Blocks 3"))
	await _key(KEY_ENTER)
	await _wait(0.5)
	_check("Enter opens it", _main._screen.has_signal("next_wanted"))
	await _solve(_main._screen)
	await _key(KEY_ENTER)
	await _wait(0.5)
	_check("Enter goes on to the next", _main._screen.has_signal("next_wanted") and _main._screen.index == 3)

	print("End of a world")
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var last: int = catalog.main_count(0) - 1
	_progress._solved = {}
	for i in last:
		_progress._solved[catalog.levels(0)[i].id] = 9
	_main._open_game(0, last, Rect2())
	await _wait(0.5)
	await _solve(_main._screen)
	_check("the last main level offers the next world", _named(_main, "On to Toy box") != null)
	await _tap(_named(_main, "Try the extras"))
	await _wait(0.5)
	_check("Try the extras opens the first one", _main._screen.world == 0 and _main._screen.index == last + 1)
	_main._open_game(7, 0, Rect2())
	await _wait(0.5)
	await _solve(_main._screen)
	_check("a level with a side doorway is solved", _main._screen._solved_box.visible)


## The first level of each new idea, solved by touch.
func _rules(ids: Array) -> void:
	var catalog: GDScript = load("res://src/core/catalog.gd")
	_progress._solved = {"push-1": 3}  # so the first-time hint is not in the way
	print("New rules")
	for id: String in ids:
		var found := false
		for w in catalog.WORLDS.size():
			for i in catalog.levels(w).size():
				if catalog.levels(w)[i].id == id:
					found = true
					_main._open_game(w, i, Rect2())
		_check("%s is in the game" % id, found)
		await _wait(0.5)
		var rule: Label = _main._screen._house_rule
		_check("%s says when a rule is bent" % id, rule.is_visible_in_tree() == id.begins_with("house") and (rule.text != "") == rule.visible)
		await _solve(_main._screen)
		_check("%s is solved by touch" % id, _main._screen._solved_box.visible)


## Every level of a world has floor in front of it that can be walked to from the doorway.
func _check_reach(map: Control, w: int) -> void:
	var puzzle: RefCounted = map.board.puzzle
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var view: GDScript = load("res://src/game/map_view.gd")
	var seen := {}
	var ok := true
	for i in catalog.levels(w).size():
		var at: Vector2i = view.cell_of_level(w, i)
		var stand: Vector2i = view.cell_before(w, i)
		ok = ok and not seen.has(at) and at.distance_squared_to(stand) == 1 and not puzzle.rooms[w + 1].is_wall(stand.x, stand.y)
		seen[at] = true
	var before: Vector2i = view.cell_of_world(w) + Vector2i.LEFT
	ok = ok and puzzle.box_at(0, before.x, before.y) < 1 and not puzzle.rooms[0].is_wall(before.x, before.y)
	_check("%s and its %d levels can all be walked to" % [catalog.WORLDS[w].name, seen.size()], ok)


func _check(what: String, ok: bool) -> void:
	_ran += 1
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1


func _solve(game: Control) -> void:
	for c: String in _solution(game):
		await _step(game, "urdl".find(c))
	await _wait(0.5)


func _find(node: Node, test: Callable) -> Control:
	if (node is BaseButton or node is Slider) and node.is_visible_in_tree() and test.call(node.accessibility_name if node.accessibility_name else str(node.get("text"))):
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
	if not root.get_visible_rect().encloses(control.get_global_rect()):
		_check("%s is fully on screen" % control.accessibility_name, false)
	await _touch(control.get_global_rect().get_center())


## One step, by arrow button when they are shown and by swiping when not.
func _step(screen: Control, d: int) -> void:
	if screen._pad[d].visible:
		await _tap(screen._pad[d])
	else:
		var middle: Vector2 = root.get_visible_rect().get_center()
		await _swipe(middle, middle + [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT][d] * 90.0)


func _touch(at: Vector2) -> void:
	_finger(at, true)
	await _wait(0.03)
	_finger(at, false)
	await _wait(0.25)


func _swipe(from: Vector2, to: Vector2) -> void:
	_finger(from, true)
	await _wait(0.03)
	_drag(to)
	await _wait(0.03)
	_finger(to, false)
	await _wait(0.25)


func _drag(to: Vector2) -> void:
	var drag := InputEventScreenDrag.new()
	drag.position = root.get_final_transform() * to
	drag.relative = drag.position - _finger_at  # lists scroll by this
	_finger_at = drag.position
	Input.parse_input_event(drag)


func _finger(at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = root.get_final_transform() * at
	_finger_at = e.position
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
	return game.level().solution
