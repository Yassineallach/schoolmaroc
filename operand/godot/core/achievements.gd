## Achievements (docs/03-catalog.md, "Achievements"): which are earned, from the profile, the
## discoveries and the current run. Pure data in, ids out, so it is testable without the game.
extends RefCounted

const ORDER := ["a_first", "a_ante4", "a_ante8", "a_ante12", "a_spectrum", "a_quint", "a_geometric", "a_grid",
	"a_10k", "a_1m", "a_1b", "a_rich", "a_debt", "a_legend", "a_all_mods", "a_all_theorems", "a_all_decks",
	"a_rigor8", "a_no_discard", "a_pure_sum", "a_challenges", "a_lemma5", "a_level10", "a_planets"]


## Folds what a run did into the profile's lifetime records (Theorems redeemed, Upgrades used,
## wins by Rule Variant). Call before check().
static func record(profile: Dictionary, run) -> void:
	if run == null:
		return
	var th: Array = profile.get("theorems_ever", [])
	for t in run.theorems:
		if not th.has(t):
			th.append(t)
	profile["theorems_ever"] = th
	var up: Array = profile.get("upgrades_ever", [])
	for u in run.stats.get("upgrades_used", []):
		if not up.has(u):
			up.append(u)
	profile["upgrades_ever"] = up
	if run.won:
		var wb: Array = profile.get("wins_by_bag", [])
		if run.trial_id == "" and not wb.has(run.bag_id):
			wb.append(run.bag_id)
		profile["wins_by_bag"] = wb
		if run.trial_id == "" and run.rigor >= 8:
			profile["won_rigor8"] = true
		if run.trial_id == "" and int(run.stats.get("rewrites_used", 0)) == 0:
			profile["won_no_rewrite"] = true


## Ids earned now that are not in profile["achievements"] yet.
static func check(profile: Dictionary, discovered: Dictionary, run, catalog: Dictionary) -> Array:
	var have: Array = profile.get("achievements", [])
	var got := {}
	var won_any: bool = int(profile.get("wins", 0)) > 0 or (run != null and run.won)
	got["a_first"] = won_any
	got["a_ante8"] = won_any
	got["a_rigor8"] = profile.get("won_rigor8", false)
	got["a_no_discard"] = profile.get("won_no_rewrite", false)
	var trials_won: Array = profile.get("trials_won", [])
	got["a_pure_sum"] = trials_won.has("c_kakuro")
	got["a_challenges"] = catalog["challenges"].all(func(c): return trials_won.has(c["id"]))
	got["a_all_decks"] = catalog["bags"].all(func(b): return profile.get("wins_by_bag", []).has(b["id"]))
	got["a_all_theorems"] = catalog["theorems"].all(func(t): return profile.get("theorems_ever", []).has(t["id"]))
	got["a_planets"] = catalog["celestials"].all(func(c): return profile.get("upgrades_ever", []).has(c["id"]))
	got["a_all_mods"] = catalog["modifiers"].all(func(m): return discovered.get("modifiers", {}).has(m["id"]))
	var best: int = int(profile.get("best_line", 0))
	if run != null:
		best = maxi(best, int(run.stats.get("best_line", 0)))
		got["a_ante4"] = run.ante >= 4
		got["a_ante12"] = run.ante >= 12
		got["a_spectrum"] = int(run.stats.get("max_op_types", 0)) >= 3
		got["a_quint"] = run.stats.get("ratio4", false)
		got["a_geometric"] = run.stats.get("doubling_seq", false)
		got["a_grid"] = run.stats.get("grid_in_one", false)
		got["a_rich"] = run.money >= 100
		got["a_debt"] = run.money < 0
		got["a_legend"] = run.modifiers.any(func(m): return m.data.get("rarity", "") == "legendary")
		got["a_lemma5"] = int(run.stats.get("skips", 0)) >= 5
		got["a_level10"] = run.levels.values().any(func(v): return int(v) >= 10)
	got["a_ante4"] = got.get("a_ante4", false) or int(profile.get("best_ante", 0)) >= 4
	got["a_10k"] = best >= 10000
	got["a_1m"] = best >= 1000000
	got["a_1b"] = best >= 1000000000
	var out := []
	for id in ORDER:
		if got.get(id, false) and not have.has(id):
			out.append(id)
	return out
