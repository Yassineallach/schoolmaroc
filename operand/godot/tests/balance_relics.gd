extends SceneTree
## Balance measurement for Relics (docs/06-balance.md): the smart bot plays a full Minor
## Challenge at Ante 3 on the same seeds with and without each Relic (every Play used), and the
## score and the money it makes are compared. Writes user://balance_relics.json:
##   id → {"lift": score with / score without, "dollars": extra $ per Challenge (scoring + cash out)}
## Run: godot --headless --path . --script res://tests/balance_relics.gd
## Env: RELICS=a,b (only these), SCENARIO=rich (every coating and mark on the grid, pending digits
## left in other lines, no Rewrites: the conditions situational Relics need), OUT=file name.
## Every run holds a baseline loadout (Unit Vector, Identity), as a player would mid-run.
## KIND=tool|anomaly|cell measures those instead: the item is given at the start of the Challenge
## (a Tool or Anomaly in a slot, used by the bot; a special cell placed on two empty cells).
const SEEDS := 4
const ANTE := 3


func _play(catalog: Dictionary, seed: String, relic: String) -> Array:
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var Registry = load("res://content/registry.gd")
	var x = Run.new_run(catalog, seed)
	x.ante = ANTE
	x.choose_boss()
	for b in ["unit", "identity"]:
		x.modifiers.append(Registry.make("modifiers", x.entry("modifiers", b)))
	var kind: String = OS.get_environment("KIND")
	if relic != "" and kind == "":
		x.modifiers.append(Registry.make("modifiers", x.entry("modifiers", relic)))
	x.money = 10
	x.start_blind()
	if relic != "" and kind in ["tool", "anomaly"]:
		x.consumables = [{"id": relic, "kind": kind}]
	if relic != "" and kind == "cell":
		var key: String = "mark" if relic.ends_with("_m") else ("finish" if relic in ["etched", "prismatic", "fractal", "inverse"] else "coating")
		for k in 2:
			x._place_cell_special({key: relic})
	var rich: bool = OS.get_environment("SCENARIO") == "rich"
	if rich:
		var cells: Array = x.grid.white_cells().filter(func(c): return not x.is_locked(c))
		x.rng.shuffle("balance", cells)
		var sp := [{"coating": "iron_c"}, {"coating": "zero"}, {"coating": "gilded"}, {"coating": "crystal_c"}, {"coating": "probable"},
			{"coating": "charged"}, {"mark": "gold_m"}, {"mark": "echo_m"}, {"coating": "weighted"}, {"coating": "variable_c"}]
		for i in mini(sp.size(), cells.size()):
			x.grid.specials[cells[i]] = sp[i]
		x.rewrites_left = 0
	var m0: int = x.money
	x.requirement = 1 << 40
	var guard := 0
	while x.phase == "round" and x.plays_left > 0 and not x.open_lines().is_empty() and guard < 40:
		guard += 1
		if rich:
			# leave a few pending digits (the hidden fill) in cells of other lines
			var free: Array = x.grid.white_cells().filter(func(c): return not x.is_locked(c) and not x.entries.has(c))
			for c in free.slice(0, 3):
				x.entries[c] = x.grid.solution[c]
		if OS.get_environment("KIND") in ["tool", "anomaly"]:
			load("res://tests/bot.gd")._use_items(x)
		if not SB._best_play(x):
			if x.rewrites_left > 0:
				x.rewrite(x.open_lines()[0])
			else:
				break
	var score: int = x.score
	var during: int = x.money - m0
	x.phase = "round"
	x.requirement = maxi(1, score)
	x._check_round_end()
	var cash: int = int(x.last_cash_out.get("total", 0)) if x.phase == "cash_out" else 0
	return [score, during + cash]


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var Registry = load("res://content/registry.gd")
	var only: String = OS.get_environment("RELICS")
	var base := []
	for k in SEEDS:
		base.append(_play(catalog, "RV%d" % k, ""))
	var out := {}
	var kind_env: String = OS.get_environment("KIND")
	var listing: Array = catalog[{"tool": "tools", "anomaly": "anomalies", "cell": "tile_mods"}.get(kind_env, "modifiers")]
	for e in listing:
		if kind_env == "" and not Registry.is_implemented("modifiers", e["id"]):
			continue
		if kind_env == "cell" and (e["id"].ends_with("_s") or e["id"] == "inverse"):
			continue        # stickers and Inverse are not cell properties
		if only != "" and not only.split(",").has(e["id"]):
			continue
		var s_with := 0
		var s_base := 0
		var d := 0
		for k in SEEDS:
			var r: Array = _play(catalog, "RV%d" % k, e["id"])
			s_with += r[0]
			s_base += base[k][0]
			d += r[1] - base[k][1]
		out[e["id"]] = {"lift": snappedf(float(s_with) / maxf(1.0, float(s_base)), 0.001), "dollars": snappedf(float(d) / SEEDS, 0.01)}
		print("RELIC %s %s" % [e["id"], out[e["id"]]])
	var name: String = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "balance_relics.json"
	var f := FileAccess.open("user://" + name, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("DONE ", out.size())
	quit()
