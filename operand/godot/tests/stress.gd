## Dev checks on the real UI (run under xvfb-run):
##   godot --path . res://tests/stress.tscn -- <out dir>
## 1. Scripted actions: plays a Challenge line through main.do_action, as taps would.
## 2. Graphics stress: lays a 50 × 50 grid of lettered boxes over the round screen and reports
##    the average frame time with and without it.
## Exits with code 1 if a scripted action fails.
extends Node

var out_dir := "user://stress"
var failed := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.run = null
	var ui = load("res://ui/main.tscn").instantiate()
	add_child(ui)
	ui.set_meta("test", true)
	Game.new_run("draft", "STRESS01")
	ui._reset_round_ui()
	ui.refresh()
	await get_tree().create_timer(0.3).timeout
	# 1. Scripted actions
	_check(await ui.do_action({"type": "start_blind"}), "start_blind")
	var run = Game.run
	_check({"ok": run.phase == "round"}, "phase is round")
	var li: int = run.open_lines()[0]
	await ui.do_action({"type": "select_line", "line": li})
	for c in run.grid.lines[li]["cells"]:
		ui.sel_cell = c
		await ui.do_action({"type": "write", "digit": run.grid.solution[c]})
	var plays_before: int = run.plays_left
	var score_before: int = run.score
	await ui.do_action({"type": "submit"})
	_check({"ok": run.score > score_before or run.phase != "round"}, "submit scored")
	_check({"ok": run.plays_left == plays_before - 1 or run.phase != "round"}, "submit used a Play")
	_check(await ui.do_action({"type": "no_such"}), "unknown action refused", false)
	ui.dev_print("dev_print works")
	await get_tree().create_timer(0.3).timeout
	_shot("dev_print")
	# 2. Graphics stress
	var base := await _frame_ms(120)
	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 2)
	for i in 50:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		for j in 50:
			var p := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color("009dff")
			sb.set_corner_radius_all(2)
			p.add_theme_stylebox_override("panel", sb)
			var l := Label.new()
			l.text = "A"
			l.add_theme_font_size_override("font_size", 9)
			p.add_child(l)
			row.add_child(p)
		grid.add_child(row)
	ui.add_child(grid)
	await get_tree().process_frame
	var loaded := await _frame_ms(120)
	print("stress: %d nodes, frame %.2f ms without, %.2f ms with" % [50 * 50 * 2, base, loaded])
	_shot("stress")
	print("stress: %s" % ("FAILED" if failed else "all scripted actions passed"))
	get_tree().quit(1 if failed else 0)


func _check(r: Dictionary, label: String, want := true) -> void:
	if bool(r.get("ok", false)) != want:
		failed = true
		printerr("FAIL %s: %s" % [label, str(r)])


## Average real time per frame over n frames.
func _frame_ms(n: int) -> float:
	var t0 := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0 / n


func _shot(name: String) -> void:
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
