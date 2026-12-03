## Drives the real UI through each screen and saves screenshots (run under xvfb-run).
## godot --path . res://tests/ui_shots.tscn -- <out dir>
extends Node

var out_dir := "user://shots"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.run = null
	var ui = load("res://ui/main.tscn").instantiate()
	add_child(ui)
	await get_tree().create_timer(0.8).timeout
	await _shot("1_menu")
	ui._open_run_setup()
	await _shot("1b_run_setup")
	ui._close_overlay(false)
	Game.new_run("draft", "SHOTS001")
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("2_blind_select")
	Game.run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	await _shot("3_round")
	# Select the first line the bot can solve and fill it in through the UI handlers.
	var run = Game.run
	var pool: Array = run.hand.map(func(u): return int(run.tiles[u]["value"]))
	for i in run.grid.lines.size():
		var sol: Dictionary = run.grid.solve_with(i, pool, run.rules["banned_ops"], 3000)
		if sol.is_empty():
			continue
		ui._select_line(i)
		var free_hand: Array = run.hand.duplicate()
		for k in sol["digits"]:
			for u in free_hand:
				if int(run.tiles[u]["value"]) == sol["digits"][k]:
					ui.selected.append(u)
					free_hand.erase(u)
					break
		ui._sync_placement()
		ui.ops = sol["ops"].duplicate()
		ui.refresh()
		await _shot("4_line_ready")
		ui._on_play()
		await get_tree().create_timer(0.9).timeout
		await _shot("4b_scoring")
		while ui.busy:
			await get_tree().process_frame
		await get_tree().create_timer(0.6).timeout
		await _shot("5_after_play")
		break
	# Jump to cash out and shop with a scripted state.
	run.score = run.requirement
	run._check_round_end()
	ui.refresh()
	await get_tree().create_timer(1.6).timeout
	await _shot("6_cash_out")
	run.cash_out()
	run.money = 30
	for i in run.shop["items"].size():
		run.buy(i)
	run.reroll()
	ui.refresh()
	await get_tree().create_timer(0.8).timeout
	ui._toggle_card("shop:0")
	await _shot("7_shop")
	ui._toggle_card("mod:0")
	await _shot("7a_modifier_tip")
	ui._open_run_info()
	await _shot("7b_run_info")
	ui._close_overlay()
	run.phase = "lost"
	run.stats["defeated_by"] = "small"
	ui.refresh()
	await get_tree().create_timer(0.5).timeout
	await _shot("8_game_over")
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	ui._open_collection()
	await _shot("9_collection")
	get_tree().quit()


func _shot(name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)
