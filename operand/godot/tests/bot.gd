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
				if run.rewrites_left > 0 and not open.is_empty():
					run.rewrite(open[0])
				else:
					run.phase = "lost"  # nothing it can submit
		"cash_out":
			run.cash_out()
		"shop":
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


static func _try_play(run) -> bool:
	var g = run.grid
	var order: Array = run.open_lines()
	order.sort_custom(func(a, b): return g.lines[a]["cells"].size() > g.lines[b]["cells"].size())
	for li in order:
		for sol in _solutions(run, li):
			var cells: Array = g.lines[li]["cells"]
			for i in sol["digits"]:
				run.set_digit(cells[i], sol["digits"][i])
			for k in sol["ops"].size():
				run.set_op(li, k, sol["ops"][k])
			if run.submit(li)["ok"]:
				return true
			for i in sol["digits"]:
				run.clear_digit(cells[i])
	return false


## Candidate ways to fill a line: the hidden fill and its operators, then a capped search.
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
		for k in cells.size():
			pool.append(d)
	var found: Dictionary = g.solve_with(li, pool, run.rules["banned_ops"], BUDGET)
	if not found.is_empty():
		out.append(found)
	return out
