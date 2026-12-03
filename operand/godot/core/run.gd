## One run: Antes, blinds, rounds, cash out and shop (docs/02-design.md §3, §6, §9).
## Pure logic; the UI calls these methods and redraws from the state. Every method that
## can fail returns {"ok": false, "error": "..."} and leaves the state unchanged.
## Phases: blind_select → round → cash_out → shop → blind_select … → won / lost.
extends RefCounted

const Rng = preload("res://core/rng.gd")
const Grid = preload("res://core/grid.gd")
const Scoring = preload("res://core/scoring.gd")
const Registry = preload("res://content/registry.gd")

const REQUIREMENTS := [300, 700, 1600, 4000, 9000, 18000, 32000, 50000]
const WIN_ANTE := 8
const BLIND_KINDS := ["small", "big", "boss"]
const BLIND_MULT := [1.0, 1.5]
const BLIND_REWARD := [3, 4, 5]
const SHOWDOWN_REWARD := 8
const MAX_DISCARD := 5
const RARITY_WEIGHT := {"common": 70, "uncommon": 25, "rare": 5}
const SHOP_WEIGHT := {"modifier": 20, "celestial": 4}

var catalog: Dictionary
var rng
var scoring
var seed_text := ""
var bag_id := "draft"
var bag                         # Effect
var phase := "blind_select"
var ante := 1
var blind := 0                  # 0 small, 1 big, 2 boss
var money := 4
var params := {
	"hand_size": 8, "plays": 4, "discards": 3, "mod_slots": 5, "consumable_slots": 2,
	"interest_cap": 25, "interest_per": 1, "no_interest": false, "money_per_play": 1,
	"money_per_discard": 0, "reroll_base": 5, "req_mult": 1.0, "banned_ops": [],
}
var levels := {}                # "pattern:<id>" / "form:<id>" → level (default 1)
var tiles := {}                 # uid → tile Dictionary {uid, value, coating?, finish?, mark?}
var next_uid := 0
var modifiers: Array = []       # Effect objects, left to right
var consumables: Array = []     # [{"id", "kind"}]
var boss_used := {}
var boss_id := ""
var boss                        # Effect for this Ante's Boss
var stats := {"lines": 0, "best_line": 0, "rounds": 0, "tiles_played": 0, "tiles_discarded": 0,
	"purchased": 0, "rerolls": 0, "defeated_by": ""}   # plus "played_<pattern>" counts
var won := false

# Round state
var grid
var draw_pile: Array = []
var hand: Array = []            # uids
var plays_left := 0
var discards_left := 0
var score := 0
var requirement := 0
var rules := {}
var round_patterns: Array = []
var completion_paid := false
var last_cash_out := {}

# Shop state
var shop := {"items": [], "reroll_cost": 5, "rerolls": 0}


static func new_run(cat: Dictionary, seed: String, bag_key := "draft"):
	var r = load("res://core/run.gd").new()
	r.catalog = cat
	r.seed_text = seed
	r.rng = Rng.new(seed)
	r.scoring = Scoring.new(cat)
	r.bag_id = bag_key
	r.set_bag_digits([1, 2, 3, 4, 5, 6, 7, 8, 9], 4)
	r.bag = Registry.make("bags", r.entry("bags", bag_key))
	r.bag.on_run_start(r)
	r.choose_boss()
	return r


# ── Catalog helpers ─────────────────────────────────────────────────────────────

func entry(kind: String, id: String) -> Dictionary:
	for e in catalog[kind]:
		if e["id"] == id:
			return e
	return {"id": id, "name": id}


func set_bag_digits(digits: Array, copies: int) -> void:
	var ds := []
	for d in digits:
		for i in copies:
			ds.append(d)
	set_bag_list(ds)


func set_bag_list(digits: Array) -> void:
	tiles.clear()
	next_uid = 0
	for d in digits:
		add_tile({"value": d})


func add_tile(t: Dictionary) -> int:
	t["uid"] = next_uid
	tiles[next_uid] = t
	next_uid += 1
	return t["uid"]


func blind_kind() -> String:
	return BLIND_KINDS[blind]


func requirement_for(a: int, b: int) -> int:
	var base: float = REQUIREMENTS[a - 1] if a <= WIN_ANTE else REQUIREMENTS[-1] * pow(1.6, a - WIN_ANTE)
	var m: float = BLIND_MULT[b] if b < 2 else float(entry("bosses", boss_id).get("mult", 2))
	return int(round(base * m * params["req_mult"]))


