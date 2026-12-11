extends SceneTree
## Balance measurement for Relics (docs/06-balance.md): the smart bot plays a full Minor
## Challenge at Ante 3 on the same seeds with and without each Relic (every Play used), and the
## score and the money it makes are compared. Writes user://balance_relics.json:
##   id → {"lift": score with / score without, "dollars": extra $ per Challenge (scoring + cash out)}
## Run: godot --headless --path . --script res://tests/balance_relics.gd
const SEEDS := 4
const ANTE := 3


func _play(catalog: Dictionary, seed: String, relic: String) -> Array:
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var Registry = load("res://content/registry.gd")
	var x = Run.new_run(catalog, seed)
	x.ante = ANTE
	x.choose_boss()
	if relic != "":
		x.modifiers.append(Registry.make("modifiers", x.entry("modifiers", relic)))
	x.money = 10
	x.start_blind()
	var m0: int = x.money
	x.requirement = 1 << 40
	var guard := 0
	while x.phase == "round" and x.plays_left > 0 and not x.open_lines().is_empty() and guard < 40:
		guard += 1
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
	for e in catalog["modifiers"]:
		if not Registry.is_implemented("modifiers", e["id"]):
			continue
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
	var f := FileAccess.open("user://balance_relics.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("DONE ", out.size())
	quit()
