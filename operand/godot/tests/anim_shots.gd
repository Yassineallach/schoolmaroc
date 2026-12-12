## Frames of the grid camera and draw-in (docs/02-design.md §4), for checking the motion by eye.
## godot --path . res://tests/anim_shots.tscn -- <out dir>
extends Node

var out_dir := "user://anim"
var ui


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	Game.settings["intro_done"] = true
	ui = load("res://ui/main.tscn").instantiate()
	add_child(ui)
	Game.new_run("draft", "ANIM0001")
	Game.run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	# 1) The first area of an Ante unfolds
	for t in [0.05, 0.25, 0.5, 0.9]:
		await _frame_at("a_unfold_%.2f" % t, t)
	# 2) Win the Minor Challenge, then start the Major one: new lines grow, the camera moves
	var run = Game.run
	run.requirement = 1
	_play(run, run.open_lines()[0])
	run.cash_out()
	run.leave_shop()
	run.start_blind()
	ui._reset_round_ui()
	ui.refresh()
	for t in [0.05, 0.2, 0.4, 0.8]:
		await _frame_at("b_next_area_%.2f" % t, t)
	# 3) More Plays than open lines: the area grows mid-Challenge
	run.requirement = 1 << 40
	run.plays_left = 12
	for k in 6:
		_play(run, run.open_lines()[0])
	ui.refresh()
	for t in [0.05, 0.3, 0.8]:
		await _frame_at("c_grow_%.2f" % t, t)
	get_tree().quit()


var _t0 := 0.0


func _frame_at(name: String, t: float) -> void:
	if t <= 0.06:
		_t0 = Time.get_ticks_msec() / 1000.0
	var wait: float = _t0 + t - Time.get_ticks_msec() / 1000.0
	if wait > 0:
		await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


func _play(run, li: int) -> void:
	for c in run.grid.lines[li]["cells"]:
		if not run.is_locked(c):
			run.set_digit(c, run.grid.solution[c])
	run.submit(li)
