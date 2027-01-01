extends Node
## Pictures of every screen in any shape of glass: <folder> <left> <top> <right> <bottom> strips that a camera hole covers (shown
## in red), 1 for large text, and a round to play instead of the menus. The shape comes from --resolution.
var main
var out := ""
func _shot(n: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var cut := Vector4(float(a[1]), float(a[2]), float(a[3]), float(a[4]))
	G.data.settings.large_text = a.size() > 5 and a[5] == "1"
	G.data.progress = {"xp": 300, "level": 7, "wins": 3, "shows": 9, "rounds_qualified": 20, "learned": true}
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.state != "menu":
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	main.ui._keep_clear(cut)
	var l := CanvasLayer.new()
	l.layer = 90
	var v := get_viewport().get_visible_rect().size
	for r in [Rect2(0, 0, cut.x, v.y), Rect2(v.x - cut.z, 0, cut.z, v.y), Rect2(0, v.y - cut.w, v.x, cut.w)]:
		var c := ColorRect.new()
		c.color = Color(1, 0, 0, 0.35)
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_child(c)
	add_child(l)
	var i := 0
	if a.size() > 6:
		await _round(a[6])
		get_tree().quit()
		return
	for n in ["menu", "shows", "practice", "goals", "league", "cabinet", "standings", "settings", "keys", "confirm"]:
		if n == "settings":
			main.ui.open_settings("menu")
		elif n == "confirm":
			main.ui.show_screen("menu")
			main.ui.confirm("LEAVE THE GAME?", "Everything you have earned is saved.", func(): pass, "LEAVE", "STAY")
		else:
			main.ui.show_screen(n)
		await get_tree().create_timer(0.5).timeout
		await _shot("%02d_%s" % [i, n])
		i += 1
	main.ui.show_screen("menu")
	main.open_customize()
	await get_tree().create_timer(0.8).timeout
	await _shot("%02d_customize" % i)
	main.to_menu()
	get_tree().quit()

func _round(id: String) -> void:
	main.start_practice(id)
	await get_tree().create_timer(0.5).timeout
	main.intro_t = 0.05
	await get_tree().create_timer(5.0).timeout
	await _shot("12_round")
	main.pause()
	await get_tree().create_timer(0.4, true).timeout
	await _shot("13_pause")
	main.resume()
	main.player.brain = BotBrain.new(main.player, main.rnd, main.player.persona)
	main.rnd.play_time = 400.0
	while main.state != "results":
		await get_tree().create_timer(0.1).timeout
	await get_tree().create_timer(4.0).timeout
	await _shot("14_results")
	main.to_rewards()
	await get_tree().create_timer(2.0).timeout
	await _shot("15_rewards")
