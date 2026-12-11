extends SceneTree
## Balance measurement: what the smart bot can score in each Challenge, Ante by Ante. Every
## Challenge is played to its last Play (requirement out of reach), its total recorded, then it
## counts as won so the run goes on with normal cash out and shop.
func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var runs := int(OS.get_environment("POT_RUNS")) if OS.get_environment("POT_RUNS") != "" else 16
	var pot := {}
	for k in runs:
		var x = Run.new_run(catalog, "POT%d" % k)
		var guard := 0
		while x.ante <= 8 and guard < 6000:
			guard += 1
			if x.phase == "round":
				x.requirement = 1 << 40
				if not SB._best_play(x):
					var open: Array = x.open_lines()
					if x.rewrites_left > 0 and not open.is_empty():
						x.rewrite(open[0])
					else:
						x.plays_left = 0
				if x.plays_left <= 0 or x.open_lines().is_empty():
					var key := "%d.%d" % [x.ante, x.blind]
					if not pot.has(key):
						pot[key] = []
					pot[key].append(x.score)
					x.requirement = x.score
					x.phase = "round"
					x._check_round_end()
					if x.phase != "cash_out":
						x.phase = "cash_out"
						x._compute_cash_out()
			elif x.phase in ["lost", "won"]:
				break
			else:
				SB.step(x)
	var keys: Array = pot.keys()
	keys.sort_custom(func(a, b): return float(a) < float(b))
	for key in keys:
		var v: Array = pot[key]
		v.sort()
		print("POT %s n=%d p20=%d p50=%d p80=%d" % [key, v.size(), v[int(v.size() * 0.2)], v[v.size() / 2], v[int(v.size() * 0.8)]])
	quit()
