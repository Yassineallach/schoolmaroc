extends SceneTree
## Balance measurement for Patterns and Forms (docs/06-balance.md): over many grids, for every
## line, which Patterns and Forms some correct fill of that line can score. A hand that is
## reachable less often should be worth more. Writes user://balance_hands.json:
##   id → {"reach": share of lines where it can be scored, "base": base Chips × Mult}
const SEEDS := 60


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var Grid = load("res://core/grid.gd")
	var reach := {}
	var lines := 0
	for k in SEEDS:
		var x = Run.new_run(catalog, "BH%d" % k)
		x.ante = 1 + k % 8
		x.start_blind()
		x.requirement = 1 << 40
		var g = x.grid
		for li in x.open_lines():
			var cells: Array = g.lines[li]["cells"]
			var seen := {}
			for fill in SB._fills(x, li):
				var saved: Dictionary = x.entries.duplicate()
				for j in cells.size():
					if not g.tiles.has(cells[j]):
						x.entries[cells[j]] = fill[j]
				var placed: Dictionary = x._placed(li)
				for ops in Grid._op_seqs(cells.size() - 1):
					var r: Dictionary = g.check(li, placed, ops, false, {})
					if not r.get("hit", false):
						continue
					var s: Dictionary = x.scoring.score_line({"tiles": r["tiles"], "ops": ops, "held": [], "extra": []}, {}, [], null, null, {})
					seen["p:" + str(s["pattern"])] = true
					seen["f:" + str(s["form"])] = true
				x.entries = saved
			lines += 1
			for key in seen:
				reach[key] = reach.get(key, 0) + 1
	var out := {}
	for p in catalog["patterns"]:
		out[p["id"]] = {"reach": snappedf(float(reach.get("p:" + p["id"], 0)) / lines, 0.001), "base": int(p["chips"]) * int(p["mult"])}
	for f in catalog["forms"]:
		out[f["id"]] = {"reach": snappedf(float(reach.get("f:" + f["id"], 0)) / lines, 0.001), "base": int(f["chips"]) + 10 * int(f["mult"])}
	for id in out:
		print("HAND %s %s" % [id, out[id]])
	var fh := FileAccess.open("user://balance_hands.json", FileAccess.WRITE)
	fh.store_string(JSON.stringify(out, " "))
	fh.close()
	print("DONE ", lines)
	quit()
