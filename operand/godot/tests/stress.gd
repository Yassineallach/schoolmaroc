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
	Game.settings["intro_done"] = true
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
	await _button_checks()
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


## Real taps through the viewport: a double tap inside 0.1 s counts once, a one-press button
## works once, an armed button ignores taps until its fill completes.
func _button_checks() -> void:
	var K = load("res://ui/kit.gd")
	var b: Button = K.button("Test", Color.BLUE, 24, Vector2(200, 80))
	b.position = Vector2(700, 300)
	b.set_meta("sfx", "")
	add_child(b)
	var n := [0]
	b.pressed.connect(func(): n[0] += 1)
	await get_tree().process_frame
	await _tap(b)
	await _tap(b)
	_check({"ok": n[0] == 1}, "double tap inside 0.1 s counts once (got %d)" % n[0])
	await get_tree().create_timer(0.15).timeout
	await _tap(b)
	_check({"ok": n[0] == 2}, "tap after 0.1 s counts (got %d)" % n[0])
	b.one_press = true
	await get_tree().create_timer(0.15).timeout
	await _tap(b)
	await get_tree().create_timer(0.15).timeout
	await _tap(b)
	_check({"ok": n[0] == 3}, "one-press button works once (got %d)" % n[0])
	b.queue_free()
	var a: Button = K.button("Armed", Color.RED, 24, Vector2(200, 80))
	a.position = Vector2(700, 300)
	a.set_meta("sfx", "")
	add_child(a)
	var m := [0]
	a.pressed.connect(func(): m[0] += 1)
	a.arm(0.5)
	await get_tree().process_frame
	await _tap(a)
	_check({"ok": m[0] == 0}, "armed button ignores taps")
	await get_tree().create_timer(0.6).timeout
	await _tap(a)
	_check({"ok": m[0] == 1}, "armed button works once filled")
	a.queue_free()
	# A quick tap keeps the pressed look for a moment, then the button looks normal again
	var h: Button = K.button("Hold", Color.GREEN, 24, Vector2(200, 80))
	h.position = Vector2(700, 300)
	h.set_meta("sfx", "")
	add_child(h)
	await get_tree().process_frame
	var normal_style = h.get_theme_stylebox("normal")
	await _tap(h)
	var held: bool = h.is_holding_pressed() and h.get_theme_stylebox("normal") == h.get_theme_stylebox("pressed")
	_check({"ok": held}, "a quick tap shows the pressed look after the finger lifts")
	await get_tree().create_timer(0.2).timeout
	_check({"ok": not h.is_holding_pressed() and h.get_theme_stylebox("normal") == normal_style}, "the pressed look ends after 0.1 s")
	h.queue_free()


func _tap(b: Control) -> void:
	var at := b.get_global_rect().get_center()
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await get_tree().process_frame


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
