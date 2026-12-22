extends Node
## Visual QA: drives the real game and saves screenshots.
## godot --path . --rendering-driver opengl3 res://tests/shots.tscn -- <out_dir> <scenario>

var main
var out := "/tmp"
var scenario := "menu"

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
		"menu":
			await _shot("menu")
			main.ui.show_screen("shows")
			await _wait(0.5)
			await _shot("shows")
			main.ui.show_screen("practice")
			await _wait(0.5)
			await _shot("practice")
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
			main.start_practice(args[2])
			main.player.persona = {"type": "speedy", "speed": 1.0, "skill": 1.0, "caution": 0.6, "aggression": 0.0, "mistake": 0.0, "wobble": 0.1, "dive": 0.3}
			main.rnd.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
			main.intro_t = 0.05
			await get_tree().create_timer(0.3).timeout
			main.rnd.countdown = 0.8
			main.ui.controls.show_touch = false
			print("clip starts at frame ", Engine.get_process_frames())
			await get_tree().create_timer(float(args[3])).timeout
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