func reward_for(b: int) -> int:
	if b == 2 and entry("bosses", boss_id).get("showdown", false):
		return SHOWDOWN_REWARD
	return BLIND_REWARD[b]


## Bosses whose minimum Ante is reached, least used first (reference rule). Every 8th Ante
## draws from showdown Bosses. Only implemented Bosses are offered, so every Boss shown works.
func choose_boss() -> void:
	var showdown := ante % WIN_ANTE == 0
	var pool := []
	for b in catalog["bosses"]:
		if not Registry.is_implemented("bosses", b["id"]):
			continue
		if bool(b.get("showdown", false)) == showdown and int(b.get("min_ante", 1)) <= max(ante, 1):
			pool.append(b["id"])
	if pool.is_empty():  # no showdown Boss implemented yet: use the regular pool
		for b in catalog["bosses"]:
			if Registry.is_implemented("bosses", b["id"]) and not b.get("showdown", false) and int(b.get("min_ante", 1)) <= ante:
				pool.append(b["id"])
	var least := 1 << 30
	for id in pool:
		least = min(least, boss_used.get(id, 0))
	pool = pool.filter(func(id): return boss_used.get(id, 0) == least)
	pool.sort()
	boss_id = rng.pick("boss", pool)
	boss_used[boss_id] = boss_used.get(boss_id, 0) + 1
	boss = Registry.make("bosses", entry("bosses", boss_id))


# ── Round ───────────────────────────────────────────────────────────────────────

func start_blind() -> Dictionary:
	if phase != "blind_select":
		return _err("not choosing a blind")
	rules = params.duplicate(true)
	if blind == 2:
		boss.modify_rules(rules)
	grid = Grid.generate(rng, ante)
	draw_pile = tiles.keys()
	draw_pile.sort()
	rng.shuffle("draw", draw_pile)
	hand = []
	plays_left = rules["plays"]
	discards_left = rules["discards"]
	score = 0
	requirement = requirement_for(ante, blind)
	round_patterns = []
	completion_paid = false
	phase = "round"
	for m in modifiers:
		m.on_blind_start({"run": self})
	_draw()
	return {"ok": true}


func _draw() -> void:
	while hand.size() < rules["hand_size"] and not draw_pile.is_empty():
		hand.append(draw_pile.pop_back())


func active_boss():
	return boss if phase == "round" and blind == 2 else null


func held_tiles(exclude: Array) -> Array:
	var out := []
	for u in hand:
		if not exclude.has(u):
			out.append(tiles[u])
	return out


## Preview for the live readout: value, hit, Pattern, Form and base score of a placement.
func preview(line_idx: int, placement: Dictionary, ops: Array) -> Dictionary:
	var placed := _placed(placement)
	var r: Dictionary = grid.check(line_idx, placed, ops, false)
	if not r.has("tiles"):
		return r
	var ctx: Dictionary = scoring.make_ctx({"tiles": r["tiles"], "ops": ops}, _run_ctx(placement))
	r["pattern"] = ctx["pattern"]
	r["form"] = ctx["form"]
	r["banned"] = ops.any(func(o): return rules["banned_ops"].has(o))
	return r


## Levelled base Chips and Mult of a Pattern + Form, for the hand readout.
func base_for(pattern: String, form: String) -> Dictionary:
	var pl: int = levels.get("pattern:" + pattern, 1)
	var fl: int = levels.get("form:" + form, 1)
	var pb: Dictionary = scoring.levelled(scoring.hands.pattern_def(pattern), pl)
	var fb: Dictionary = scoring.levelled(scoring.hands.form_def(form), fl)
	return {"chips": pb["chips"] + fb["chips"], "mult": pb["mult"] + fb["mult"], "pattern_level": pl, "form_level": fl}


func _placed(placement: Dictionary) -> Dictionary:
	var placed := {}
	for c in placement:
		placed[c] = tiles[placement[c]]
	return placed


func _run_ctx(placement: Dictionary) -> Dictionary:
	return {"placed_from_hand": placement.size(), "round_patterns": round_patterns, "money": money}


