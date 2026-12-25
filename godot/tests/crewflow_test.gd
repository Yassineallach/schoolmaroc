extends Node
## The crew shows in the real game: meeting the crew, other partners, a round, being out while the crew plays on, winning, rewards.
## godot --headless --fixed-fps 60 --path . res://tests/crewflow_test.tscn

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

func tidy(size: int) -> bool:
	var seen := {}
	for c in main.show.all:
		if c.crew == null or c.crew.members.size() != size or not c.crew.members.has(c):
			return false
		seen[c.crew] = true
	return seen.size() == main.show.all.size() / size and main.player.crew.members[0] == main.player

func play(id: String, final := false) -> void:
	main.show.plan[main.show.idx].id = id
	main.crew_go() if main.state == "crew" else main._next_round()
	main.intro_t = 0.02
	await until(func(): return main.state == "round", 3.0)
	main.rnd.countdown = 0.05
	await until(func(): return main.rnd.phase == "play", 3.0)
	for c in main.rnd.contestants:
		c.brain = null

## The texts at the top of every round next to the crew panel, on a narrow (16:9) screen.
func _fit() -> void:
	for id: String in Courses.all():
		var last: bool = Courses.info(id).type == "final"
		main._start({"kind": "pairs", "crew": 2, "practice": false, "plan": [{"id": id, "target": 1 if last else 8, "final": last}, {"id": "summit", "target": 1, "final": true}]})
		main.show.alive = main.show.all.slice(0, 16)
		main.crew_go()
		main.intro_t = 0.02
		await until(func(): return main.state == "round", 3.0)
		main.rnd.countdown = 0.02
		for i in 40:
			await get_tree().physics_frame
		var pill: Rect2 = main.ui.status_pill.get_global_rect()
		var panel: Rect2 = main.ui.crew_panel.get_global_rect()
		var wide: float = main.ui.hud.size.x
		check("%-10s" % id, pill.position.x > 90.0 and pill.end.x < wide - 20.0 and not pill.intersects(panel), "%d wide from %d of %d: %s" % [pill.size.x, pill.position.x, wide, main.ui.status_pill.get_node("L").text])

func _ready() -> void:
	var saved: Dictionary = G.data.duplicate(true)
	seed(3)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(0.6).timeout
	if "fit" in OS.get_cmdline_user_args():
		for large in [false, true]:
			G.data.settings.large_text = large
			G.settings_changed.emit()
			await _fit()
		G.data = saved
		get_tree().quit(1 if bad else 0)
		return
	for kind in ["pairs", "crews"]:
		var size: int = G.SHOWS[kind].crew
		main.start_show(kind)
		check(kind + ": the crew is on the stage", main.state == "crew" and main.ui.current == "crew" and main.pals.size() == size - 1 and tidy(size))
		var fits := true
		for r in main.show.plan:
			fits = fits and r.target % size == 0 or r.final
		check(kind + ": whole crews go on", fits, str(main.show.plan.map(func(r): return "%s>%d" % [r.id, r.target])))
		for i in 5:
			var before: Array = main.player.crew.members.duplicate()
			main.swap_partners()
			await get_tree().process_frame
			var same: Array = main.player.crew.members.filter(func(c): return before.has(c))
			check(kind + ": other partners %d" % i, same == [main.player] and tidy(size) and main.pals.size() == size - 1)
		main._back()
		check(kind + ": back to the menu", main.state == "menu" and main.pals.is_empty() and main.stage_mode == "menu" and main.menu_pod.visible)
		main.start_show(kind)
		await play("whirly")
		var rnd: Round = main.rnd
		var pl: Contestant = main.player
		await get_tree().process_frame
		check(kind + ": panel and names in the round", main.ui.crew_panel.visible and main._mate_tags().size() == size - 1)
		# the player comes home first, everybody else in any order: the round does not stop before the last place
		rnd.qualify(pl)
		await until(func(): return pl.is_mate(rnd.watch), 6.0)
		check(kind + ": after the finish the partners are watched", rnd.phase == "play" and pl.is_mate(main.rnd.watch), str(main.rnd.watch.display_name if main.rnd.watch else "nobody"))
		for q in rnd.crews:
			if q == pl.crew:
				for c in q.members:
					if c.status == "active":
						rnd.qualify(c)
		for c in rnd.contestants.duplicate():
			if c.status == "active" and rnd.phase == "play":
				rnd.qualify(c)
		check(kind + ": round over", await until(func(): return main.state == "results", 12.0) and not main.show.out)
		var want: int = main.show.plan[0].target
		# out in a survival round, but the partner stays: the show goes on
		main.results_continue()
		check(kind + ": all partners go on", pl.crew.members.all(func(c): return main.show.alive.has(c)) and main.show.alive.size() == want, str(main.show.alive.size()))
		await get_tree().process_frame
		main._end_round()
		main.show.idx = 1
		main.show.alive = main.show.alive if main.show.alive.size() > 2 * size else main.show.all
		await play("honeycomb")
		rnd = main.rnd
		rnd.eliminate(pl)
		# the camera leaves the fallen player at once, and must stay with the partner when the buttons come up
		await until(func(): return main.ui.spec_bar.visible and main.ui.controls.enabled == false, 8.0)
		await get_tree().create_timer(3.0).timeout
		check(kind + ": out, and a partner is watched", pl.status == "eliminated" and main.ui.spec_bar.visible and pl.is_mate(main.rnd.watch), rnd.watch.display_name)
		main.leave_show()
		check(kind + ": leaving asks first", main.state == "round" and main.ui.current == "confirm", main.ui.current)
		main.ui.show_screen("")
		for c in rnd.contestants.duplicate():
			if c.status == "active" and c.crew != pl.crew and rnd.phase == "play":
				rnd.eliminate(c)
		check(kind + ": the partners carry the player on", await until(func(): return main.state == "results", 12.0) and not main.show.out and rnd.qualified.has(pl))
		# the final: a partner reaches the top
		main._end_round()
		main.show.idx = main.show.plan.size() - 1
		main.show.alive = main.show.all.filter(func(c): return c.crew == pl.crew or c.crew == main.show.all[-1].crew)
		if main.show.alive.size() == size:
			main.show.alive += main.show.all.filter(func(c): return c.crew != pl.crew).slice(0, 1)[0].crew.members
		await play("summit", true)
		var xp0: int = G.data.progress.wins
		main.rnd.qualify(pl.crew.members[1])
		check(kind + ": a partner wins it for the crew", await until(func(): return main.state == "victory", 12.0) and main.show.won)
		main.to_rewards()
		check(kind + ": a win counts", G.data.progress.wins == xp0 + 1 and main.state == "rewards")
		main.to_menu()
	main.start_show("classic")
	check("no crews in the classic show", main.state != "crew" and main.player.crew == null)
	main.to_menu()
	G.data = saved
	G.write_save()
	print("CREWFLOW %s" % ("PASS" if bad == 0 else "FAIL %d" % bad))
	get_tree().quit(1 if bad else 0)
