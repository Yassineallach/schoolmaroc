extends Node
## Counts what the graphics chip has to draw at the start of a round: scenery and course, then the course alone. The racers
## are left out, because their costumes are drawn by lot and would make every count come out different.
## godot --path . --rendering-method mobile res://tests/draw_test.tscn -- whirly tide

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(3)
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	G.data.settings.quality = "high"
	main._apply_settings()
	for id in (a if a.size() > 0 else PackedStringArray(["whirly"])):
		main.start_practice(id)
		main.intro_t = 0.05
		await get_tree().create_timer(0.6).timeout
		for c in main.rnd.contestants:
			c.visible = false
		var all := []
		for on in [true, false]:
			main.stage.worlds[main.stage.world].visible = on
			for f in main.stage.flyers:
				f[0].visible = on
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			all.append_array([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
		main.stage.worlds[main.stage.world].visible = true
		print("DRAW %-11s %4d calls, %4d thousand triangles; the course alone %4d and %4d" % ([id] + all))
		main.to_menu()
		await get_tree().process_frame
	# the engine locks up when it is told to quit while it still prepares materials in the background
	await get_tree().create_timer(3.0).timeout
	get_tree().quit()
