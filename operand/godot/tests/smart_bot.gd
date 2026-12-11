## A player for balance measurements: each Play it tries up to CAP ways to fill every open line
## (any digits that hit the target around the locked ones, not just the hidden fill), keeps the
## best-scoring by the run's own estimate, and plays it. In the shop it buys Relics, uses
## Upgrades on the Patterns it plays most, opens Packs and redeems Theorems when it can afford them.
## Not a strong player; a consistent one, so changes in balance show up as changes in its results.
extends RefCounted

const Bot = preload("res://tests/bot.gd")
const CAP := 24


static func step(run) -> bool:
	match run.phase:
		"blind_select":
			Bot._finish_pack(run)
			run.start_blind()
		"round":
			Bot._use_items(run)
			if not _best_play(run):
				var open: Array = run.open_lines()
				if run.rewrites_left > 0 and not open.is_empty():
					var stuck: Array = open.filter(func(li): return run.line_stuck(li))
					run.rewrite(stuck[0] if not stuck.is_empty() else open[0])
				else:
					run._check_round_end()
					if run.phase == "round":
						run.phase = "lost"
		"cash_out":
			run.cash_out()
		"shop":
			_shop(run)
			run.leave_shop()
		_:
			return false
	return true


## Every way to fill line li worth trying: candidate digit tuples (short lines) or the hidden fill.
static func _fills(run, li: int) -> Array:
	var g = run.grid
	var cells: Array = g.lines[li]["cells"]
	var out := []
	if cells.size() <= 4:
		var cands: Array = g.line_candidates(li)
		var step_n: int = maxi(1, cands.size() / CAP)
		for k in range(0, cands.size(), step_n):
			out.append(cands[k][0])
	var hidden := []
	for c in cells:
		hidden.append(int(g.tiles[c]["value"]) if g.tiles.has(c) else int(g.solution[c]))
	out.append(hidden)
	return out


static func _best_play(run) -> bool:
	var g = run.grid
	var best := {"score": -1}
	var saved: Dictionary = run.entries.duplicate()
	var pin: Vector2i = run.pinned_cell()
	for li in run.open_lines():
		if pin != Vector2i(-1, -1) and not g.lines[li]["cells"].has(pin):
			continue          # The Fixed Point: only lines through the pinned cell can be played
		if run.target_hidden(li) and not (run.active_boss() and run.active_boss().id == "fog"):
			continue          # a player cannot aim at a target hidden until the line is full
			                  # (The Fog only needs one digit written to show it)
		var cells: Array = g.lines[li]["cells"]
		for fill in _fills(run, li):
			run.entries = saved.duplicate()
			var ok := true
			for j in cells.size():
				if g.tiles.has(cells[j]):
					continue
				run.entries[cells[j]] = fill[j]
			run._best_cache = {}
			var b: Dictionary = run.best_ops(li)
			if ok and b["found"] and b["score"] > best["score"]:
				best = {"score": b["score"], "li": li, "fill": fill}
	run.entries = saved
	run._best_cache = {}
	if best["score"] < 0:
		return false
	var cells2: Array = g.lines[best["li"]]["cells"]
	for j in cells2.size():
		if not g.tiles.has(cells2[j]):
			run.entries[cells2[j]] = best["fill"][j]
	run._best_cache = {}
	return run.submit(best["li"]).get("ok", false)


static func _shop(run) -> void:
	Bot._finish_pack(run)
	var rank := {"rare": 3, "uncommon": 2, "common": 1, "legendary": 4}
	var order: Array = range(run.shop["items"].size())
	order.sort_custom(func(a, b):
		var ia: Dictionary = run.shop["items"][a]
		var ib: Dictionary = run.shop["items"][b]
		return rank.get(run.entry("modifiers", ia["id"]).get("rarity", ""), 0) > rank.get(run.entry("modifiers", ib["id"]).get("rarity", ""), 0))
	for i in order:
		var it: Dictionary = run.shop["items"][i]
		if it["kind"] == "modifier":
			run.buy(i)
		elif it["kind"] == "celestial":
			run.buy_and_use(i)
		elif it["kind"] in ["tool", "anomaly"] and run.money >= 8:
			if run.buy_and_use(i).get("ok", false) == false:
				run.buy(i)
	if run.money >= 14:
		run.redeem_theorem()
	for i in run.shop.get("packs", []).size():
		if run.money >= 8 and run.open_pack(i).get("ok", false):
			Bot._finish_pack(run)
	Bot._use_items(run)
