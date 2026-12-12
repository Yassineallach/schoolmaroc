extends SceneTree
## Balance measurement over whole runs (docs/06-balance.md), for items whose value shows only over
## a run (Relics that grow, pay money, change rules or the shop; Rule Variants; Rigor). The smart
## bot plays full runs on the same seeds; each item is compared with the same runs without it.
## Env: MODE=relics|bags|rigor|trials, ITEMS=a,b (relics), RUNS=n, OUT=file.
## Writes user://<OUT>: id → {"ante": mean Ante reached, "wins": wins, "runs": n}; "_base" for the
## baseline.


const LATE := ["regression", "deep_regression"]


func _run(catalog: Dictionary, seed: String, bag: String, rigor: int, relic: String) -> Array:
	# relic may be "theorem:<id>" (redeemed at the start) or "lemma:<id>" (held from the start)
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var Registry = load("res://content/registry.gd")
	var x = Run.new_run(catalog, seed, bag, rigor)
	if OS.get_environment("AREA") != "":
		x.params["area"] = int(OS.get_environment("AREA"))     # area-size experiments
	var late := ""
	if relic.begins_with("theorem:"):
		var t: String = relic.trim_prefix("theorem:")
		if t in LATE:
			late = t        # acts once on the Ante: redeemed when Ante 3 begins
		else:
			x.theorems.append(t)
			x._apply_theorem(t)
	elif relic.begins_with("trial:"):
		x.apply_trial(relic.trim_prefix("trial:"))
	elif relic.begins_with("lemma:"):
		load("res://core/lemmas.gd").add(x, {"id": relic.trim_prefix("lemma:"), "pattern": "parity"})
	elif relic != "":
		x.modifiers.append(Registry.make("modifiers", x.entry("modifiers", relic)))
	var steps := 0
	while SB.step(x) and steps < 8000 and not x.won:
		steps += 1
		if late != "" and x.phase == "blind_select" and x.ante >= 3:
			x.theorems.append(late)
			x._apply_theorem(late)
			late = ""
	return [mini(x.ante, 9), 1 if x.won else 0]


func _measure(catalog: Dictionary, runs: int, bag: String, rigor: int, relic: String) -> Dictionary:
	var a := 0
	var w := 0
	for k in runs:
		var r: Array = _run(catalog, "BR%d" % k, bag, rigor, relic)
		a += r[0]
		w += r[1]
	return {"ante": snappedf(float(a) / runs, 0.01), "wins": w, "runs": runs}


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var mode: String = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "relics"
	var runs: int = int(OS.get_environment("RUNS")) if OS.get_environment("RUNS") != "" else 8
	var out := {}
	if mode == "relics":
		out["_base"] = _measure(catalog, runs, "draft", 1, "")
		print("RUNS _base %s" % out["_base"])
		for id in OS.get_environment("ITEMS").split(","):
			if id == "":
				continue
			out[id] = _measure(catalog, runs, "draft", 1, id)
			print("RUNS %s %s" % [id, out[id]])
	elif mode == "bags":
		var only: String = OS.get_environment("ITEMS")
		for b in catalog["bags"]:
			if only != "" and b["id"] != "draft" and not only.split(",").has(b["id"]):
				continue
			out[b["id"]] = _measure(catalog, runs, b["id"], 1, "")
			print("RUNS %s %s" % [b["id"], out[b["id"]]])
	elif mode == "trials":
		out["_base"] = _measure(catalog, runs, "draft", 1, "")
		var only: String = OS.get_environment("ITEMS")
		for c in catalog["challenges"]:
			if only != "" and not only.split(",").has(c["id"]):
				continue
			out[c["id"]] = _measure(catalog, runs, "draft", 1, "trial:" + c["id"])
			print("RUNS %s %s" % [c["id"], out[c["id"]]])
	elif mode == "rigor":
		for lv in range(1, 9):
			out["r%d" % lv] = _measure(catalog, runs, "draft", lv, "")
			print("RUNS r%d %s" % [lv, out["r%d" % lv]])
	var name: String = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "balance_runs_%s.json" % mode
	var f := FileAccess.open("user://" + name, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("DONE ", out.size())
	quit()
