## Behaviour checks on the real interface (bugs that screenshots cannot show):
##   godot --headless --path . res://tests/ui_checks.tscn     exit code 1 on failure
extends Node

const Token := preload("res://ui/token_view.gd")

var ui
var bad := 0


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _has(text: String) -> bool:
	return ui.overlay != null and ui.overlay.find_children("*", "Button", true, false).any(func(b): return b.text == text)


func _press(text: String) -> void:
	for b in ui.overlay.find_children("*", "Button", true, false):
		if b.text == text:
			b.pressed.emit()
			return
	check(false, "a button called " + text)


func check(ok: bool, what: String) -> void:
	print("ok   " if ok else "FAIL ", what)
	bad += 0 if ok else 1


func _ready() -> void:
	Game.settings["intro_done"] = true
	Game.settings["speed"] = 4.0
	Game.run = null
	ui = load("res://ui/main.tscn").instantiate()
	add_child(ui)
	await wait(0.3)
	# "fi" must stay two letters, and digits must come from OPERAND's own font.
	var f: Font = ui.K.font()
	var fi := f.get_string_size("fi", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
	check(absf(fi - f.get_string_size("f", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x - f.get_string_size("i", HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x) < 3.0, "fi is two letters")
	check(f.get_font_name() == "Operand Digits" and f.has_char("5".unicode_at(0)), "digits use the clear font")
	check(f.has_char("C".unicode_at(0)) and ["B", "C", "c"].all(func(c): return load("res://fonts/operand-digits.ttf").get_char_size(c.unicode_at(0), 100).x > 0.0), "B, C and c use the clear font")
	var unfocused := []
	for m in JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json")).modifiers:
		var tex: Texture2D = Token.art_texture("relic_scenes/" + m.id)
		var ts := tex.get_size()
		var focus := Token.relic_focus(m.id, ts)
		var panel := Rect2(0, 0, 66, 91)
		var dst := Token.relic_fit(focus, ts, panel)
		var k := dst.size.x / ts.x
		if focus == Rect2(Vector2.ZERO, ts) and not Token._focus.has(m.id) or not panel.encloses(Rect2(dst.position + focus.position * k, focus.size * k)):
			unfocused.append(m.id)
	check(unfocused.is_empty(), "every Relic's character fits on its card %s" % [unfocused])
	# A win counts once, even when Endless mode is lost later.
	var p0: Dictionary = Game.profile.duplicate(true)
	Game.new_run("draft", "CHECK1")
	var run = Game.run
	run.won = true
	run.phase = "won"
	run.stats["played_sequence"] = 5
	run.stats["used"] = {"factor": 3}
	ui._act({"ok": true})
	run.continue_endless()
	ui._close_overlay(false)
	ui._act({"ok": true})
	Game.run = run.get_script().from_dict(Game.catalog, JSON.parse_string(JSON.stringify(run.to_dict())))
	run = Game.run      # as if the app was closed and reopened
	run.stats["played_sequence"] = 7
	run.stats["used"]["factor"] = 4
	run.phase = "lost"
	run.stats["defeated_by"] = "small"
	ui._act({"ok": true})
	var p: Dictionary = Game.profile
	check(int(p["wins"]) == int(p0["wins"]) + 1, "a win then an Endless loss is one win")
	check(int(p["win_streak"]) == int(p0.get("win_streak", 0)) + 1, "the streak grows by one and survives the Endless loss")
	check(int(p["pattern_plays"]["sequence"]) == int(p0.get("pattern_plays", {}).get("sequence", 0)) + 7, "Pattern plays are not counted twice")
	check(int(p["usage"]["factor"]) == int(p0.get("usage", {}).get("factor", 0)) + 4, "item uses are not counted twice")
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	Game.new_run("draft", "CHECK2")
	Game.run.phase = "lost"
	Game.run.stats["defeated_by"] = "small"
	ui._act({"ok": true})
	check(int(Game.profile["win_streak"]) == 0, "a lost run ends the streak")
	ui._close_overlay(false)
	Game.run = null
	ui.refresh()
	# The interface stays where it was after every tap and shake, beside a camera cutout too.
	Game.new_run("draft", "CHECKPOS")
	Game.run.start_blind()
	ui._reset_round_ui()
	var moved := []
	var wobbled := false
	for cutout in [Vector2.ZERO, Vector2(50, 0), Vector2(0, 50)]:
		ui.test_edges = cutout
		ui._fit_notch()
		ui.refresh()
		await wait(0.3)
		var home: Vector2 = ui.root.global_position
		var size: Vector2 = ui.root.size
		if absf(home.x - 10.0 - cutout.x) > 0.5:
			moved.append("starts at %s" % home)
		if home.x + size.x > ui.get_viewport_rect().size.x - 9.0 - cutout.y:
			moved.append("too wide with cutout %s: %s" % [cutout, size.x])
		if ui.margin.size != ui.get_viewport_rect().size:
			moved.append("not the screen's size with cutout %s: %s" % [cutout, ui.margin.size])
		for how in ["tap", "shake", "both", "many"]:
			match how:
				"tap": ui.K.on_press.call()
				"shake": ui._shake(8.0)
				"both":
					ui._shake(8.0)
					ui.K.on_press.call()
				"many":
					for i in 8:
						ui.K.on_press.call()
						await get_tree().process_frame
			await wait(0.03)
			wobbled = wobbled or ui.root.global_position != home
			await wait(0.5)
			if ui.root.global_position != home or ui.root.size != size:
				moved.append("%s with cutout %s: %s %s, not %s %s; minimum %s" % [how, cutout, ui.root.global_position, ui.root.size, home, size, ui.root.get_combined_minimum_size()])
	ui.test_edges = Vector2(-1, -1)
	ui._fit_notch()
	check(wobbled and moved.is_empty(), "taps and shakes leave the interface in its place %s" % [moved])
	Game.run = null
	ui.refresh()
	# The phone's Back button while a line scores.
	Game.new_run("draft", "CHECK3")
	run = Game.run
	run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	await wait(0.3)
	var li: int = run.open_lines()[0]
	ui._select_line(li)
	for c in run.grid.lines[li]["cells"]:
		ui.sel_cell = c
		ui._write(run.grid.solution[c])
	# The remembered "no way to solve" marks always agree with a fresh search.
	var same := true
	for i in run.grid.lines.size():
		same = same and run.stuck_lines().has(i) == run.line_stuck(i)
	check(same, "stuck lines agree before scoring")
	ui._on_submit()
	await wait(0.2)
	ui._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(ui.busy and ui.overlay == null, "Back does nothing while a line scores")
	while ui.busy:
		await get_tree().process_frame
	await wait(0.2)
	same = true
	for i in run.grid.lines.size():
		same = same and run.stuck_lines().has(i) == run.line_stuck(i)
	check(same, "stuck lines agree after digits lock in")
	ui._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(ui.overlay != null, "Back opens Options afterwards")
	ui._notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	check(ui.overlay == null, "Back again closes it")
	var t := Time.get_ticks_usec()
	for i in 10:
		ui.refresh()
	print("redraw in a Challenge: %.1f ms" % ((Time.get_ticks_usec() - t) / 10000.0))
	# Bounded Above caps the Chips: the line must still finish scoring.
	var keep_run = Game.run
	Game.new_trial("c_rich", "CHECKCAP")
	run = Game.run
	run.start_blind()
	run.money = 5
	ui._reset_round_ui()
	ui.refresh()
	await wait(0.2)
	li = run.open_lines()[0]
	ui._select_line(li)
	for c in run.grid.lines[li]["cells"]:
		ui.sel_cell = c
		ui._write(run.grid.solution[c])
	ui._on_submit()
	var waited := 0.0
	while ui.busy and waited < 15.0:
		await wait(0.1)
		waited += 0.1
	check(not ui.busy and run.stats["lines"] == 1, "a line capped by your money finishes scoring")
	ui.busy = false
	ui._close_overlay(false)
	Game.run = keep_run
	ui._reset_round_ui()
	ui.refresh()
	# Replacing a saved run from the main menu keeps what was done in it.
	Game.new_run("draft", "CHECKOLD")
	Game.run.stats["lines"] = 7
	Game.save()
	Game.store.flush()
	var lines0 := int(Game.profile.get("career", {}).get("lines", 0))
	Game.run = null
	Game.profile.erase("win_streak")      # a new player has none yet
	Game.new_run("draft", "CHECKNEW")
	check(int(Game.profile.get("career", {}).get("lines", 0)) == lines0 + 7, "a replaced saved run still counts for the career")
	Game.run = keep_run
	Game.save()
	# Starting over asks first; "Keep playing" changes nothing.
	Game.run.phase = "blind_select"
	ui.refresh()
	run = Game.run
	ui._open_options()
	_press("Start new run")
	check(Game.run == run and _has("End it"), "Start new run asks first")
	_press("Keep playing")
	check(Game.run == run and _has("Settings"), "Keep playing goes back to Options")
	_press("Start new run")
	_press("End it")
	check(Game.run == null, "End it ends the run")
	Game.new_run("draft", "KEEPME")
	Game.run = null
	ui.refresh()
	ui._setup_tab = 0
	ui._open_run_setup()
	_press("PLAY")
	check(Game.run == null and _has("Keep it"), "PLAY asks before replacing a saved run")
	_press("Keep it")
	_press("PLAY")
	_press("End it")
	await wait(1.0)
	check(Game.run != null and Game.run.seed_text != "KEEPME", "then a new run starts")
	# A cutout moves the whole interface over, and both columns stay on screen.
	ui.test_edges = Vector2(70, 40)
	ui._fit_notch()
	ui.refresh()
	await wait(0.2)
	var side: Control = ui.root.get_child(0)
	check(side.global_position.x >= 80.0, "the sidebar clears a cutout")
	check(ui.right_rail.get_global_rect().end.x <= ui.get_viewport_rect().size.x - 49.0, "the right column clears a cutout (ends at %s, margin %s, screen %s)" % [ui.right_rail.get_global_rect().end.x, ui.margin.size, ui.get_viewport_rect().size])
	print("%d failures" % bad)
	get_tree().quit(1 if bad else 0)
