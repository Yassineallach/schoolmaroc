extends Node
## Visual QA: drives the real game and saves screenshots.
## godot --path . --rendering-driver opengl3 res://tests/shots.tscn -- <out_dir> <scenario>

var main
var out := "/tmp"
var scenario := "menu"

## A crew show from the choice of shows to the winner, with pictures on the way. what: all, or some of meet play stand five out crown
func _crew_show(kind: String, what := "all", id := "") -> void:
	seed(5)
	var want := func(p: String) -> bool: return what == "all" or what.contains(p)
	if want.call("meet"):
		main.ui.show_screen("shows")
		await _wait(0.5)
		await _shot(kind + "_shows")
	main.start_show(kind)
	if want.call("meet"):
		await _wait(2.4)
		await _shot(kind + "_meet")
	main.show.plan[0].id = id if id != "" else ("whirly" if kind == "crews" else "starfall")
	var mine: Array = main.player.crew.members
	if want.call("play") or want.call("stand"):
		main.crew_go()
		if want.call("play"):
			await _wait(1.0)
			await _shot(kind + "_card")
		main.intro_t = 0.05
		await _wait(1.6)
		if want.call("play"):
			await _shot(kind + "_count")
			main.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
			await _wait(9.0)
			await _shot(kind + "_play")
		main.rnd.play_time = 400.0
		while main.state != "results":
			await _wait(0.1)
		if want.call("stand"):
			await _wait(1.0)
			await _shot(kind + "_stand1")
			await _wait(1.8)
			await _shot(kind + "_stand2")
			await _wait(5.0)
			await _shot(kind + "_stand3")
			main.ui.screens.results.get_meta("parts").cover.visible = true
			await _wait(0.3)
			await _shot(kind + "_ranking")
	if want.call("five"):
		# a high five in the middle of the field
		if main.state == "crew":
			main.crew_go()
			main.intro_t = 0.05
			await _wait(5.2)
		var at: Vector3 = main.player.global_position + Vector3(0, 0, -3)
		for i in mine.size():
			mine[i].brain = null
			mine[i].five_cd = 0.0
			mine[i].input.x = 0.0
			mine[i].input.z = 0.0
			mine[i].respawn(at + Vector3([0, 1.3, -2.6, 3.6][i], 0.4, [0, 0, -1.5, -2.5][i]), PI)
		await _wait(0.5)
		main.ui.toast_box.hide()
		main.player.high_five(mine[1])
		await _wait(0.12)
		await _shot(kind + "_five")
		main.ui.toast_box.show()
	if want.call("out"):
		main.show.plan[1].id = "honeycomb"
		main.show.idx = 1
		main.show.alive = main.show.all.duplicate()
		main._free_pals()
		main._next_round()
		main.intro_t = 0.05
		await _wait(4.5)
		main.rnd.eliminate(main.player)
		await _wait(3.5)
		await _shot(kind + "_out")
	if want.call("crown"):
		main.show.plan = [{"id": "summit", "target": 1, "final": true}]
		main.show.idx = 0
		main.show.alive = main.show.all.slice(0, main.show.crew * 2)
		main._free_pals()
		main._next_round()
		main.intro_t = 0.05
		await _wait(4.0)
		main.rnd.qualify(mine[1])
		while main.state != "victory":
			await _wait(0.1)
		for i in 4:
			await _wait([1.2, 1.6, 2.6, 3.4][i])
			await _shot("%s_crown%d" % [kind, i + 1])

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		scenario = args[1]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await _wait(2.0)
	match scenario:
		"rewards":
			# the goals and the screen after a show, with made-up progress (the save is put back)
			var kept: Dictionary = G.data.duplicate(true)
			G.data.progress = {"xp": 900, "level": 18, "wins": 3, "shows": 41, "rounds_qualified": 80}
			G.data.goals = {}
			Goals.day_is = 20900
			Goals.count({"shows": 1, "rounds": 3, "through": 2, "jumps": 40, "emotes": 3, "dives": 6, "races": 1, "others": 1, "clean": 1, "top": 1})
			main.ui.show_screen("menu")
			await _wait(0.6)
			await _shot("menu_goals")
			main.ui.show_screen("goals")
			await _wait(0.6)
			await _shot("goals")
			main.open_customize()
			for t in ["hats", "extras", "patterns", "skins"]:
				main.ui.cust_tab = t
				main.ui._fill_customize()
				await _wait(0.4)
				await _shot("wardrobe_" + t)
			main.close_customize()
			main.start_show("classic")
			await _wait(0.2)
			main.show.merge({"tally": {"rounds": 4, "through": 4, "jumps": 90, "dives": 20, "emotes": 7, "races": 2, "others": 2, "clean": 1, "top": 1}, "idx": 3, "tallied": 3, "qualified_rounds": 4, "reached_final": true, "won": true}, true)
			main.to_rewards()
			await _wait(4.0)
			await _shot("rewards")
			main.to_menu()
			Goals.day_is = -1
			G.data = kept
			G.write_save()
		"pairs", "crews":
			await _crew_show(scenario, args[2] if args.size() > 2 else "all", args[3] if args.size() > 3 else "")
		"menu":
			await _shot("menu")
			main.ui.show_screen("shows")
			await _wait(0.5)
			await _shot("shows")
			main.ui.show_screen("practice")
			await _wait(0.5)
			await _shot("practice")
			for sc in main.ui.root.find_children("*", "ScrollContainer", true, false):
				if sc.is_visible_in_tree():
					sc.scroll_vertical = 476
			await _wait(0.3)
			await _shot("practice2")
			main.open_customize()
			await _wait(1.2)
			await _shot("customize")
			main.ui.cust_tab = "hats"
			main.ui._fill_customize()
			await _wait(0.3)
			await _shot("customize_hats")
			main.close_customize()
			main.ui.open_settings("menu")
			await _wait(0.5)
			await _shot("settings")
			main.ui.show_screen("keys")
			await _wait(0.5)
			await _shot("keys")
			G.data.look.skin = "dino"
			main.preview_look()
			main.open_customize()
			main.ui.cust_tab = "colors"
			main.ui._fill_customize()
			await _wait(1.5)
			await _shot("customize_dino")
		"flow":
			# practice the final with autopilot; capture whatever end screen comes up
			main.autoplay = true
			main.start_practice("summit")
			main.rnd.player.brain = BotBrain.new(main.player, main.rnd, {"type": "speedy", "speed": 1.03, "skill": 1.0, "caution": 0.5, "aggression": 0.0, "mistake": 0.0, "wobble": 0.0, "dive": 0.3})
			Engine.time_scale = 3.0
			while main.state != "results" and main.state != "victory":
				await _wait(0.5)
			Engine.time_scale = 1.0
			await _wait(2.5)
			await _shot("end_" + main.state)
			if main.state == "victory":
				main.to_rewards()
			else:
				main.results_continue()
			await _wait(1.5)
			await _shot("rewards")
			main.to_menu()
			main.start_practice("hammer")
			main.rnd.player.brain = null
			Engine.time_scale = 3.0
			while main.state != "results":
				await _wait(0.5)
			Engine.time_scale = 1.0
			await _wait(2.0)
			await _shot("end_results_race")
		"clip":
			# short gameplay clip: use with --write-movie; third argument is the round, fourth the seconds
			# recording is slower than real time, so automatic quality would step down
			G.data.settings.quality = "high"
			main._apply_settings()
			main.autoplay = true
			main.filming = true
			main.start_practice(args[2])
			main.player.persona = {"type": "speedy", "speed": 1.0, "skill": 1.0, "caution": 0.6, "aggression": 0.0, "mistake": 0.0, "wobble": 0.1, "dive": 0.3}
			main.rnd.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
			main.intro_t = 0.05
			await get_tree().create_timer(0.3).timeout
			main.rnd.countdown = 0.8
			main.ui.controls.show_touch = false
			print("clip starts at frame ", Engine.get_process_frames())
			await get_tree().create_timer(float(args[3])).timeout
		"fall":
			# walking off the edge: the camera stays up and looks down
			main.start_practice("hammer")
			main.intro_t = 0.05
			await _wait(0.4)
			main.rnd.countdown = 0.1
			main.player.pending_tp = Vector3(0, 0.9, -22)
			await _wait(0.8)
			await _shot("fall_bridge")
			main.player.pending_tp = Vector3(3.6, 0.6, -24)
			await _wait(0.45)
			await _shot("fall_1")
			await _wait(0.3)
			await _shot("fall_2")
			main.ui.open_settings("menu")
			await _wait(0.4)
			await _shot("settings")
		"impact":
			# a real hit without autopilot: stars, hit-pause, camera, and time runs normally again afterwards
			main.start_practice("whirly")
			main.intro_t = 0.05
			await _wait(0.4)
			main.rnd.countdown = 0.1
			await _wait(0.6)
			var p: Contestant = main.player
			print("before: speed of time ", Engine.time_scale)
			p.knock(Vector3(6, 7, 5), true)
			main.rnd.jolt("hit", 1.0)
			await get_tree().process_frame
			await get_tree().process_frame
			print("hit-pause: ", Engine.time_scale)
			for i in 9:
				await get_tree().process_frame
			await _shot("impact")
			await _wait(0.8)
			print("after: ", Engine.time_scale)
			main.slow_motion(0.35, 5.0)
			await get_tree().process_frame
			main.pause()
			await get_tree().process_frame
			await get_tree().process_frame
			print("paused in slow motion: ", Engine.time_scale)
			main.to_menu()
			await get_tree().process_frame
			await get_tree().process_frame
			print("back in the menu: ", Engine.time_scale, " crowd ", Sfx.crowd_level, " mood ", main.stage.mood)
			p.look.skin = "classic"
			G.data.settings.reduce_motion = true
			main.slow_motion(0.1, 1.0)
			main.cam.shake_amt = 0.0
			main.cam.shake(1.0)
			main.cam.kick(50.0)
			await get_tree().process_frame
			print("reduced motion: time ", Engine.time_scale, " shake ", main.cam.shake_amt)
		"at":
			# pictures at chosen moments: at <round> <second> <second> ...
			main.autoplay = true
			G.data.settings.quality = "high"
			main._apply_settings()
			main.filming = true
			main.start_practice(args[2])
			main.player.persona = {"type": "speedy", "speed": 1.0, "skill": 1.0, "caution": 0.6, "aggression": 0.0, "mistake": 0.0, "wobble": 0.1, "dive": 0.3}
			main.rnd.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
			main.intro_t = 0.05
			await _wait(0.4)
			main.rnd.countdown = 0.2
			for s in args.slice(3):
				await _wait(maxf(0.05, float(s) - main.rnd.play_time))
				await _shot("%s_at%s" % [args[2], s])
		"intros":
			# the opening flight and card of some rounds: intros <round> <round> ...
			for id in args.slice(2):
				main.start_practice(id)
				await _wait(2.6)
				await _shot(id + "_intro")
		"flight":
			# the opening of one round at chosen moments: flight <round> <seconds> <seconds> ...
			main.start_practice(args[2])
			var gone := 0.0
			for sec in args.slice(3):
				await _wait(float(sec) - gone)
				gone = float(sec)
				await _shot("%s_open%s" % [args[2], sec.replace(".", "")])
		"pause":
			main.start_practice("honeycomb")
			await _wait(9.0)
			main.pause()
			await _wait(0.6)
			await _shot("pause")
		_:
			main.autoplay = true
			main.start_practice(scenario)
			await _wait(2.5)
			await _shot(scenario + "_intro")
			await _wait(3.5)
			await _shot(scenario + "_countdown")
			await _wait(6.0)
			await _shot(scenario + "_play")
			await _wait(8.0)
			await _shot(scenario + "_play2")
	get_tree().quit()

func _wait(s: float) -> void:
	# only the frames that are saved get drawn: software rendering is slow
	RenderingServer.render_loop_enabled = false
	Engine.max_physics_steps_per_frame = 16
	await get_tree().create_timer(s).timeout
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out, name])
	print("shot ", name)
