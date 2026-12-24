## Unlocks: items that start locked and the condition that opens each (docs/02-design.md §13,
## Unlocks). The locked set and each condition follow the reference's own (its locked Jokers,
## Vouchers and Decks), with the condition carried over to the grid. Pure data in, ids out.
##
## ctx: {"career": totals over finished runs plus the run in progress, "profile", "discovered",
##       "run" (or null)}. progress(id, ctx) returns [have, need]; an item unlocks at have >= need.
extends RefCounted

## id → [kind, condition text]
const LOCKED := {
	# Relics
	"gilt_edge": ["modifiers", "Play a line holding a Gilded cell"],
	"approximation": ["modifiers", "Lose 5 runs"],
	"last_term": ["modifiers", "Play 200 lines"],
	"prime_echo": ["modifiers", "Score 300 prime digits"],
	"valuation": ["modifiers", "Sell 20 Relics"],
	"breadth": ["modifiers", "Win 5 Challenges in a row with a single Play each"],
	"proof_certificate": ["modifiers", "Have a Gilded cell with a Gold Mark in a grid"],
	"smear": ["modifiers", "Have 3 Variable cells in one grid"],
	"retrospect": ["modifiers", "Continue a saved run"],
	"leading_digit": ["modifiers", "Beat a Boss with a Scatter line"],
	"rough_product": ["modifiers", "Use × 30 times in one run"],
	"plus_stone": ["modifiers", "Use + 30 times in one run"],
	"minus_arrow": ["modifiers", "Use − 30 times in one run"],
	"obelus": ["modifiers", "Use ÷ 30 times in one run"],
	"shard_count": ["modifiers", "Have 5 Crystal cells in one grid"],
	"duplicate_mod": ["modifiers", "Reach Ante 4"],
	"polynomial": ["modifiers", "Reach Ante 8"],
	"composition": ["modifiers", "Win a run"],
	"smallest_prime": ["modifiers", "Win a run in 18 Challenges or fewer"],
	"draft_paper": ["modifiers", "Win a run in 12 Challenges or fewer"],
	"loaded_die": ["modifiers", "Score 10,000 in one line"],
	"target_digit": ["modifiers", "Score 1,000,000 in one line"],
	"mixed_pair": ["modifiers", "Play an All Divide line holding a 7"],
	"exploit": ["modifiers", "Beat a Boss with one Play and no Rewrite"],
	"seventh": ["modifiers", "Have three 7s erased in one Challenge"],
	"duality": ["modifiers", "Win a run without scoring Evens or Odds"],
	"trinity": ["modifiers", "Win a run without scoring Primes"],
	"tetrad": ["modifiers", "Win a run without scoring a Ratio"],
	"order": ["modifiers", "Win a run without scoring a Run"],
	"uniformity": ["modifiers", "Win a run without playing a pure Form"],
	"leverage": ["modifiers", "Score 100,000,000 in one line"],
	"invariant": ["modifiers", "Win a run never holding more than 4 Relics"],
	"recursion": ["modifiers", "Rewrite a line whose written digits form a Ratio"],
	"survey": ["modifiers", "Have $400"],
	"eight_held": ["modifiers", "Win a Challenge playing only All Plus lines"],
	"qualification": ["modifiers", "Collect 16 special cells in one run"],
	"toolsmith": ["modifiers", "Discover every Tool"],
	"stargazer": ["modifiers", "Discover every Upgrade"],
	"contradiction": ["modifiers", "Sell 50 Relics"],
	"bootstrap": ["modifiers", "Hold 2 Fractal Relics at once"],
	# Theorems
	"pigeonhole_2": ["theorems", "Spend $2,500 in total"],
	"halving": ["theorems", "Redeem 10 Theorems in one run"],
	"fine_structure": ["theorems", "Hold 5 Relics with a finish at once"],
	"recursive_step": ["theorems", "Reroll the shop 100 times"],
	"anomaly_detector": ["theorems", "Use 25 Tools"],
	"celestial_mechanics": ["theorems", "Use 25 Planets"],
	"strong_induction": ["theorems", "Write 2,500 digits"],
	"recycling": ["theorems", "Use 300 Rewrites"],
	"tool_monopoly": ["theorems", "Buy 50 Tools"],
	"sky_survey": ["theorems", "Buy 50 Upgrades"],
	"unbounded_growth": ["theorems", "Earn the most interest 10 rounds in a row"],
	"power_set": ["theorems", "Redeem Empty Set 10 times"],
	"coated_market": ["theorems", "Buy 20 cells"],
	"deep_regression": ["theorems", "Reach Ante 12"],
	"reformulation": ["theorems", "Discover 25 Bosses"],
	"extended_memory": ["theorems", "Win a Challenge with 1 Rewrite or fewer per round"],
	# Rule Variants
	"proof": ["bags", "Discover 20 items"],
	"capital": ["bags", "Discover 50 items"],
	"efficiency": ["bags", "Discover 75 items"],
	"abstract": ["bags", "Discover 100 items"],
	"toolkit": ["bags", "Win with Standard Rules"],
	"orbital": ["bags", "Win with Proof Rules"],
	"anomalous": ["bags", "Win with Capital Rules"],
	"composite": ["bags", "Win with Efficiency Rules"],
	"binary": ["bags", "Win with Abstract Rules"],
	"merchant": ["bags", "Win at Rigor 2"],
	"wide": ["bags", "Win at Rigor 3"],
	"stereo": ["bags", "Win at Rigor 4"],
	"equilibrium": ["bags", "Win at Rigor 5"],
	"random": ["bags", "Win at Rigor 7"],
}

