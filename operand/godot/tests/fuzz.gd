## Random play straight on the rules, with every Trial, Rule Variant, Boss, Relic, Tool and Anomaly:
##   godot --headless --path . --script res://tests/fuzz.gd -- <seed> <seconds>
## Faults: a refused action that changed the run, a run that saves and loads differently, a phase
## that cannot go on. (Script errors show in the log.) Exit code 1 when there are any.
extends SceneTree

const Run = preload("res://core/run.gd")
const Registry = preload("res://content/registry.gd")
const Tools = preload("res://core/tools.gd")
const Anomalies = preload("res://core/anomalies.gd")
const Trials = preload("res://content/trials.gd")

var cat: Dictionary
var r := RandomNumberGenerator.new()
var faults := {}
var log_: Array = []
var counts := {}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	r.seed = int(args[0]) if args.size() > 0 else 1
	var until := Time.get_ticks_msec() + 1000 * (int(args[1]) if args.size() > 1 else 45)
	cat = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var runs := 0
	while Time.get_ticks_msec() < until:
		runs += 1
		play(runs, until)
	print("FUZZ seed %d: %d runs, actions %s" % [r.seed, runs, counts])
	for f in faults:
		print("FAULT ×%d %s" % [faults[f][0], f], "\n   first: ", faults[f][1])
	quit(1 if not faults.is_empty() else 0)


func fault(what: String) -> void:
	if not faults.has(what):
		faults[what] = [0, str(log_.slice(-6))]
	faults[what][0] += 1


func pick(a: Array):
	return a[r.randi() % a.size()]


func state(x) -> String:
	var d: Dictionary = x.to_dict()
	d.erase("rng")
	return JSON.stringify(d)


func play(n: int, until: int) -> void:
	var x
	var name: String
	if r.randf() < 0.4:
		name = pick(Trials.READY.keys())
		x = Run.new_run(cat, "FZ%d_%d" % [r.randi() % 100000, n])
		x.apply_trial(name)
	else:
		name = pick(cat["bags"])["id"]
		x = Run.new_run(cat, "FZ%d_%d" % [r.randi() % 100000, n], name, 1 + r.randi() % 8)
	log_ = [name]
	x.money += r.randi() % 60
	for k in r.randi() % 6:
		var m = Registry.make("modifiers", pick(cat["modifiers"]))
		x.modifiers.append(m)
		log_.append(m.id)
	for k in 120:
		if Time.get_ticks_msec() > until or x.phase == "lost":
			return
		if x.phase == "won":
			x.continue_endless()
		step(x)
		if k % 12 == 0:
			roundtrip(x)


func act(x, name: String, f: Callable) -> Dictionary:
	counts[name] = counts.get(name, 0) + 1
	log_.append("%s/%s" % [name, x.boss_id if x.blind == 2 else x.phase])
	var before := state(x) if name != "submit" else ""
	var t0 := Time.get_ticks_msec()
	var res = f.call()
	_slow(x, name, t0)
	if not res is Dictionary:
		fault("%s: script error" % name)
		return {}
	if not res.get("ok", false) and before != "" and state(x) != before:
		fault("%s refused (%s) but the run changed" % [name, res.get("error", "")])
	return res


## Anything that would freeze the screen: more than a second here is several on a phone.
func _slow(x, name: String, since: int) -> void:
	var ms := Time.get_ticks_msec() - since
	if ms > 1000:
		fault("%s took over a second (brackets %d, Relics %s, boss %s)" % [name, x.check_opts().get("brackets", 0), x.modifiers.map(func(m): return m.id) if name in ["submit", "preview"] else "", x.boss_id if x.blind == 2 else "-"])
		print("%s %d ms" % [name, ms])


func roundtrip(x) -> void:
	var a := JSON.stringify(x.to_dict())
	var y = Run.from_dict(cat, JSON.parse_string(a))
	var da = JSON.parse_string(a)
	var db = JSON.parse_string(JSON.stringify(y.to_dict()))
	for k in da:
		if k != "rng" and da[k] != db.get(k):
			fault("save: %s differs after loading" % k)


func use_any(x) -> void:
	if x.consumables.is_empty():
		return
	var i: int = r.randi() % x.consumables.size()
	var id: String = x.consumables[i]["id"]
	var sp: Array = Tools.spec(id)
	var t: Array = []
	if x.grid != null:
		var pool: Array = range(x.grid.lines.size()) if sp[0] == "lines" else x.grid.visible_cells()
		pool = pool.filter(func(c): return Tools.valid_target(x, id, c))
		for k in sp[2]:
			if not pool.is_empty():
				var c = pick(pool)
				pool.erase(c)
				t.append(c)
	act(x, "use " + str(x.consumables[i]["kind"]), func(): return x.use_consumable(i, t))