## Submit a line. placement: Vector2i cell → tile uid (from hand). ops: one per gap.
## A full line that misses its target is a Miss: tile chips ×1, tiles discarded.
func play(line_idx: int, placement: Dictionary, ops: Array) -> Dictionary:
	if phase != "round" or plays_left <= 0:
		return _err("no Plays left")
	if line_idx < 0 or line_idx >= grid.lines.size():
		return _err("no such line")
	for c in placement:
		if not hand.has(placement[c]):
			return _err("tile not in hand")
	var placed := _placed(placement)
	var r: Dictionary = grid.check(line_idx, placed, ops, false)
	if not r.has("tiles"):
		return _err(r["error"])
	for o in ops:
		if rules["banned_ops"].has(o):
			return _err("%s is forbidden" % {"+": "+", "-": "−", "*": "×", "/": "÷"}[o])
	var run_ctx := _run_ctx(placement)
	var hit: bool = r["hit"]
	var out := {"ok": true, "hit": hit, "line": line_idx}
	if hit:
		var ctx: Dictionary = scoring.make_ctx({"tiles": r["tiles"], "ops": ops}, run_ctx)
		var err: String = active_boss().validate_line(ctx) if active_boss() else ""
		if err != "":
			return _err(err)
		var s: Dictionary = scoring.score_line({"tiles": r["tiles"], "ops": ops, "held": held_tiles(placement.values())},
			levels, modifiers, active_boss(), bag, run_ctx, rng)
		grid.commit(line_idx, placed)
		for u in placement.values():
			hand.erase(u)
		round_patterns.append(s["pattern"])
		out.merge(s)
		money += s["dollars"]
		if active_boss():
			_boss_after_play(active_boss().on_play(ctx), s["pattern"], out)
	else:
		var chips := 0
		for t in r["tiles"]:
			chips += int(t["value"])
		out.merge({"score": chips, "chips": chips, "mult": 1, "events": []})
		for u in placement.values():
			hand.erase(u)
	score += out["score"]
	stats["tiles_played"] = stats.get("tiles_played", 0) + placement.size()
	if hit:
		var pk: String = "played_" + out["pattern"]
		stats[pk] = stats.get(pk, 0) + 1
	plays_left -= 1
	stats["lines"] += 1
	stats["best_line"] = max(stats["best_line"], out["score"])
	if grid.is_complete() and not completion_paid:
		completion_paid = true
		money += 3
		plays_left += 1
		out["completion"] = true
	_draw()
	_check_round_end()
	out["phase"] = phase
	return out


func _boss_after_play(e: Dictionary, pattern: String, out: Dictionary) -> void:
	money += e.get("dollars", 0)
	for i in e.get("discard_random", 0):
		if hand.is_empty():
			break
		hand.erase(rng.pick("boss", hand))
	if e.get("level_down", false):
		var k := "pattern:" + pattern
		if levels.get(k, 1) > 1:
			levels[k] = levels.get(k, 1) - 1
			out["level_down"] = pattern


func discard(uids: Array) -> Dictionary:
	if phase != "round" or discards_left <= 0:
		return _err("no discards left")
	if uids.is_empty() or uids.size() > MAX_DISCARD:
		return _err("discard 1 to %d tiles" % MAX_DISCARD)
	for u in uids:
		if not hand.has(u):
			return _err("tile not in hand")
	for u in uids:
		hand.erase(u)
	discards_left -= 1
	stats["tiles_discarded"] = stats.get("tiles_discarded", 0) + uids.size()
	for m in modifiers:
		m.on_discard({"run": self, "tiles": uids})
	_draw()
	_check_round_end()
	return {"ok": true, "phase": phase}


## Can any open line still be filled from the hand?
func can_fill_a_line() -> bool:
	for i in grid.lines.size():
		if grid.is_open(i) and grid.lines[i]["cells"].size() - grid.locked_in(i).size() <= hand.size():
			return true
	return false


func _check_round_end() -> void:
	if score >= requirement:
		phase = "cash_out"
		stats["rounds"] += 1
		_compute_cash_out()
	elif plays_left <= 0 or (not can_fill_a_line() and (discards_left <= 0 or draw_pile.is_empty())):
		phase = "lost"
		stats["defeated_by"] = boss_id if blind == 2 else BLIND_KINDS[blind]


func _compute_cash_out() -> void:
	var rows := [{"label": "Blind reward", "dollars": reward_for(blind)}]
	if plays_left > 0 and rules["money_per_play"] > 0:
		rows.append({"label": "%d unused Plays" % plays_left, "dollars": plays_left * rules["money_per_play"]})
	if discards_left > 0 and rules["money_per_discard"] > 0:
		rows.append({"label": "%d unused discards" % discards_left, "dollars": discards_left * rules["money_per_discard"]})
	if not rules["no_interest"] and money >= 5:
		var interest: int = rules["interest_per"] * min(money / 5, rules["interest_cap"] / 5)
		rows.append({"label": "Interest", "dollars": interest})
	for m in modifiers:
		var d: int = m.on_round_end({"run": self}).get("dollars", 0)
		if d != 0:
			rows.append({"label": m.data.get("name", m.id), "dollars": d})
	var total := 0
	for r in rows:
		total += r["dollars"]
	last_cash_out = {"rows": rows, "total": total}