## Career counters: summed over runs (Game folds each finished run's stats into the profile).
const SUMMED := ["lines", "primes_scored", "relics_sold", "dollars_spent", "rerolls", "tools_used", "planets_used",
	"digits_entered", "rewrites_used", "tools_bought", "planets_bought", "cells_bought", "empty_set"]
## Career records: the best seen in any run.
const MAXED := ["max_single_streak", "max_interest_streak", "best_line", "max_sevens"]
## Career flags: true once seen in any run.
const FLAGS := ["gilded_played", "boss_scatter", "seven_quotient", "boss_one_play", "rewrote_ratio",
	"all_plus_challenge", "few_rewrites_win"]


static func is_locked(id: String, unlocked: Array) -> bool:
	return LOCKED.has(id) and not unlocked.has(id)


## What this run has already added to the career: a won run is folded at its win and again when its
## Endless part ends, and only the difference counts. (A save from before this was kept counts what
## it has now as added.)
static func _added(run) -> Dictionary:
	if not run.stats.get("_folded", false):
		return {}
	if not run.stats.has("_folded_at"):
		run.stats["_folded_at"] = _totals(run)
	return run.stats["_folded_at"]


static func _totals(run) -> Dictionary:
	var out := {}
	for k in SUMMED:
		out[k] = int(run.stats.get(k, 0))
	return out


## Folds a finished run's statistics into profile["career"] (each thing counts once).
static func fold(profile: Dictionary, run) -> void:
	if run == null:
		return
	var c: Dictionary = profile.get("career", {})
	var added := _added(run)
	for k in SUMMED:
		c[k] = int(c.get(k, 0)) + int(run.stats.get(k, 0)) - int(added.get(k, 0))
	for k in MAXED:
		c[k] = maxi(int(c.get(k, 0)), int(run.stats.get(k, 0)))
	for k in FLAGS:
		if run.stats.get(k, false):
			c[k] = true
	profile["career"] = c
	run.stats["_folded_at"] = _totals(run)
	if run.stats.get("_folded", false):
		return                       # its win is recorded; the end of Endless is not a loss
	if run.phase == "lost":
		c["losses"] = int(c.get("losses", 0)) + 1
	if run.won and run.trial_id == "":
		var w: Array = c.get("win_records", [])
		w.append({"bag": run.bag_id, "rigor": run.rigor, "rounds": int(run.stats.get("rounds", 0)),
			"max_relics": int(run.stats.get("max_relics", 0)),
			"played": run.stats.keys().filter(func(k): return str(k).begins_with("played_") and int(run.stats[k]) > 0),
			"forms": run.stats.get("forms_played", [])})
		c["win_records"] = w
	run.stats["_folded"] = true


