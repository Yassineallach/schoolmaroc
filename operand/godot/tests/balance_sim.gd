## Balance simulation: 20 runs with the naive test bot, then 20 with a greedy player that plays,
## each turn, the highest-scoring digits any open line allows. Prints how far runs get and, per
## Challenge, score ÷ requirement and lines used. Slow (about 15–20 minutes).
## Usage: godot --headless --path . --script res://tests/balance_sim.gd
extends SceneTree
const Run = preload("res://core/run.gd")
const Bot = preload("res://tests/bot.gd")

func smart_round(r) -> void:
	var guard := 0
	while r.phase == "round" and guard < 20:
		guard += 1
		var g = r.grid
		var best_s := -1
		var best := []
		for li in r.open_lines():
			for t in g.line_candidates(li):
				var cells: Array = g.lines[li]["cells"]
				for j in cells.size():
					if not r.is_locked(cells[j]):
						r.entries[cells[j]] = t[0][j]
				r._best_cache = {}
				var b: Dictionary = r.best_ops(li)
				if b["found"] and b["score"] > best_s:
					best_s = b["score"]
					best = [li, t[0]]
				for c in cells:
					if not r.is_locked(c):
						r.entries.erase(c)
		r._best_cache = {}
		if best.is_empty():
			Bot.step(r)
			continue
		var cells: Array = g.lines[best[0]]["cells"]
		for j in cells.size():
			if not r.is_locked(cells[j]):
				r.set_digit(cells[j], best[1][j])
		if not r.submit(best[0]).get("ok", false):
			Bot.step(r)

func _init():
	var cat = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	for smart in [false, true]:
		var antes := {}
		var won := 0
		var ratio := {}
		var used := {}
		var t0 := Time.get_ticks_msec()
		for k in 20:
			var r = Run.new_run(cat, "SIM%d" % k)
			var steps := 0
			while steps < 4000:
				steps += 1
				if r.phase == "round" and smart:
					var key := "a%d%s" % [r.ante, ["S", "B", "X"][r.blind]]
					var before: int = r.open_lines().size()
					smart_round(r)
					if not ratio.has(key): ratio[key] = []; used[key] = []
					ratio[key].append(snappedf(float(r.score) / r.requirement, 0.01))
					used[key].append(before - r.open_lines().size())
					continue
				if not Bot.step(r):
					break
			antes[r.ante] = antes.get(r.ante, 0) + 1
			if r.won: won += 1
		print("smart=", smart, " ante reached: ", antes, " won: ", won, "  ", (Time.get_ticks_msec() - t0) / 1000, "s")
		if smart:
			for key in ratio:
				var v: Array = ratio[key]
				v.sort()
				var u: Array = used[key]
				var avg := 0.0
				for x in u: avg += x
				print("  ", key, " score/req median ", v[v.size() / 2], " min ", v[0], "  lines used avg ", snappedf(avg / u.size(), 0.1), " n=", v.size())
	quit()