func cash_out() -> Dictionary:
	if phase != "cash_out":
		return _err("round not won")
	money += last_cash_out["total"]
	phase = "shop"
	shop["rerolls"] = 0
	shop["reroll_cost"] = params["reroll_base"]
	_fill_shop()
	return {"ok": true, "dollars": last_cash_out["total"]}


# ── Shop ────────────────────────────────────────────────────────────────────────

func _fill_shop() -> void:
	shop["items"] = []
	for i in 2:
		shop["items"].append(_roll_item())


func _roll_item() -> Dictionary:
	var owned: Array = modifiers.map(func(m): return m.id) + shop["items"].map(func(it): return it["id"])
	var mods: Array = catalog["modifiers"].filter(func(e): return Registry.is_implemented("modifiers", e["id"]) and not owned.has(e["id"]) and RARITY_WEIGHT.has(e["rarity"]))
	var total: int = SHOP_WEIGHT["modifier"] + SHOP_WEIGHT["celestial"]
	if not mods.is_empty() and rng.randi_in("shop", 1, total) <= SHOP_WEIGHT["modifier"]:
		var rar := _roll_rarity()
		var of_rarity: Array = mods.filter(func(e): return e["rarity"] == rar)
		var e: Dictionary = rng.pick("shop", of_rarity if not of_rarity.is_empty() else mods)
		return {"kind": "modifier", "id": e["id"], "cost": int(e["cost"]), "sold": false}
	var c: Dictionary = rng.pick("shop", catalog["celestials"])
	return {"kind": "celestial", "id": c["id"], "cost": 3, "sold": false}


func _roll_rarity() -> String:
	var roll: float = rng.randf_in("rarity")
	return "rare" if roll > 0.95 else ("uncommon" if roll > 0.7 else "common")


func buy(i: int) -> Dictionary:
	if phase != "shop" or i < 0 or i >= shop["items"].size():
		return _err("nothing to buy")
	var it: Dictionary = shop["items"][i]
	if it["sold"]:
		return _err("sold out")
	if money < it["cost"]:
		return _err("not enough money")
	if it["kind"] == "modifier":
		if modifiers.size() >= params["mod_slots"]:
			return _err("no free Modifier slot")
		modifiers.append(Registry.make("modifiers", entry("modifiers", it["id"])))
	else:
		if consumables.size() >= params["consumable_slots"]:
			return _err("no free consumable slot")
		consumables.append({"id": it["id"], "kind": it["kind"]})
	money -= it["cost"]
	it["sold"] = true
	stats["purchased"] = stats.get("purchased", 0) + 1
	return {"ok": true}


func sell_value(m) -> int:
	return max(1, int(m.data.get("cost", 2)) / 2)


func sell_modifier(i: int) -> Dictionary:
	if i < 0 or i >= modifiers.size():
		return _err("no such Modifier")
	var m = modifiers[i]
	money += sell_value(m) + int(m.on_sell({"run": self}).get("dollars", 0))
	modifiers.remove_at(i)
	return {"ok": true}


func move_modifier(from: int, to: int) -> void:
	if from >= 0 and from < modifiers.size() and to >= 0 and to < modifiers.size():
		var m = modifiers[from]
		modifiers.remove_at(from)
		modifiers.insert(to, m)


func reroll() -> Dictionary:
	if phase != "shop":
		return _err("not in the shop")
	if money < shop["reroll_cost"]:
		return _err("not enough money")
	money -= shop["reroll_cost"]
	shop["rerolls"] += 1
	stats["rerolls"] = stats.get("rerolls", 0) + 1
	shop["reroll_cost"] = params["reroll_base"] + shop["rerolls"]
	_fill_shop()
	for m in modifiers:
		m.on_reroll({"run": self})
	return {"ok": true}


