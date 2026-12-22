extends Control
## Owns the current screen and zooms from one to the next, the way the game does.

const ZOOM_TIME := 0.34
const DP := 2.0  # canvas units per dp on a phone

var _screen: Control
var _menu: MenuOverlay
var _moving := false


func _ready() -> void:
	theme = Kit.theme()
	get_window().size_changed.connect(_fit_tablets)
	_fit_tablets()
	Sound.set_mood("calm")
	var held := Progress.held_level()
	for w in Catalog.WORLDS.size():
		for i in Catalog.levels(w).size():
			if not held.is_empty() and Catalog.levels(w)[i].id == held:
				_open_game(w, i, Rect2())
				return
	_open_home(false)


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
			if _screen is GameScreen:
				_screen.release_all()
				_screen.hold_place()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


func _go_back() -> void:
	if _moving:
		return
	if _menu:
		_close_menu()
	elif _screen is GameScreen:
		_open_levels(_screen.world, Rect2(), true)
	elif _screen is LevelScreen:
		_open_home(true)
	elif OS.has_feature("mobile"):
		get_tree().quit()


func _open_home(outward: bool) -> void:
	var home := HomeScreen.new()
	home.world_chosen.connect(func(w: int, from: Rect2) -> void: _open_levels(w, from, false))
	home.level_chosen.connect(_open_game)
	home.menu_wanted.connect(_open_menu)
	Sound.set_mood("calm")
	_show(home, Rect2(), outward)


func _open_levels(world: int, from: Rect2, outward: bool) -> void:
	if _screen is GameScreen:
		_screen.hold_place()
	var levels := LevelScreen.new()
	levels.world = world
	levels.level_chosen.connect(_open_game)
	levels.back_wanted.connect(func() -> void: _open_home(true))
	_show(levels, from, outward)


func _open_game(world: int, index: int, from: Rect2) -> void:
	var game := GameScreen.new()
	game.world = world
	game.index = index
	game.menu_wanted.connect(_open_menu)
	game.levels_wanted.connect(func() -> void: _open_levels(game.world, Rect2(), true))
	game.next_wanted.connect(func() -> void:
		var last := game.index == Catalog.levels(game.world).size() - 1
		_open_game(game.world + 1 if last else game.world, 0 if last else game.index + 1, Rect2()))
	_show(game, from, false)


func _open_menu() -> void:
	if _menu or _moving:
		return
	_menu = MenuOverlay.new()
	_menu.in_level = _screen is GameScreen
	_menu.closed.connect(_close_menu)
	_menu.levels_wanted.connect(func() -> void:
		_close_menu()
		_open_levels(_screen.world, Rect2(), true))
	_menu.progress_cleared.connect(func() -> void:
		if _screen is HomeScreen:
			_screen._rebuild.call_deferred())
	if _screen is GameScreen:
		_screen.release_all()
		_screen.paused = true
	_menu.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_menu)


func _close_menu() -> void:
	_menu.queue_free()
	_menu = null
	if _screen is GameScreen:
		_screen.paused = false
		_screen.apply_settings()


## Swap screens. Going inward the tapped box grows to fill the view; going
## outward the old screen shrinks away.
func _show(next: Control, from: Rect2, outward: bool) -> void:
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
	var tween := create_tween().set_parallel()
	next.modulate.a = 0.0
	if Progress.calm:
		tween.tween_property(next, "modulate:a", 1.0, 0.12)
		tween.tween_property(old, "modulate:a", 0.0, 0.12)
	else:
		tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		var center := from.get_center() if from.has_area() else size * 0.5
		var grow := minf(size.x / from.size.x, 3.5) if from.has_area() else 1.35
		if outward:
			grow = 0.72
		old.pivot_offset = center
		next.pivot_offset = size * 0.5
		next.scale = Vector2.ONE * (1.35 if outward else 0.72)
		tween.tween_property(old, "scale", Vector2.ONE * grow, ZOOM_TIME)
		tween.tween_property(old, "modulate:a", 0.0, ZOOM_TIME * 0.75)
		tween.tween_property(next, "scale", Vector2.ONE, ZOOM_TIME)
		tween.tween_property(next, "modulate:a", 1.0, ZOOM_TIME * 0.7).set_delay(ZOOM_TIME * 0.3)
	tween.chain().tween_callback(func() -> void:
		old.queue_free()
		_moving = false)
