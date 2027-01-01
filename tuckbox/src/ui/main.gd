extends Control
## Owns the current screen and zooms from one to the next, the way the game does.

const ZOOM_TIME := 0.34

var _screen: Screen
var _menu: MenuOverlay
var _moving := false


func _ready() -> void:
	# Godot leaves these two out of its own list for controllers.
	_teach("ui_accept", JOY_BUTTON_A)
	_teach("ui_cancel", JOY_BUTTON_B)
	theme = Kit.theme()
	get_window().size_changed.connect(_fit_tablets)
	_fit_tablets()
	Sound.set_tune("map")
	var toast := Toast.new()
	toast.place = func() -> Vector3: return _screen.free_spot()
	add_child(toast)
	Achievements.review()
	MapView.take_as_seen()
	var held := Progress.held_level()
	for w in Catalog.WORLDS.size():
		for i in Catalog.levels(w).size():
			if not held.is_empty() and Catalog.levels(w)[i].id == held:
				_open_game(w, i, Rect2())
				return
	_open_map(Vector2i(-1, -1), false)


func _teach(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.device = -1  # any controller
	InputMap.action_add_event(action, event)


## Keep controls thumb-sized on tablets instead of growing with the screen.
func _fit_tablets() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := Vector2(get_window().size) / Vector2(1280, 720)
	var dp_per_unit := minf(window.x, window.y) * 160.0 / DisplayServer.screen_get_dpi()
	get_window().content_scale_factor = clampf(0.61 / dp_per_unit, 0.5, 1.0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			_screen.release_all()
			if _screen is GameScreen:
				_screen.hold_place()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			_fill_phone()


## Android puts its bars back over the game after a visit to another app, and Godot leaves them there.
func _fill_phone() -> void:
	if OS.has_feature("android"):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.button_index == JOY_BUTTON_START and event.pressed:
		get_viewport().set_input_as_handled()
		if _menu:
			_close_menu()
		else:
			_open_menu()
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	if _moving or Ads.is_showing():
		return
	if _menu:
		if not _menu.go_back():
			_close_menu()
	elif _screen.go_back():
		pass
	elif OS.has_feature("mobile"):
		get_tree().quit()


func _open_map(start: Vector2i, outward: bool) -> void:
	if _screen is GameScreen:
		_screen.hold_place()
	if outward:
		Sound.play("exit", -7.0)
	var map := MapScreen.new()
	map.start = start
	map.level_chosen.connect(_open_game)
	map.menu_wanted.connect(_open_menu)
	map.worlds_wanted.connect(_open_menu.bind("worlds"))
	_show(map, Rect2(), outward)


func _open_game(world: int, index: int, from: Rect2) -> void:
	var game := GameScreen.new()
	game.world = world
	game.index = index
	game.menu_wanted.connect(_open_menu)
	game.levels_wanted.connect(func() -> void: _open_map(Vector2i(game.world, game.index), true))
	game.next_wanted.connect(func(w: int, i: int) -> void:
		Sound.play("enter", -5.0)
		_open_game(w, i, Rect2()))
	game.ending_wanted.connect(_open_ending)
	_show(game, from, false)


func _open_ending() -> void:
	var ending := EndingScreen.new()
	ending.menu_wanted.connect(_open_menu)
	ending.left.connect(func() -> void: _open_map(Vector2i(Catalog.last_lesson().x + 1, -1), true))
	_show(ending, Rect2(), false)


func _open_mine() -> void:
	var mine := MineScreen.new()
	mine.left.connect(func() -> void: _open_map(Vector2i(-1, -1), true))
	mine.edit_wanted.connect(_open_editor)
	mine.play_wanted.connect(_open_own.bind(false))
	_show(mine, Rect2(), _screen is EditorScreen or _screen is GameScreen)


func _open_editor(id: String) -> void:
	var editor := EditorScreen.new()
	editor.id = id
	editor.left.connect(_open_mine)
	editor.try_wanted.connect(_open_own.bind(true))
	_show(editor, Rect2(), _screen is GameScreen)


## Play a puzzle of the player's own, from the list or while it is being made.
func _open_own(id: String, being_made: bool) -> void:
	var game := GameScreen.new()
	game.own = Mine.level(id)
	game.being_made = being_made
	game.menu_wanted.connect(_open_menu)
	game.levels_wanted.connect(_open_mine)
	game.change_wanted.connect(_open_editor.bind(id))
	_show(game, Rect2(), false)


func _open_menu(page := "") -> void:
	if _menu or _moving or _screen is MineScreen or _screen is EditorScreen:
		return
	Sound.set_aside("pause")
	_menu = MenuOverlay.new()
	_menu.start_page = page
	_menu.in_level = not _screen is MapScreen
	_menu.way_out = _way_out()
	_menu.closed.connect(_close_menu)
	_menu.levels_wanted.connect(func() -> void:
		_close_menu()
		_screen.go_back())
	_menu.mine_wanted.connect(func() -> void:
		_close_menu()
		_open_mine())
	_menu.ending_wanted.connect(func() -> void:
		_close_menu()
		_open_ending())
	_menu.world_wanted.connect(func(w: int) -> void:
		_close_menu()
		_screen.go_to(w))
	_menu.progress_cleared.connect(func() -> void:
		if _screen is MapScreen:
			_screen.refresh.call_deferred())
	_screen.release_all()
	_screen.paused = true
	_shut(_screen, true)
	_menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_menu)


func _way_out() -> String:
	if _screen is GameScreen and not _screen.own.is_empty():
		return "Back to the maker" if _screen.being_made else "My puzzles"
	return "Choose another level" if _screen is GameScreen else "Back to the map"


func _close_menu() -> void:
	if _menu == null:
		return  # two ways of closing it, both at once
	_menu.leave()
	_menu = null
	Sound.set_aside("")
	_screen.paused = false
	_shut(_screen, false)
	_screen.refresh()


## Keep fingers, keys and controllers off a screen that lies under the menu or is leaving.
func _shut(screen: Screen, shut: bool) -> void:
	screen.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED if shut else Control.MOUSE_BEHAVIOR_INHERITED
	screen.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if shut else Control.FOCUS_BEHAVIOR_INHERITED


## Swap screens. Going inward the tapped box grows to fill the view; going
## outward the old screen shrinks away.
func _show(next: Screen, from: Rect2, outward: bool) -> void:
	if _moving:
		next.free()
		return
	var old := _screen
	_screen = next
	next.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(next)
	if old == null:
		return
	_moving = true
	old.process_mode = Node.PROCESS_MODE_DISABLED
	_shut(old, true)  # a second tap must not reach it
	var tween := create_tween().set_parallel()
	next.modulate.a = 0.0
	var fast := Progress.zoom_pace()
	if fast == 0.0:
		tween.tween_property(next, "modulate:a", 1.0, 0.12)
		tween.tween_property(old, "modulate:a", 0.0, 0.12)
	else:
		tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		var center := from.get_center() if from.has_area() else size * 0.5
		var grow := minf(size.x / from.size.x, 3.5) if from.has_area() else 1.35
		var time := ZOOM_TIME / fast
		if outward:
			grow = 0.72
		old.pivot_offset = center
		next.pivot_offset = size * 0.5
		next.scale = Vector2.ONE * (1.35 if outward else 0.72)
		tween.tween_property(old, "scale", Vector2.ONE * grow, time)
		tween.tween_property(old, "modulate:a", 0.0, time * 0.75)
		tween.tween_property(next, "scale", Vector2.ONE, time)
		tween.tween_property(next, "modulate:a", 1.0, time * 0.7).set_delay(time * 0.3)
	tween.chain().tween_callback(func() -> void:
		old.queue_free()
		_moving = false)
