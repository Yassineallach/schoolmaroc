## Behaviour checks on the real interface (bugs that screenshots cannot show):
##   godot --headless --path . res://tests/ui_checks.tscn     exit code 1 on failure
extends Node

var ui
var bad := 0


func wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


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
	print("%d failures" % bad)
	get_tree().quit(1 if bad else 0)
