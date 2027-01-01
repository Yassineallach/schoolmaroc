extends SceneTree
## Plays solutions at their usual speed and measures how long a picture takes to make, in a small
## window so that it is the game's own work that counts. Also looks for objects left behind.
##   xvfb-run godot --path . --script tests/speed.gd -- LEVEL...      (level ids)

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_size(Vector2i(446, 206))
	create_timer(100.0).timeout.connect(func() -> void: quit(1))
	var progress := root.get_node("Progress")
	progress.path = "user://test_speed.cfg"
	progress._solved = {}
	progress._resume = {}
	progress._earned = {}
	progress.calm = false
	progress.open_all = true
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await create_timer(0.6).timeout
	var left: Array[int] = []
	for again in 2:
		for id in OS.get_cmdline_user_args():
			for w: int in catalog.WORLDS.size():
				for i: int in catalog.levels(w).size():
					if catalog.levels(w)[i].id == id:
						main._open_game(w, i, Rect2())
			await create_timer(0.6).timeout
			var took: Array[int] = []
			var game: Control = main._screen
			for c: String in game.level().solution:
				game._press("urdl".find(c))
				while true:
					var began := Time.get_ticks_usec()
					await process_frame
					took.push_back(Time.get_ticks_usec() - began)
					if not game.board.is_animating():
						break
			for i in 200:  # the party
				var began := Time.get_ticks_usec()
				await process_frame
				took.push_back(Time.get_ticks_usec() - began)
			took.sort()
			var sum := 0
			for t in took:
				sum += t
			print("%-12s %5d pictures, usual %.2f ms, 19 of 20 under %.2f ms, slowest %.1f ms" % [id, took.size(), took[took.size() / 2] / 1000.0, took[took.size() * 19 / 20] / 1000.0, took[-1] / 1000.0])
		main._open_map(Vector2i(0, 0), true)
		await create_timer(3.0).timeout
		left.push_back(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
	print("objects after the first round %d, after the second %d" % left)
	quit()
