## A simple automatic player for tests and balance runs. Not smart: it plays the longest line
## it can solve from its hand, discards when stuck, and buys whatever it can afford.
extends RefCounted

const BUDGET := 3000


static func step(run) -> bool:
	match run.phase:
		"blind_select":
			run.start_blind()
		"round":
			if not _try_play(run):
				if run.discards_left > 0 and not run.draw_pile.is_empty():
					var h: Array = run.hand.duplicate()
					h.sort_custom(func(a, b): return run.tiles[a]["value"] > run.tiles[b]["value"])
					run.discard(h.slice(0, min(5, h.size())))
				else:
					_miss(run)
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
	var order := range(run.grid.lines.size())
	order.sort_custom(func(a, b): return run.grid.lines[a]["cells"].size() > run.grid.lines[b]["cells"].size())
	var pool: Array = run.hand.map(func(u): return int(run.tiles[u]["value"]))
	for li in order:
		if not run.grid.is_open(li):
			continue
		var sol: Dictionary = run.grid.solve_with(li, pool, run.rules["banned_ops"], BUDGET)
		if sol.is_empty():
			continue
		var placement := {}
		var free_hand: Array = run.hand.duplicate()
		for i in sol["digits"]:
			for u in free_hand:
				if int(run.tiles[u]["value"]) == sol["digits"][i]:
					placement[run.grid.lines[li]["cells"][i]] = u
					free_hand.erase(u)
					break
		var r: Dictionary = run.play(li, placement, sol["ops"])
		if r["ok"]:
			return true
	return false


static func _miss(run) -> void:
	for li in run.grid.lines.size():
		if not run.grid.is_open(li):
			continue
		var locked: Dictionary = run.grid.locked_in(li)
		var cells: Array = run.grid.lines[li]["cells"]
		if cells.size() - locked.size() > run.hand.size():
			continue
		var placement := {}
		var k := 0
		for i in cells.size():
			if not locked.has(i):
				placement[cells[i]] = run.hand[k]
				k += 1
		var ops := []
		var allowed := ["+", "-", "*", "/"].filter(func(o): return not run.rules["banned_ops"].has(o))
		for i in cells.size() - 1:
			ops.append(allowed[0])
		if run.play(li, placement, ops)["ok"]:
			return
	run.phase = "lost"  # nothing playable at all