## Planets level a Pattern, Moons level a Form. Usable any time outside scoring.
func use_consumable(i: int) -> Dictionary:
	if i < 0 or i >= consumables.size():
		return _err("no such item")
	var c: Dictionary = consumables[i]
	if c["kind"] != "celestial":
		return _err("not usable yet")
	var key := celestial_key(c["id"])
	levels[key] = levels.get(key, 1) + 1
	consumables.remove_at(i)
	return {"ok": true, "levelled": key}


## "planet_<pattern>" → "pattern:<pattern>", "moon_<form>" → "form:<form>".
static func celestial_key(id: String) -> String:
	return ("pattern:" + id.trim_prefix("planet_")) if id.begins_with("planet_") else ("form:" + id.trim_prefix("moon_"))


func leave_shop() -> Dictionary:
	if phase != "shop":
		return _err("not in the shop")
	blind += 1
	if blind > 2:
		blind = 0
		ante += 1
		if ante > WIN_ANTE and not won:
			won = true
			phase = "won"
			return {"ok": true, "won": true}
		choose_boss()
	phase = "blind_select"
	return {"ok": true}


## After a win: keep going in Endless mode.
func continue_endless() -> void:
	if phase == "won":
		choose_boss()
		phase = "blind_select"


func _err(msg: String) -> Dictionary:
	return {"ok": false, "error": msg}


# ── Save ────────────────────────────────────────────────────────────────────────

func to_dict() -> Dictionary:
	var d := {
		"version": 1, "seed": seed_text, "bag_id": bag_id, "phase": phase, "ante": ante, "blind": blind,
		"money": money, "params": params, "levels": levels, "tiles": tiles.values(), "next_uid": next_uid,
		"modifiers": modifiers.map(func(m): return {"id": m.id, "state": m.state}),
		"consumables": consumables, "boss_used": boss_used, "boss_id": boss_id, "stats": stats, "won": won,
		"rng": rng.save(), "shop": shop, "last_cash_out": last_cash_out,
	}
	if grid:
		d["round"] = {"grid": grid.to_dict(), "draw_pile": draw_pile, "hand": hand, "plays_left": plays_left,
			"discards_left": discards_left, "score": score, "requirement": requirement, "rules": rules,
			"round_patterns": round_patterns, "completion_paid": completion_paid}
	return d


static func from_dict(cat: Dictionary, d: Dictionary):
	var r = load("res://core/run.gd").new()
	r.catalog = cat
	r.scoring = Scoring.new(cat)
	r.seed_text = d["seed"]
	r.rng = Rng.load_from(d["rng"])
	r.bag_id = d["bag_id"]
	r.bag = Registry.make("bags", r.entry("bags", r.bag_id))
	r.phase = d["phase"]
	r.ante = int(d["ante"])
	r.blind = int(d["blind"])
	r.money = int(d["money"])
	r.params = _ints(d["params"])
	r.params["req_mult"] = float(r.params["req_mult"])
	r.levels = _ints(d["levels"])
	for t in d["tiles"]:
		var t2: Dictionary = _ints(t)
		r.tiles[t2["uid"]] = t2
	r.next_uid = int(d["next_uid"])
	for m in d["modifiers"]:
		var e = Registry.make("modifiers", r.entry("modifiers", m["id"]))
		e.state = m["state"]
		r.modifiers.append(e)
	r.consumables = d["consumables"]
	r.boss_used = _ints(d["boss_used"])
	r.boss_id = d["boss_id"]
	r.boss = Registry.make("bosses", r.entry("bosses", r.boss_id))
	r.stats = _ints(d["stats"])
	r.won = d["won"]
	r.shop = d["shop"]
	r.last_cash_out = d["last_cash_out"]
	if d.has("round"):
		var rd: Dictionary = d["round"]
		r.grid = Grid.from_dict(rd["grid"])
		for c in r.grid.tiles:
			r.grid.tiles[c] = _ints(r.grid.tiles[c])
		r.draw_pile = rd["draw_pile"].map(func(x): return int(x))
		r.hand = rd["hand"].map(func(x): return int(x))
		r.plays_left = int(rd["plays_left"])
		r.discards_left = int(rd["discards_left"])
		r.score = int(rd["score"])
		r.requirement = int(rd["requirement"])
		r.rules = _ints(rd["rules"])
		r.rules["req_mult"] = float(r.rules["req_mult"])
		r.round_patterns = rd["round_patterns"]
		r.completion_paid = rd["completion_paid"]
	return r


## JSON turns every number into a float; restore whole numbers as ints.
static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var v = d[k]
		out[k] = int(v) if v is float and v == floor(v) else v
	return out
