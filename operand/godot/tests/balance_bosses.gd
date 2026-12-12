extends SceneTree
## Balance measurement for Bosses (docs/06-balance.md): on the same seeds the smart bot plays the
## Boss Challenge at Ante 3 (Showdown Bosses at Ante 8) with the Boss ability on and off, every
## Play used. Writes user://balance_bosses.json: id → {"keep": score with / score without,
## "difficulty": catalog rating}. A Boss that keeps less of the score is harder.
const SEEDS := 10


func _play(catalog: Dictionary, seed: String, boss_id: String, off: bool) -> Array:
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
	x.money = 20
	for p in catalog["patterns"]:
		x.levels["pattern:" + p["id"]] = 3      # a mid-run state: Hands upgraded a few times
	for f in catalog["forms"]:
		x.levels["form:" + f["id"]] = 2
	x.start_blind()
	if off:
		# Same grid, no Boss rule: undo its set-up (bans, Plays, Rewrites, digits) too.
		x.boss = null
		x.rules["banned_ops"] = x.params.get("banned_ops", []).duplicate()
		x.rules["digits"] = x.allowed_digits.duplicate()
		x.plays_left = x.params["plays"]
		x.rewrites_left = x.params["rewrites"]
		x.boss_state = {}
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
	return [x.score, x.money]


func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var out := {}
	var only: String = OS.get_environment("BOSSES")
	for b in catalog["bosses"]:
		if only != "" and not only.split(",").has(b["id"]):
			continue
		var w := 0
		var o := 0
		var lost := 0
		for k in SEEDS:
			var on: Array = _play(catalog, "BB%d" % k, b["id"], false)
			var of: Array = _play(catalog, "BB%d" % k, b["id"], true)
			w += on[0]
			o += of[0]
			lost += of[1] - on[1]
		var keep: float = float(w) / maxf(1.0, float(o))
		var req: float = float(b.get("mult", 2)) / 2.0      # requirement compared with a usual Boss (×2)
		out[b["id"]] = {"keep": snappedf(keep, 0.001), "req": req, "dollars_lost": snappedf(float(lost) / SEEDS, 0.01), "effective": snappedf(req / maxf(keep, 0.01) + 0.02 * float(lost) / SEEDS, 0.01), "difficulty": int(b.get("difficulty", 1))}
		print("BOSS %s %s" % [b["id"], out[b["id"]]])
	var f := FileAccess.open("user://" + (OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "balance_bosses.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(out, " "))
	f.close()
	print("DONE ", out.size())
	quit()
