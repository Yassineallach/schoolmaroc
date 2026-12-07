## A simple automatic player for tests and balance runs. Not smart: it writes the longest line
## it can solve (the hidden fill first, then a capped search), Rewrites a line when stuck,
## and buys whatever it can afford.
extends RefCounted

const BUDGET := 3000


static func step(run) -> bool:
	match run.phase:
		"blind_select":
			_finish_pack(run)     # a Lemma can open a free Pack here
			# A run tagged "bot_skip" skips every Minor and Major Challenge it may.
			if run.has_meta("bot_skip") and run.can_skip() == "":
				run.skip_blind()
			else:
				run.start_blind()
		"round":
			_use_items(run)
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
			_use_items(run)
			for i in run.shop["items"].size():
				run.buy(i)
			_use_items(run)
			run.leave_shop()
		_:
			return false
	return true


## Uses every Tool and Upgrade it can: Tools that need the grid only in a round, on the
## first valid targets it finds. Items that cannot be used stay.
static func _use_items(run) -> void:
	var Tools = load("res://core/tools.gd")
	var i := 0
	var guard := 0
	while i < run.consumables.size() and guard < 20:
		guard += 1
		var c: Dictionary = run.consumables[i]
		var targets := []
		if c["kind"] in ["tool", "anomaly"] and Tools.needs_targets(c["id"]):
			if run.phase != "round":
				i += 1
				continue
			var spec: Array = Tools.spec(c["id"])
			var cands := []
			if spec[0] == "lines":
				cands = run.open_lines()
			else:
				for y in range(1, run.grid.height + 1):
					for x in range(1, run.grid.width + 1):
						if Tools.valid_target(run, c["id"], Vector2i(x, y)):
							cands.append(Vector2i(x, y))
			targets = cands.slice(0, spec[1])
		if not run.use_consumable(i, targets).get("ok", false):
			i += 1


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
