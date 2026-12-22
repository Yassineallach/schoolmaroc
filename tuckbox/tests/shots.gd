extends SceneTree
## Takes screenshots for a visual check, at phone sizes, by driving the real game.
##   xvfb-run godot --path . --script tests/shots.gd -- OUT_DIR WIDTH HEIGHT STEP...
## Steps: home, level:W:I, moves:urdl, wait:SECONDS, menu, levels:W, open_all, shot:NAME

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# Loaded late: named classes would compile before the autoloads exist.
	create_timer(45.0).timeout.connect(func() -> void: quit(1))
	var catalog: GDScript = load("res://src/core/catalog.gd")
	OS.low_processor_usage_mode = false
	var progress := root.get_node("Progress")
	progress.path = "user://test_progress.cfg"
	progress._solved = {}
	progress._resume = {}
	progress.open_all = false
	DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	await _wait(0.2)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.4)
	for step in args.slice(3):
		var s := step.split(":")
		match s[0]:
			"open_all": progress.open_all = true
			"solved":
				for i in int(s[2]):
					progress._solved[catalog.levels(int(s[1]))[i].id] = 9
			"home": main._open_home(true)
			"levels": main._open_levels(int(s[1]), Rect2(), false)
			"level": main._open_game(int(s[1]), int(s[2]), Rect2())
			"menu": main._open_menu()
			"moves":
				for c in s[1]:
					main._screen._press("urdl".find(c))
					while main._screen.board.is_animating():
						await process_frame
			"press": main._screen._press("urdl".find(s[1]))
			"wait": await _wait(float(s[1]))
			"shot":
				await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(args[0] + "/" + s[1] + ".png")
		if s[0] in ["home", "levels", "level", "menu"]:
			await _wait(0.6)
	quit()


func _wait(sec: float) -> void:
	await create_timer(sec).timeout
