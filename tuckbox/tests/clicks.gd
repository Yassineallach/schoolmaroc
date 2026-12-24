extends SceneTree
## Works every control with real touch, mouse and key events and checks what happened.
##   xvfb-run godot --path . --script tests/clicks.gd -- menus|map|play|pad|rules|rules2|sound|awards|proofs

var _main: Control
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
	_progress.open_all = false
	_progress.arrows = false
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
	for key in ["Vibration", "Marks on boxes", "Arrow buttons", "Less movement", "Open all (test build)"]:
		var field: String = {"Vibration": "vibration", "Marks on boxes": "shapes", "Arrow buttons": "arrows", "Less movement": "calm"}.get(key, "open_all")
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

	print("  Old saves")
	_progress._earned = {}
	_progress._solved = {}
	list.review()
	_check("nothing for nothing", list.earned_count() == 0)
	for i in 26:
		for level: Dictionary in catalog.levels(i).slice(0, 4):
			_progress._solved[level.id] = 999
	_progress._solved["push-0"] = 1  # one that has left the game
	list.review()
	_check("solved levels are credited", ["in", "itself", "eat", "endless_in", "endless_out", "mirror", "eyes", "wall", "solve_25", "solve_100", "everywhere", "nut"].all(_progress.has_earned))
	_check("only for what is certain", not ["lift", "solve_200", "extra_50", "world", "spare", "nuts", "all"].any(_progress.has_earned))
	_check("levels that are gone do not count", list.progress("all") == Vector2i(104, 414))
	var long: Dictionary = catalog.levels(0).filter(func(level: Dictionary) -> bool: return level.solution.length() >= 20)[0]
	_progress._solved[long.id] = long.solution.length() + 1
	list.review()
	_check("one step too many is not the shortest", not _progress.has_earned("spare"))
	_progress._solved[long.id] = long.solution.length()
	list.review()
	_check("the shortest is", _progress.has_earned("spare"))
	for i in 26:
		for level: Dictionary in catalog.levels(i):
			_progress._solved[level.id] = 999
	list.review()
	_check("solving everything earns every deed", list.DEEDS.all(func(a: Dictionary) -> bool: return _progress.has_earned(a.id)))

	print("  The list")
	await _tap(_named(_main._screen, "Menu"))
	await _tap(_starts(_main._menu, "Achievements: %d of 24" % list.earned_count()))
	_check("the button opens the list", _main._menu._page == "awards")
	var lines := _lines(_main._menu)
	_check("every achievement has its line", lines.size() == 24)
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
	_check("extras start locked", _named(_main, "Extra 4, locked").disabled)
	await _touch(_named(_main, "Extra 4, locked").get_global_rect().get_center())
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
	_check("the main path opens the extras", _named(_main, "Extra 4, open") != null)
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
	var catalog: GDScript = load("res://src/core/catalog.gd")
	return catalog.levels(game.world)[game.index].solution