## The career so far, including the run in progress (not yet folded).
static func career(profile: Dictionary, run) -> Dictionary:
	var c: Dictionary = profile.get("career", {}).duplicate(true)
	if run != null:
		var added := _added(run)
		for k in SUMMED:
			c[k] = int(c.get(k, 0)) + int(run.stats.get(k, 0)) - int(added.get(k, 0))
		for k in MAXED:
			c[k] = maxi(int(c.get(k, 0)), int(run.stats.get(k, 0)))
		for k in FLAGS:
			if run.stats.get(k, false):
				c[k] = true
	return c


static func _wins(c: Dictionary, pred: Callable) -> int:
	return c.get("win_records", []).filter(pred).size()


## [have, need] for one locked item.
static func progress(id: String, ctx: Dictionary) -> Array:
	var c: Dictionary = ctx["career"]
	var p: Dictionary = ctx["profile"]
	var d: Dictionary = ctx["discovered"]
	var run = ctx.get("run")
	var flag := func(k: String) -> Array: return [1 if c.get(k, false) else 0, 1]
	var cnt := func(k: String, n: int) -> Array: return [mini(int(c.get(k, 0)), n), n]
	var in_run := func(k: String, n: int) -> Array: return [mini(int(run.stats.get(k, 0)), n) if run else 0, n]
	var grid_count := func(pred: Callable, n: int) -> Array:
		if run == null or run.grid == null:
			return [0, n]
		return [mini(run.grid.specials.values().filter(pred).size(), n), n]
	var won_without := func(pattern: String) -> Array:
		return [mini(_wins(c, func(w): return not w["played"].has("played_" + pattern)), 1), 1]
	var disc := func(kind: String) -> int: return d.get(kind, {}).size()
	var total_disc := 0
	for k in d:
		total_disc += d[k].size()
	match id:
		"gilt_edge": return flag.call("gilded_played")
		"approximation": return cnt.call("losses", 5)
		"last_term": return cnt.call("lines", 200)
		"prime_echo": return cnt.call("primes_scored", 300)
		"valuation": return cnt.call("relics_sold", 20)
		"breadth": return [mini(int(c.get("max_single_streak", 0)), 5), 5]
		"proof_certificate": return grid_count.call(func(sp): return sp.get("coating", "") == "gilded" and sp.get("mark", "") == "gold_m", 1)
		"smear": return grid_count.call(func(sp): return sp.get("coating", "") == "variable_c", 3)
		"retrospect": return [1 if p.get("continued", false) else 0, 1]
		"leading_digit": return flag.call("boss_scatter")
		"rough_product": return in_run.call("ops_*", 30)
		"plus_stone": return in_run.call("ops_+", 30)
		"minus_arrow": return in_run.call("ops_-", 30)
		"obelus": return in_run.call("ops_/", 30)
		"shard_count": return grid_count.call(func(sp): return sp.get("coating", "") == "crystal_c", 5)
		"duplicate_mod": return [mini(maxi(int(p.get("best_ante", 0)), run.ante if run else 0), 4), 4]
		"polynomial": return [mini(maxi(int(p.get("best_ante", 0)), run.ante if run else 0), 8), 8]
		"composition": return [mini(c.get("win_records", []).size(), 1), 1]
		"smallest_prime": return [mini(_wins(c, func(w): return int(w["rounds"]) <= 18), 1), 1]
		"draft_paper": return [mini(_wins(c, func(w): return int(w["rounds"]) <= 12), 1), 1]
		"loaded_die": return [1 if int(c.get("best_line", 0)) >= 10000 else 0, 1]
		"target_digit": return [1 if int(c.get("best_line", 0)) >= 1000000 else 0, 1]
		"leverage": return [1 if int(c.get("best_line", 0)) >= 100000000 else 0, 1]
		"mixed_pair": return flag.call("seven_quotient")
		"exploit": return flag.call("boss_one_play")
		"seventh": return [mini(int(c.get("max_sevens", 0)), 3), 3]
		"duality": return won_without.call("parity")
		"trinity": return won_without.call("prime_set")
		"tetrad": return won_without.call("geometric")
		"order": return won_without.call("sequence")
		"uniformity": return [mini(_wins(c, func(w): return not w["forms"].any(func(f): return f in ["sum", "product", "difference", "quotient"])), 1), 1]
		"invariant": return [mini(_wins(c, func(w): return int(w["max_relics"]) <= 4), 1), 1]
		"recursion": return flag.call("rewrote_ratio")
		"survey": return [1 if run and run.money >= 400 else (1 if p.get("had_400", false) else 0), 1]
		"eight_held": return flag.call("all_plus_challenge")
		"qualification": return [mini(run.cell_specials.size() if run else 0, 16), 16]
		"toolsmith": return [mini(disc.call("tools"), 27), 27]
		"stargazer": return [mini(disc.call("celestials"), 12), 12]
		"contradiction": return cnt.call("relics_sold", 50)
		"bootstrap": return [mini(run.modifiers.filter(func(m): return m.state.get("finish", "") == "fractal").size() if run else 0, 2), 2]
		"pigeonhole_2": return cnt.call("dollars_spent", 2500)
		"halving": return [mini(run.theorems.size() if run else 0, 10), 10]
		"fine_structure": return [mini(run.modifiers.filter(func(m): return m.state.get("finish", "") != "").size() if run else 0, 5), 5]
		"recursive_step": return cnt.call("rerolls", 100)
		"anomaly_detector": return cnt.call("tools_used", 25)
		"celestial_mechanics": return cnt.call("planets_used", 25)
		"strong_induction": return cnt.call("digits_entered", 2500)
		"recycling": return cnt.call("rewrites_used", 300)
		"tool_monopoly": return cnt.call("tools_bought", 50)
		"sky_survey": return cnt.call("planets_bought", 50)
		"unbounded_growth": return [mini(int(c.get("max_interest_streak", 0)), 10), 10]
		"power_set": return cnt.call("empty_set", 10)
		"coated_market": return cnt.call("cells_bought", 20)
		"deep_regression": return [mini(maxi(int(p.get("best_ante", 0)), run.ante if run else 0), 12), 12]
		"reformulation": return [mini(disc.call("bosses"), 25), 25]
		"extended_memory": return flag.call("few_rewrites_win")
		"proof": return [mini(total_disc, 20), 20]
		"capital": return [mini(total_disc, 50), 50]
		"efficiency": return [mini(total_disc, 75), 75]
		"abstract": return [mini(total_disc, 100), 100]
		"toolkit": return [mini(_wins(c, func(w): return w["bag"] == "draft"), 1), 1]
		"orbital": return [mini(_wins(c, func(w): return w["bag"] == "proof"), 1), 1]
		"anomalous": return [mini(_wins(c, func(w): return w["bag"] == "capital"), 1), 1]
		"composite": return [mini(_wins(c, func(w): return w["bag"] == "efficiency"), 1), 1]
		"binary": return [mini(_wins(c, func(w): return w["bag"] == "abstract"), 1), 1]
		"merchant": return [mini(_wins(c, func(w): return int(w["rigor"]) >= 2), 1), 1]
		"wide": return [mini(_wins(c, func(w): return int(w["rigor"]) >= 3), 1), 1]
		"stereo": return [mini(_wins(c, func(w): return int(w["rigor"]) >= 4), 1), 1]
		"equilibrium": return [mini(_wins(c, func(w): return int(w["rigor"]) >= 5), 1), 1]
		"random": return [mini(_wins(c, func(w): return int(w["rigor"]) >= 7), 1), 1]
	return [0, 1]


## Locked ids whose condition is now met.
static func check(unlocked: Array, ctx: Dictionary) -> Array:
	var out := []
	for id in LOCKED:
		if unlocked.has(id):
			continue
		var pr: Array = progress(id, ctx)
		if int(pr[0]) >= int(pr[1]):
			out.append(id)
	return out
