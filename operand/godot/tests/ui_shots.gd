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
	# Make one cell special Iron and hold a digit there, to show held effects.
	var run = Game.run
	# Write the hidden fill of the longest line through the keypad handlers.
	var order: Array = run.open_lines()
	order.sort_custom(func(a, b): return run.grid.lines[a]["cells"].size() > run.grid.lines[b]["cells"].size())
	var li: int = order[0]
	ui._select_line(li)
	var cells: Array = run.grid.lines[li]["cells"]
	for k in cells.size():
		ui.sel_cell = cells[k]
		if k < cells.size() - 1:
			ui._write(run.grid.solution[cells[k]])
	ui.refresh()
	await _shot("3b_line_partial")
	ui.sel_cell = cells[-1]
	ui._write(run.grid.solution[cells[-1]])
	var sol_ops: Array = run.grid.lines[li]["solution_ops"]
	# One wrong operator first: the line shows as a miss.
	var wrong := "+" if sol_ops[0] != "+" else "*"
	ui.sel_gap = 0
	ui._set_gap_op(wrong)
	for k in range(1, sol_ops.size()):
		ui.sel_gap = k
		ui._set_gap_op(sol_ops[k])
	ui.sel_gap = 0
	ui.refresh()
	await _shot("4_line_miss")
	ui._set_gap_op(sol_ops[0])
	ui.refresh()
	await _shot("4_line_ready")
	ui._on_submit()
	await get_tree().create_timer(0.9).timeout
	await _shot("4b_scoring")
	while ui.busy:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await _shot("5_after_play")
	# A powerful hand, scored through the real pipeline: 1 × 2 + 4 ÷ 8 is Geometric + Triad.
	var nums := [1, 2, 4, 8]
	var ops2 := ["*", "+", "/"]
	var pr: Dictionary = run.scoring.score_line({"tiles": nums, "ops": ops2}, run.levels, run.modifiers)
	pr.merge({"numbers": nums, "ops": ops2, "value": 2.5, "pattern_level": 1, "form_level": 1, "breakdown": run.breakdown(pr["events"])})
	ui._show_detection(pr, true)
	await get_tree().create_timer(0.5).timeout
	await _shot("4c_powerful_reveal")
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
	await _shot("7a_relic_tip")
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
