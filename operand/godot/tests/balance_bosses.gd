extends SceneTree
## Balance measurement for Bosses (docs/06-balance.md): on the same seeds the smart bot plays the
## Boss Challenge at Ante 3 (Showdown Bosses at Ante 8) with the Boss ability on and off, every
## Play used. Writes user://balance_bosses.json: id → {"keep": score with / score without,
## "difficulty": catalog rating}. A Boss that keeps less of the score is harder.
const SEEDS := 4


func _play(catalog: Dictionary, seed: String, boss_id: String, off: bool) -> int:
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var Registry = load("res://content/registry.gd")
	var x = Run.new_run(catalog, seed)
	x.ante = 8 if x.entry("bosses", boss_id).get("showdown", false) else 3
	x.boss_id = boss_id
	x.boss = Registry.make("bosses", x.entry("bosses", boss_id))
	x.blind = 2
	for id in ["unit", "factor", "identity"]:
		x.modifiers.append(Registry.make("modifiers", x.entry("modifiers", id)))
	x.start_blind()
	if off:
		x.boss_off = true
	x.requirement = 1 << 40
	var guard := 0
	while x.phase == "round" and x.plays_left > 0 and not x.open_lines().is_empty() and guard < 40:
		guard += 1
		if not SB._best_play(x):
			if x.rewrites_left > 0:
				x.rewrite(x.open_lines()[0])
			else:
				break
		if x.active_boss() and x.active_boss().id == "sacrifice" and x.modifiers.size() == 3 and not off:
			x.sell_modifier(2)     # what a player does against The Sacrifice
	return x.score


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var out := {}
	for b in catalog["bosses"]:
		var w := 0
		var o := 0
		for k in SEEDS:
			w += _play(catalog, "BB%d" % k, b["id"], false)
			o += _play(catalog, "BB%d" % k, b["id"], true)
		out[b["id"]] = {"keep": snappedf(float(w) / maxf(1.0, float(o)), 0.001), "difficulty": int(b.get("difficulty", 1))}
		print("BOSS %s %s" % [b["id"], out[b["id"]]])
	var f := FileAccess.open("user://balance_bosses.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("DONE ", out.size())
	quit()
