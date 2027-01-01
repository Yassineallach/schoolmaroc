extends Node
## Somebody puts the phone down: every round is played to its end while the player does nothing, straight from the real
## game. It must end by itself, lead to the results and then back to the menu, and give everything back it took.
##   godot --headless --fixed-fps 60 --path . res://tests/idle_test.tscn -- [round …]
var main
var bad := 0

func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call():
			return true
		await get_tree().process_frame
	return false

func say(ok: bool, text: String) -> void:
	print(("ok    " if ok else "FAIL  ") + text)
	if not ok:
		bad += 1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.data.progress.learned = true
	main = load("res://scenes/main.tscn").instantiate()
	main.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(main)
	await until(func(): return main.state == "menu", 5.0)
	var ids: Array = Array(OS.get_cmdline_user_args())
	# the first round twice and once more at the end: what is kept for good is there by then, and the place is the same
	var held := []
	for id in [ids[0]] + ids + [ids[0]]:
		main.start_practice(id)
		main.intro_t = 0.3
		var began: bool = await until(func(): return main.state == "round" and main.rnd.phase == "play", 8.0)
		var done: bool = await until(func(): return main.state in ["results", "victory"], 260.0)
		var took: float = main.rnd.play_time if main.rnd else -1.0
		var through: int = main.rnd.qualified.size() if main.rnd else 0
		var want: int = main.rnd.target if main.rnd else 0
		say(began and done and through >= 1 and through <= want, "%-13s ends after %5.1f s, %d of %d through, player %s" % [id, took, through, want, main.player.status])
		await until(func(): return false, 2.0)
		main.to_rewards()
		await until(func(): return false, 0.5)
		main.to_menu()
		await until(func(): return false, 0.7)
		held.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
		print("HELD  %-13s nodes %d orphans %d objects %d memory %.0f MB" % ([id] + held[-1]))
	# the scenery of the other two worlds is kept ready, that is up to 250 nodes
	say(held[-1][0] <= held[1][0] + 250 and held[-1][1] <= held[1][1] + 5, "nothing is left behind: nodes %d to %d, orphans %d to %d, objects %d to %d" % [held[1][0], held[-1][0], held[1][1], held[-1][1], held[1][2], held[-1][2]])
	print("IDLE ", "PASS" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(1 if bad else 0)
