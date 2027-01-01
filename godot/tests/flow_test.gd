extends Node
## Checks the show flow in the real game: skipping ahead, quitting, spectating and wriggling out of a grab.
## godot --headless --fixed-fps 60 --path . res://tests/flow_test.tscn

var main
var bad := 0

func check(name_: String, ok: bool, info := "") -> void:
	print("%s  %s %s" % ["ok  " if ok else "FAIL", name_, info])
	if not ok:
		bad += 1

func until(cond: Callable, secs: float) -> bool:
	for i in int(secs * 60):
		if cond.call():
			return true
		await get_tree().physics_frame
	return false

func play(plan: Array) -> void:
	main._start({"kind": "classic", "practice": false, "plan": plan})
	main.intro_t = 0.02
	await until(func(): return main.state == "round", 3.0)
	main.rnd.countdown = 0.05
	await until(func(): return main.rnd.phase == "play", 3.0)

func _ready() -> void:
	var saved: Dictionary = G.data.progress.duplicate()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	var fits := true
	for line in ["GO!", "YOU HAVE A CLAM!", "TRIANGLE TEAM WINS!", "NOW HE IS ANGRY!", "HE IS DIZZY!\nBOP HIS FACE!", "AN ANNOUNCEMENT LONGER THAN ANY ROUND HAS"]:
		main.ui.big(line, Color.WHITE, 0.1, 96)
		fits = fits and main.ui.big_label.get_minimum_size().x <= main.ui.hud.size.x * 0.9
	check("big announcements fit the screen", fits)
	var plan := [{"id": "whirly", "target": 20, "final": false}, {"id": "spinzone", "target": 12, "final": false}, {"id": "summit", "target": 1, "final": true}]

	# wriggle out of a grab
	await play(plan.duplicate(true))
	var p: Contestant = main.player
	var foe: Contestant = main.rnd.contestants.filter(func(c): return not c.is_player)[0]
	for c in main.rnd.contestants:
		c.brain = null
		if c != p and c != foe:
			c.hide_out()
	var held := []
	for tap in [false, true]:
		p.pending_tp = Vector3(0, 0.9, 2)
		foe.pending_tp = Vector3(0, 0.9, 3.0)
		foe.yaw = PI
		p.grab_guard = 0.0
		foe.grab_cd = 0.0
		await until(func(): return p.grounded and foe.grounded, 1.0)
		foe.input.grab = true
		await until(func(): return p.grabbed_by != null, 1.0)
		var t := 0.0
		while p.grabbed_by and t < 5.0:
			if tap and int(t * 60) % 12 == 0:
				p.input.jump = true
			await get_tree().physics_frame
			t += 1.0 / 60.0
		held.append(t)
		foe.input.grab = false
		await get_tree().create_timer(0.7).timeout
	check("tapping jump breaks a grab sooner", held[0] > 2.0 and held[1] < held[0] * 0.5 and held[1] > 0.1, "%.2f s, tapping %.2f s" % held)

	# spectating prefers racers who are still playing
	await play(plan.duplicate(true))
	main.rnd.qualify(main.player)
	main.rnd.qualify(main.rnd.contestants.filter(func(c): return not c.is_player)[0])
	main.spec_cycle(1)
	check("spectating shows somebody still playing", main.spec != null and main.spec.status == "active")
	var watched: Contestant = main.spec
	main.rnd.qualify(watched)
	await get_tree().process_frame
	await get_tree().process_frame
	check("the camera moves on when they are through", main.spec != watched)

	# skip ahead after qualifying
	main.leave_show()
	check("skipping ahead keeps every place", main.rnd.qualified.size() == 20, str(main.rnd.qualified.size()))
	await until(func(): return main.state == "results", 6.0)
	main.results_continue()
	check("next round has the qualified racers", main.show.idx == 1 and main.rnd.contestants.size() == 20 and main.rnd.contestants.has(main.player), str(main.rnd.contestants.size()))
	main.to_menu()

	# quitting straight away
	var before: Array = [G.data.progress.level, G.data.progress.xp]
	await play(plan.duplicate(true))
	main.quit_show()
	check("quitting the first round earns nothing", [G.data.progress.level, G.data.progress.xp] == before, "%s" % [before])
	main.to_menu()

	# only two racers left: straight to the final
	await play(plan.duplicate(true))
	main.rnd.qualified = [main.player, main.rnd.contestants.filter(func(c): return not c.is_player)[0]]
	main.results_continue()
	check("two left go straight to the final", main.rnd.is_final and main.rnd.contestants.size() == 2)
	main.to_menu()

	G.data.progress = saved
	G.write_save()
	print("FLOW TEST ", "PASS" if bad == 0 else "FAIL (%d)" % bad)
	get_tree().quit(0 if bad == 0 else 1)
