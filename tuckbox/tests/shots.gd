extends SceneTree
## Takes screenshots for a visual check, at phone sizes, by driving the real game.
##   xvfb-run godot --path . --script tests/shots.gd -- OUT_DIR WIDTH HEIGHT STEP...
## Steps: arrows, calm, set:SETTING:VALUE, page:NAME (of the menu), scroll:DOWN, home, level:W:I, moves:urdl, frames:NAME:DIRECTION, wait:SECONDS, menu, awards[:SCROLL], ending, mine, editor[:FILE], hint, earn:IDS, levels:W[:I], solve:LEFT_OVER, last, do:METHOD, to_map, film:NAME:PICTURES:EVERY, ads (fake ones, all loaded), quiet (an hour of it), open_all, shot:NAME

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	# Loaded late: named classes would compile before the autoloads exist.
	create_timer(45.0).timeout.connect(func() -> void: quit(1))
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var achievements: GDScript = load("res://src/core/achievements.gd")
	OS.low_processor_usage_mode = false
	var progress := root.get_node("Progress")
	progress.path = "user://test_progress.cfg"
	progress._solved = {}
	progress._resume = {}
	progress._earned = {}
	load("res://src/core/mine.gd").path = "user://test_mine_%d.cfg" % OS.get_process_id()
	progress.open_all = false
	progress.arrows = false
	DisplayServer.window_set_size(Vector2i(int(args[1]), int(args[2])))
	await _wait(0.2)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.4)
	for step in args.slice(3):
		var s := step.split(":")
		match s[0]:
			"arrows": progress.arrows = true
			"calm": progress.calm = true
			"set": progress.set(s[1], str_to_var(s[2]))
			"page": main._open_menu(s[1])
			"scroll": main._menu._scroll.scroll_vertical = int(s[1])
			"open_all": progress.open_all = true
			"solved":
				for i in mini(int(s[2]), catalog.levels(int(s[1])).size()):
					progress._solved[catalog.levels(int(s[1]))[i].id] = 9
			"home": main._open_map(Vector2i(-1, -1), true)
			"levels": main._open_map(Vector2i(int(s[1]), int(s[2]) if s.size() > 2 else -1), false)
			"level": main._open_game(int(s[1]), int(s[2]), Rect2())
			"menu": main._open_menu()
			"ads":
				var ads := root.get_node("Ads")
				var fake: Object = load("res://tests/fake_ads.gd").new()
				fake.clock = load("res://tests/fake_ads.gd").Clock.new()
				fake.must_choose = true
				var all: Array[String] = ["puzzle_done", "world_done", "full_solution", "quiet_hour"]
				ads.begin(fake, fake.clock, all)
				ads._diary._seen_one = true
			"quiet": root.get_node("Ads")._diary.be_quiet()
			"ending": main._open_ending()
			"mine": main._open_mine()
			"editor":
				main._open_editor("" if s.size() == 1 else load("res://src/core/mine.gd").keep("", FileAccess.get_file_as_string(s[1])))
			"tool": main._screen._choose(s[1].replace("+", " "))
			"room": main._screen._show_room(s[1])
			"sheet": main._screen._open_sheet()
			"hint":
				main._screen.hint()
				while main._screen._guide:
					await process_frame
			"awards":
				main._open_menu()
				main._menu._turn_to("awards")
				if s.size() > 1:
					await _wait(0.2)
					main._menu._scroll.scroll_vertical = int(s[1])
			"earn": progress.earn(PackedStringArray(Array(s[1].split(",")) if s[1] != "all" else (achievements.FINDS + achievements.DEEDS).map(func(a: Dictionary) -> String: return a.id)))
			"moves":
				for c in s[1]:
					main._screen._press("urdl".find(c))
					while main._screen.board.is_animating():
						await process_frame
			"press": main._screen._press("urdl".find(s[1]))
			"frames":  # frames:NAME:DIRECTION, five pictures of one step
				main._screen._press("urdl".find(s[2]))
				var board: Control = main._screen.board
				board.set_process(false)
				for i in 5:
					board._process(0.05)
					await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(args[0] + "/%s%d.png" % [s[1], i])
				board.set_process(true)
			"solve":  # all of it but the last so many moves
				var all: String = main._screen.level().solution
				for c in all.left(all.length() - int(s[1])):
					main._screen._press("urdl".find(c))
					while main._screen.board.is_animating():
						await process_frame
			"last": main._screen._press("urdl".find(main._screen.level().solution.right(1)))
			"do": main._screen.call(s[1])
			"to_map": main._open_map(Vector2i(main._screen.world, main._screen.index), true)
			"film":  # film:NAME:PICTURES:EVERY, with --fixed-fps 60 before --script
				for i in int(s[2]):
					for skip in int(s[3]):
						await process_frame
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(args[0] + "/%s%02d.png" % [s[1], i])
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
