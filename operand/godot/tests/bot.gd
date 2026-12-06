## A simple automatic player for tests and balance runs. Not smart: it writes the longest line
## it can solve (the hidden fill first, then a capped search), Rewrites a line when stuck,
## and buys whatever it can afford.
extends RefCounted

const BUDGET := 3000


static func step(run) -> bool:
	match run.phase:
		"blind_select":
			run.start_blind()
		"round":
			if not _try_play(run):
				var open: Array = run.open_lines()
				var stuck: Array = open.filter(func(li): return run.line_stuck(li))
				if run.rewrites_left > 0 and not open.is_empty():
					run.rewrite(stuck[0] if not stuck.is_empty() else open[0])
				else:
					run._check_round_end()
					if run.phase == "round":
						run.phase = "lost"  # nothing it can submit
		"cash_out":
			run.cash_out()
		"shop":
			_finish_pack(run)
			run.redeem_theorem()
			for i in run.shop.get("packs", []).size():
				if run.open_pack(i).get("ok", false):
					_finish_pack(run)
			while not run.consumables.is_empty():
				run.use_consumable(0)
			for i in run.shop["items"].size():
				run.buy(i)
			while not run.consumables.is_empty():
				run.use_consumable(0)
			run.leave_shop()
		_:
			return false
	return true


## Takes the first choices a Pack allows, then skips the rest.
static func _finish_pack(run) -> void:
	var guard := 0
	while not run.pack_open.is_empty() and guard < 10:
		guard += 1
		var took := false
		for j in run.pack_open["choices"].size():
			if not run.pack_open["taken"].has(j) and run.pick_from_pack(j).get("ok", false):
				took = true
				break
		if not took:
			run.skip_pack()


static func _try_play(run) -> bool:
	var g = run.grid
	var order: Array = run.open_lines()
	order.sort_custom(func(a, b): return g.lines[a]["cells"].size() > g.lines[b]["cells"].size())
	for li in order:
		for sol in _solutions(run, li):
			var cells: Array = g.lines[li]["cells"]
			for i in sol["digits"]:
				run.set_digit(cells[i], sol["digits"][i])
			if run.submit(li)["ok"]:
				return true
			for i in sol["digits"]:
				run.clear_digit(cells[i])
	return false


## Candidate digits for a line: the hidden fill, then a capped search. Operators are found by the run.
static func _solutions(run, li: int) -> Array:
	var g = run.grid
	var out := []
	var cells: Array = g.lines[li]["cells"]
	var hidden := {}
	for i in cells.size():
		if not g.tiles.has(cells[i]):
			hidden[i] = g.solution[cells[i]]
	out.append({"digits": hidden, "ops": g.lines[li]["solution_ops"]})
	var pool := []
	for d in run.rules["digits"]:
		pool.append(d)   # a digit appears once per line
	var found: Dictionary = g.solve_with(li, pool, run.rules["banned_ops"], BUDGET)
	if not found.is_empty():
		out.append(found)
	return out
