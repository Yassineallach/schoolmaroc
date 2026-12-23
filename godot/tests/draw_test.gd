extends Node
## Counts what the graphics chip has to draw at the start of a round.
## godot --path . --rendering-method mobile res://tests/draw_test.tscn -- whirly

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	G.data.settings.quality = "high"
	main._apply_settings()
	main.start_practice(a[0] if a.size() > 0 else "whirly")
	main.intro_t = 0.05
	await get_tree().create_timer(0.6).timeout
	for on in [true, false]:
		if main.stage.world == "lagoon":
			main.stage.decor.visible = on
		else:
			main.stage.worlds[main.stage.world].visible = on
		for f in main.stage.flyers:
			f[0].visible = on
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("DRAW scenery %s: %d calls, %d thousand triangles" % ["on " if on else "off", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	get_tree().quit()