func common(x) -> void:
	match r.randi() % 5:
		0:
			if not x.modifiers.is_empty():
				var i: int = r.randi() % x.modifiers.size()
				act(x, "sell", func(): return x.sell_modifier(i))
		1:
			if x.modifiers.size() > 1:
				x.move_modifier(r.randi() % x.modifiers.size(), r.randi() % x.modifiers.size())
		2:
			var ids: Array = Tools.SPEC.keys() + Anomalies.SPEC.keys()
			var id: String = pick(ids)
			if x.cons_room():
				x.consumables.append({"id": id, "kind": "anomaly" if Anomalies.is_ready(id) else "tool"})
			use_any(x)
		_:
			use_any(x)


func step(x) -> void:
	if not x.pack_open.is_empty():
		if r.randf() < 0.2:
			act(x, "skip pack", func(): return x.skip_pack())
		else:
			var j: int = r.randi() % x.pack_open["choices"].size()
			act(x, "pick", func(): return x.pick_from_pack(j))
		return
	if r.randf() < 0.25:
		common(x)
		return
	match x.phase:
		"blind_select":
			if r.randf() < 0.15:
				act(x, "skip", func(): return x.skip_blind())
			elif r.randf() < 0.1:
				act(x, "reroll boss", func(): return x.reroll_boss())
			else:
				if r.randf() < 0.5:
					x.boss_id = pick(cat["bosses"])["id"]
					if x._boss_possible(x.boss_id):
						x.boss = Registry.make("bosses", x.entry("bosses", x.boss_id))
					else:
						x.choose_boss()
				act(x, "start", func(): return x.start_blind())
				if x.phase == "round" and x.open_lines().is_empty():
					fault("a Challenge started with no lines")
		"round": in_round(x)
		"cash_out":
			act(x, "cash out", func(): return x.cash_out())
		"shop":
			var n: int = x.shop["items"].size()
			match r.randi() % 8:
				0, 1:
					if n > 0:
						var i: int = r.randi() % n
						var no: String = x.buy_blocker(i)
						var res := act(x, "buy", func(): return x.buy(i))
						if (no == "") != res.get("ok", false):
							fault("the Buy button and buying disagree (%s / %s)" % [no, res.get("error", "")])
				2:
					if n > 0:
						var i2: int = r.randi() % n
						act(x, "buy and use", func(): return x.buy_and_use(i2))
				3:
					if not x.shop["packs"].is_empty():
						var i3: int = r.randi() % x.shop["packs"].size()
						act(x, "open pack", func(): return x.open_pack(i3))
				4: act(x, "theorem", func(): return x.redeem_theorem(r.randi() % 2))
				5: act(x, "reroll", func(): return x.reroll())
				_: act(x, "leave", func(): return x.leave_shop())


func in_round(x) -> void:
	var open: Array = x.open_lines()
	if open.is_empty():
		fault("a Challenge goes on with no open lines")
		x.phase = "lost"
		return
	var li: int = pick(open)
	if r.randf() < 0.15:
		act(x, "rewrite", func(): return x.rewrite(li))
		return
	var before: Dictionary = x.entries.duplicate()
	var t2 := Time.get_ticks_msec()
	x.stuck_lines()
	_slow(x, "stuck lines", t2)
	var cands: Array = x.grid.line_candidates(li)
	var cells: Array = x.grid.lines[li]["cells"]
	if cands.is_empty():
		return
	var t: Array = pick(cands)[0]
	for c in cells:
		x.clear_digit(c)
	for j in cells.size():
		if not x.is_locked(cells[j]):
			x.set_digit(cells[j], t[j])
	if r.randf() < 0.2:
		return                       # left written
	var t1 := Time.get_ticks_msec()
	var pv: Dictionary = x.preview(li)
	_slow(x, "preview", t1)
	var can: bool = pv.get("hit", false) and pv.get("ok", false) and pv.get("boss_error", "") == ""
	var res := act(x, "submit", func(): return x.submit(li))
	if can != res.get("ok", false):
		fault("the Submit button and submitting disagree (%s, %s)" % [can, res.get("error", "")])
	if res.get("ok", false) and int(pv["estimate"]) < 0:
		fault("a negative score")
	if r.randf() < 0.45 and x.phase == "round":
		x.score = x.requirement - 1       # reach further Challenges
	if x.phase == "round" and x.plays_left > 0 and x.rewrites_left <= 0 and not x._any_line_playable():
		fault("a Challenge goes on although nothing can be played")
