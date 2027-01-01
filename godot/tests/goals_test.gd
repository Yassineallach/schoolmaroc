extends Node
## Goals and rewards: new ones every day and week, counting, saving, no double pay, and every reward is a real thing with a picture.
##   godot --headless --path . res://tests/goals_test.tscn

var failed := 0

func _ok(what: String, good: bool, note := "") -> void:
	if not good:
		failed += 1
	print("%s %s %s" % ["ok  " if good else "FAIL", what, note])

func _ready() -> void:
	var kept: Dictionary = G.data.duplicate(true)
	_draws()
	_counting()
	_saving()
	_rewards()
	_levels()
	await _in_the_game()
	Goals.day_is = -1
	G.data = kept
	G.write_save()
	print("GOALS TEST ", "PASS" if failed == 0 else "FAIL (%d)" % failed)
	get_tree().quit(failed)

func _texts(kind: String) -> Array:
	return Goals.rows(kind).map(func(r): return r.text)

func _draws() -> void:
	G.data.goals = {}
	Goals.day_is = 20809                                  # a Tuesday
	var a := _texts("daily")
	var week := _texts("weekly")
	_ok("three goals a day and three a week", a.size() == 3 and week.size() == 3, str(a))
	G.data.goals = {}
	_ok("the same day gives the same goals", _texts("daily") == a and _texts("weekly") == week)
	var seen := {}
	var weeks := {}
	for d in 28:
		Goals.day_is = 20808 + d                         # from a Monday on
		seen[str(_texts("daily"))] = true
		weeks[Goals.week_of(Goals.day_is)] = true
		if Goals.day_is % 7 == 20808 % 7:
			_ok("week starts on Monday, 7 days left", Goals.days_left() == 7, str(Goals.days_left())) if d == 0 else null
	_ok("28 days bring change", seen.size() >= 20 and weeks.size() == 4, "%d sets, %d weeks" % [seen.size(), weeks.size()])
	Goals.day_is = -1
	var day := Goals.today()
	_ok("the date of the device is used", day > 20000 and absf(day - Time.get_unix_time_from_system() / 86400.0) < 2.0, str(day))

func _counting() -> void:
	G.data.goals = {}
	Goals.day_is = 20900
	var rows := Goals.rows("daily")
	_ok("nothing counted yet", rows.all(func(r): return r.have == 0 and not r.done))
	_ok("nothing happens, nothing is paid", Goals.count({}).is_empty())
	var much := {}
	for k in ["shows", "rounds", "emotes", "jumps", "dives", "through", "races", "others", "lagoon", "fair", "alps", "clean", "top", "finals", "wins", "fives", "crew"]:
		much[k] = 1
	Goals.count(much)
	_ok("progress is kept", Goals.rows("daily").any(func(r): return r.have == 1))
	for k in much:
		much[k] = 1000
	var won := Goals.count(much)
	var pay: int = won.reduce(func(s, g): return s + g[1], 0)
	_ok("all six goals and the extra are paid", won.size() >= 5 and won.any(func(g): return g[0] == "All goals of today"), "%d lines, %d XP" % [won.size(), pay])
	_ok("never paid twice", Goals.count(much).is_empty())
	Goals.day_is += 1
	_ok("a new day starts at zero, the week goes on", Goals.rows("daily").all(func(r): return r.have == 0) and Goals.all_done("weekly") == (Goals.week_of(20900) == Goals.week_of(20901)))
	# every goal can be reached with the numbers a show counts
	for pool in Goals.DAILY + Goals.WEEKLY:
		for g in pool:
			if not much.has(g[0]) or g[1] < 1:
				_ok("goal without a number: " + g[2], false)

func _saving() -> void:
	G.data.goals = {}
	Goals.day_is = 20900
	Goals.count({"shows": 1, "rounds": 2, "jumps": 30, "dives": 4, "emotes": 1, "through": 2, "races": 1, "others": 1})
	G.data.fresh = ["bucket"]
	var before := str(Goals.rows("daily")) + str(Goals.rows("weekly"))
	G.write_save()
	G.data.goals = {}
	G.data.fresh = []
	G.load_save()
	G.write_save()
	_ok("goals survive a restart", str(Goals.rows("daily")) + str(Goals.rows("weekly")) == before and G.data.fresh == ["bucket"])
	var f := FileAccess.open(G.SAVE_PATH, FileAccess.WRITE)
	f.store_string('{"name": "You", "progr')
	f.close()
	G.data.fresh = []
	G.load_save()
	_ok("half a save file: the one before is used", G.data.fresh == ["bucket"])
	for broken in [{"day": 20900, "daily": "x", "week": "a"}, {"day": 20900, "daily": [{"pick": 99, "have": 1}, 3, {}], "week": 2986, "weekly": []}]:
		G.data.goals = broken
		_ok("a damaged save gives new goals", Goals.rows("daily").size() == 3 and Goals.rows("weekly").size() == 3)

func _rewards() -> void:
	var all := G.rewards()
	var levels := {}
	for r in all:
		if r.item.has("level"):
			levels[r.item.level] = true
		if UIKit.picture(r.kind, r.item.id) == null:
			_ok("no picture for %s %s" % [r.kind, r.item.id], false)
	for l in range(2, 41):
		if not levels.has(l):
			_ok("level %d brings nothing" % l, false)
	_ok("something new on every level from 2 to 40", levels.size() == 39, "%d rewards" % all.size())
	for h in G.HATS + G.ACCESSORIES:
		if h.id == "none":
			continue
		var loose := {}
		var n := Wear.build(h.id, G.DEFAULT_LOOK, loose)
		var tris := 0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				tris += mi.mesh.surface_get_array_index_len(s) / 3
		if n.get_child_count() == 0 or tris < 100:
			_ok("%s has no model" % h.id, false)
		n.free()
	_ok("every hat and extra has a model", true)

func _levels() -> void:
	G.data.progress = {"xp": 0, "level": 1, "wins": 0, "shows": 0, "rounds_qualified": 0}
	var total := 0
	while G.data.progress.level < 40:
		G.add_xp(100)
		total += 100
	_ok("level 40 after a sensible amount", total > 40000 and total < 70000, "%d XP" % total)
	_ok("nothing left to unlock by level", G.next_reward().is_empty())

## A whole show with the real game: the numbers arrive on the rewards screen.
func _in_the_game() -> void:
	G.data.goals = {}
	G.data.fresh = []
	G.data.progress = {"xp": 1500, "level": 10, "wins": 0, "shows": 0, "rounds_qualified": 0}
	Goals.day_is = 20900
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	while main.state != "menu":
		await get_tree().process_frame
	main.start_show("quick")
	await get_tree().process_frame
	main.show.tally = {"rounds": 3, "through": 3, "jumps": 90, "dives": 20, "emotes": 7, "races": 2, "others": 2, "clean": 2, "top": 2, "lagoon": 2, "fair": 2, "alps": 2}
	main.show.idx = 1
	main.show.tallied = 1
	main.show.qualified_rounds = 1
	main.to_rewards()
	await get_tree().process_frame
	for i in 30:
		await get_tree().process_frame
	var panel: Control = main.ui.screens.rewards.get_meta("parts").panel
	_ok("everything fits on the rewards screen", panel.size.y <= 716.0, "%d high" % panel.size.y)
	_ok("the show pays its goals", G.data.progress.level > 10 and G.data.fresh.has("bucket"), "level %d, new: %s" % [G.data.progress.level, G.data.fresh])
	main.to_menu()
	await get_tree().process_frame
	main.ui.show_screen("goals")
	await get_tree().process_frame
	await get_tree().process_frame
	_ok("goals screen opens", main.ui.current == "goals")
	main.open_customize()
	main.ui.cust_tab = "hats"
	main.ui._fill_customize()
	_ok("wardrobe marks what is new", main.ui._fresh_in("hats"))
	main.queue_free()
	await get_tree().process_frame
