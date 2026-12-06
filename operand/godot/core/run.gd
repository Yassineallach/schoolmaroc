## One run: Antes, Challenges, rounds, cash out and shop (docs/02-design.md §3, §6, §9).
## Pure logic; the UI calls these methods and redraws from the state. Every method that
## can fail returns {"ok": false, "error": "..."} and leaves the state unchanged.
## Phases: blind_select → round → cash_out → shop → blind_select … → won / lost.
## There are no cards: the player writes digits straight into grid cells (set_digit),
## and submits a line when some choice of operators makes it hit its target. Operators are
## never picked by the player: best_ops() tries every combination and keeps the best scorer.
## A Rewrite gives an unplayed line a new target. "blind" is the internal name of a Challenge.
extends RefCounted

const Rng = preload("res://core/rng.gd")
const Grid = preload("res://core/grid.gd")
const Expr = preload("res://core/expr.gd")
const Scoring = preload("res://core/scoring.gd")
const Registry = preload("res://content/registry.gd")
const Trials = preload("res://content/trials.gd")

const REQUIREMENTS := [600, 3000, 7000, 12000, 18000, 25000, 34000, 45000]
const WIN_ANTE := 8
const BLIND_KINDS := ["small", "big", "boss"]
const BLIND_MULT := [1.0, 1.5]
const BLIND_REWARD := [3, 4, 5]
const SHOWDOWN_REWARD := 8
const ALL_DIGITS := [1, 2, 3, 4, 5, 6, 7, 8, 9]
const OPS := ["+", "-", "*", "/"]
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
	"plays": 4, "rewrites": 3, "mod_slots": 5, "consumable_slots": 2,
	"interest_cap": 25, "interest_per": 1, "no_interest": false, "money_per_play": 1,
	"money_per_rewrite": 0, "reroll_base": 5, "req_mult": 1.0, "banned_ops": [],

}
var allowed_digits: Array = ALL_DIGITS.duplicate()   # set by the Rule Variant
var levels := {}                # "pattern:<id>" / "form:<id>" → level (default 1)
var modifiers: Array = []       # Effect objects, left to right
var consumables: Array = []     # [{"id", "kind"}]
var boss_used := {}
var boss_id := ""
var boss                        # Effect for this Ante's Boss
var stats := {"lines": 0, "best_line": 0, "rounds": 0, "digits_entered": 0, "rewrites_used": 0,
	"purchased": 0, "rerolls": 0, "defeated_by": ""}   # plus "played_<pattern>" counts
var won := false
var trial_id := ""              # a Trial (fixed-rule run), or "" for a normal run
var trial_state := {}           # "hidden": lines whose target stays hidden; "burned": digits spent this Challenge

# Round state
var grid
var entries := {}               # Vector2i → digit written in an unlocked cell (not yet submitted)
var _best_cache := {}           # best_ops() results, keyed by everything that changes them
var plays_left := 0
var grid_ante := 0              # the Ante the grid was made for: one grid serves all three Challenges
var rewrites_left := 0
var score := 0
var requirement := 0
var rules := {}
var round_patterns: Array = []
var completion_paid := false
var start_rewritten: Array = []  # lines rewritten for free when this Challenge started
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
	r.bag = Registry.make("bags", r.entry("bags", bag_key))
	r.bag.on_run_start(r)
	r.choose_boss()
	return r


## Turns a fresh run into a Trial (content/trials.gd). Only ready Trials can be applied.
func apply_trial(id: String) -> Dictionary:
	if not Trials.is_ready(id):
		return _err("this Trial is not ready yet")
	trial_id = id
	var sp := Trials.spec(id)
	for k in sp.get("params", {}):
		params[k] = sp["params"][k]
	money = int(sp.get("money", money))
	if sp.has("ante"):
		ante = int(sp["ante"])
	boss_used = {}
	choose_boss()   # again, so the Boss fits the starting Ante and the Trial's bans
	return {"ok": true}


func trial_rule(key: String, default = null):
	return Trials.spec(trial_id).get(key, default) if trial_id != "" else default


## Blindfold Trial: a hidden line's target shows once every cell of it holds a digit.
func target_hidden(li: int) -> bool:
	if not trial_state.get("hidden", []).has(li) or grid == null or not grid.is_open(li):
		return false
	for c in grid.lines[li]["cells"]:
		if digit_at(c) < 0:
			return true
	return false


## A Relic marked Constant cannot be sold or destroyed.
static func is_constant(m) -> bool:
	return bool(m.state.get("constant", false))


# ── Catalog helpers ─────────────────────────────────────────────────────────────

func entry(kind: String, id: String) -> Dictionary:
	for e in catalog[kind]:
		if e["id"] == id:
			return e
	return {"id": id, "name": id}


func blind_kind() -> String:
	return BLIND_KINDS[blind]


func requirement_for(a: int, b: int) -> int:
	var base: float = REQUIREMENTS[a - 1] if a <= WIN_ANTE else REQUIREMENTS[-1] * pow(1.6, a - WIN_ANTE)
	var m: float = BLIND_MULT[b] if b < 2 else float(entry("bosses", boss_id).get("mult", 2))
	return int(round(base * m * params["req_mult"]))


func reward_for(b: int) -> int:
	if trial_rule("no_reward", []).has(b):
		return 0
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
	var banned: Array = trial_rule("banned_bosses", [])
	pool = pool.filter(func(id): return not banned.has(id))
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
		return _err("not choosing a Challenge")
	rules = params.duplicate(true)
	rules["digits"] = allowed_digits.duplicate()
	if blind == 2:
		boss.modify_rules(rules)
	bag.on_blind_start({"run": self, "rules": rules})
	if rules.get("ban_random_digit", false) and rules["digits"].size() > 3:
		rules["digits"].erase(rng.pick("boss", rules["digits"]))
	if grid == null or grid_ante != ante:
		grid = Grid.generate(rng, ante, rules["digits"], rules["banned_ops"])
		grid_ante = ante
		_trial_new_grid()
	if trial_rule("burn_scored_digits", false):
		trial_state["burned"] = []   # spent digits come back with each Challenge
	grid.digits = rules["digits"].duplicate()
	grid.banned_ops = rules["banned_ops"].duplicate()
	# This Challenge's rules (a Boss's banned digit or operator) can leave a clue impossible:
	# such clues are rewritten for free.
	var freed := []
	for li in open_lines():
		if not grid.line_playable(li):
			grid.rewrite_target(rng, li)
			freed.append(li)
	start_rewritten = freed
	entries = {}
	_best_cache = {}
	plays_left = rules["plays"]
	rewrites_left = rules["rewrites"]
	if trial_rule("rewrite_tax", 0) > 0:
		rewrites_left = maxi(0, rewrites_left - money / int(trial_rule("rewrite_tax")))
	score = 0
	requirement = requirement_for(ante, blind)
	round_patterns = []
	completion_paid = false
	phase = "round"
	for m in modifiers:
		m.on_blind_start({"run": self})
	return {"ok": true}


## Trial changes to a newly made grid (one per Ante).
func _trial_new_grid() -> void:
	trial_state["burned"] = []
	trial_state["hidden"] = []
	var n: int = trial_rule("hidden_targets", 0)
	if n > 0:
		for li in grid.lines.size():
			if rng.chance("trial", n):
				trial_state["hidden"].append(li)
	if trial_rule("echo_every_cell", false):
		for l in grid.lines:
			for c in l["cells"]:
				var sp: Dictionary = grid.specials.get(c, {}).duplicate()
				sp["mark"] = "echo_m"
				grid.specials[c] = sp


func active_boss():
	return boss if phase == "round" and blind == 2 else null


# ── Entering digits and operators ─────────────────────────────────────────────

func allowed_ops() -> Array:
	return OPS.filter(func(o): return not rules.get("banned_ops", []).has(o))


func is_locked(c: Vector2i) -> bool:
	return grid.tiles.has(c)


## Write a digit into an unlocked cell. Changing it later is free until the line is submitted.
func set_digit(c: Vector2i, d: int) -> Dictionary:
	if phase != "round":
		return _err("not in a round")
	if grid.is_block(c):
		return _err("not a cell")
	if is_locked(c):
		return _err("that digit is locked in")
	if not rules["digits"].has(d):
		if trial_state.get("burned", []).has(d):
			return _err("%d has already scored this Challenge" % d)
		return _err("%d is not allowed" % d)
	for li in grid.lines_at(c):
		for o in grid.lines[li]["cells"]:
			if o != c and digit_at(o) == d:
				return _err("%d is already in this line" % d)
	entries[c] = d
	return {"ok": true}


func clear_digit(c: Vector2i) -> Dictionary:
	if phase != "round" or not entries.has(c):
		return _err("nothing to clear")
	entries.erase(c)
	return {"ok": true}


## Operators of a line: the best combination found for its digits, or the first allowed
## operator in every gap when nothing hits (so a full miss still shows a value).
func ops_for(li: int) -> Array:
	var b := best_ops(li)
	if b["found"]:
		return b["ops"]
	var first: String = allowed_ops()[0] if not allowed_ops().is_empty() else "+"
	var out := []
	for i in grid.lines[li]["cells"].size() - 1:
		out.append(first)
	return out


## Automatic operator detection. The player only writes digits; like a poker hand being
## recognised from the chosen cards, the game tries every allowed operator sequence on the
## full line. Among those that hit the target (and pass the Boss rule) it keeps the one with
## the highest estimated score; ties go to the earlier sequence (+ before − before × before ÷).
## Returns {found, ops, score, ways (how many sequences hit), tried}.
func best_ops(li: int) -> Dictionary:
	var none := {"found": false, "ops": [], "score": 0, "ways": 0, "tried": 0}
	if phase != "round" or li < 0 or li >= grid.lines.size() or not grid.is_open(li):
		return none
	var cells: Array = grid.lines[li]["cells"]
	for c in cells:
		if digit_at(c) < 0:
			return none
	var key := "%d|%d|%s|%s|%s|%s|%d|%d" % [li, grid.lines[li]["target"], str(entries), str(levels),
		str(modifiers.map(func(m): return m.data["id"])), str(rules["banned_ops"]), money, round_patterns.size()]
	if _best_cache.has(key):
		return _best_cache[key]
	var placed := _placed(li)
	var held: Array = held_cells(li).map(_cell_tile)
	var run_ctx := _run_ctx(placed.size())
	var best := none.duplicate()
	for ops in Grid._op_seqs(cells.size() - 1):
		if ops.any(func(o): return rules["banned_ops"].has(o)):
			continue
		best["tried"] += 1
		var r: Dictionary = grid.check(li, placed, ops, false)
		if not r.get("hit", false):
			continue
		var line := {"tiles": r["tiles"], "ops": ops, "held": held}
		if active_boss() and active_boss().validate_line(scoring.make_ctx(line, run_ctx)) != "":
			continue
		best["ways"] += 1
		var est: Dictionary = scoring.score_line(line, levels, _modifier_copies(), active_boss(), bag, run_ctx, Rng.load_from(rng.save()))
		if not best["found"] or est["score"] > best["score"]:
			best["found"] = true
			best["ops"] = ops
			best["score"] = est["score"]
	_best_cache[key] = best
	return best


func _modifier_copies() -> Array:
	return modifiers.map(func(m):
		var c = Registry.make("modifiers", m.data)
		c.state = m.state.duplicate(true)
		return c)


## The digit shown in a cell: locked value, entered value, or -1 when empty.
func digit_at(c: Vector2i) -> int:
	if grid.tiles.has(c):
		return int(grid.tiles[c]["value"])
	return entries.get(c, -1)


## A tile Dictionary for an entered cell: the digit plus the cell's special properties.
func _cell_tile(c: Vector2i) -> Dictionary:
	var t := {"value": entries[c]}
	t.merge(grid.specials.get(c, {}))
	return t


## Entered (unlocked) cells of a line → tile Dictionaries.
func _placed(li: int) -> Dictionary:
	var placed := {}
	for c in grid.lines[li]["cells"]:
		if entries.has(c) and not grid.tiles.has(c):
			placed[c] = _cell_tile(c)
	return placed


## Pending digits: written but not yet submitted, outside the scored line, in reading order.
## They act as the "held" tiles of scoring: an Iron cell holding one gives ×1.5 Mult, and
## pending-digit effects of Relics read them.
func held_cells(li: int) -> Array:
	var out := []
	var cells: Array = grid.lines[li]["cells"]
	var keys: Array = entries.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c in keys:
		if not grid.tiles.has(c) and not cells.has(c):
			out.append(c)
	return out


func _run_ctx(entered: int) -> Dictionary:
	return {"entered": entered, "round_patterns": round_patterns, "money": money}


## Live readout for a line: value, hit, Pattern, Form, base and an estimated score.
## Never changes the run: Relics are scored on copies with a throwaway RNG.
func preview(li: int) -> Dictionary:
	if phase != "round" or li < 0 or li >= grid.lines.size():
		return {}
	var placed := _placed(li)
	var ops := ops_for(li)
	var r: Dictionary = grid.check(li, placed, ops, false)
	var cells: Array = grid.lines[li]["cells"]
	r["filled"] = cells.filter(func(c): return digit_at(c) >= 0).size()
	r["cells"] = cells.size()
	if not r.has("tiles"):
		return r
	var line := {"tiles": r["tiles"], "ops": ops, "held": held_cells(li).map(_cell_tile)}
	var ctx: Dictionary = scoring.make_ctx(line, _run_ctx(placed.size()))
	r["pattern"] = ctx["pattern"]
	r["form"] = ctx["form"]
	r["analysis"] = ctx["analysis"]
	r.merge(base_for(ctx["pattern"], ctx["form"]))
	r["banned"] = ops.any(func(o): return rules["banned_ops"].has(o))
	r["boss_error"] = active_boss().validate_line(ctx) if active_boss() else ""
	if r["ok"]:
		var est: Dictionary = scoring.score_line(line, levels, _modifier_copies(), active_boss(), bag, _run_ctx(placed.size()), Rng.load_from(rng.save()))
		r["estimate"] = est["score"]
		r["est_chips"] = est["chips"]
		r["est_mult"] = est["mult"]
	return r


## Cheap per-line state for the grid's live validation:
## "done", "empty", "partial" (some cells filled), "hit" (full and on target) or "miss".
func line_status(li: int) -> String:
	if not grid.is_open(li):
		return "done"
	var cells: Array = grid.lines[li]["cells"]
	var filled := cells.filter(func(c): return digit_at(c) >= 0).size()
	if filled < cells.size():
		return "empty" if filled == 0 else "partial"
	return "hit" if best_ops(li)["found"] else "miss"


## Levelled base Chips and Mult of a Pattern + Form, for the hand readout.
func base_for(pattern: String, form: String) -> Dictionary:
	var pl: int = levels.get("pattern:" + pattern, 1)
	var fl: int = levels.get("form:" + form, 1)
	var pb: Dictionary = scoring.levelled(scoring.hands.pattern_def(pattern), pl)
	var fb: Dictionary = scoring.levelled(scoring.hands.form_def(form), fl)
	return {"chips": pb["chips"] + fb["chips"], "mult": pb["mult"] + fb["mult"], "pattern_level": pl, "form_level": fl}


## Submit a full line. It must hit its target; its digits then lock into the grid.
func submit(li: int) -> Dictionary:
	if phase != "round" or plays_left <= 0:
		return _err("no Plays left")
	if li < 0 or li >= grid.lines.size():
		return _err("no such line")
	var placed := _placed(li)
	if not grid.is_open(li):
		return _err("line already played")
	var best := best_ops(li)
	if not best["found"]:
		var chk: Dictionary = grid.check(li, placed, ops_for(li), false)
		if not chk.has("tiles"):
			return _err(chk["error"])
		return _err("no operator combination reaches %d" % grid.lines[li]["target"])
	var ops: Array = best["ops"]
	var r: Dictionary = grid.check(li, placed, ops, false)
	var run_ctx := _run_ctx(placed.size())
	var held: Array = held_cells(li)
	var line := {"tiles": r["tiles"], "ops": ops, "held": held.map(_cell_tile)}
	var ctx: Dictionary = scoring.make_ctx(line, run_ctx)
	var err: String = active_boss().validate_line(ctx) if active_boss() else ""
	if err != "":
		return _err(err)
	var s: Dictionary = scoring.score_line(line, levels, modifiers, active_boss(), bag, run_ctx, rng)
	grid.commit(li, placed)
	for c in placed:
		entries.erase(c)
	_best_cache = {}
	round_patterns.append(s["pattern"])
	var out := {"ok": true, "hit": true, "line": li, "held_cells": held, "value": r["value"],
		"target": grid.lines[li]["target"], "numbers": ctx["analysis"]["numbers"], "ops": ops,
		"ways": best["ways"]}
	out.merge(s)
	var lv := base_for(s["pattern"], s["form"])
	out["pattern_level"] = lv["pattern_level"]
	out["form_level"] = lv["form_level"]
	out["breakdown"] = breakdown(s["events"])
	_shatter_crystal(li, out)
	if trial_rule("burn_scored_digits", false):
		var burned: Array = trial_state.get("burned", [])
		for t in r["tiles"]:
			var d := int(t["value"]) if t is Dictionary else int(t)
			if not burned.has(d):
				burned.append(d)
			rules["digits"].erase(d)
		trial_state["burned"] = burned
		grid.digits = rules["digits"].duplicate()
		_best_cache = {}
	money += s["dollars"]
	if active_boss():
		_boss_after_play(active_boss().on_play(ctx), s["pattern"], out)
	score += out["score"]
	stats["digits_entered"] = stats.get("digits_entered", 0) + placed.size()
	var pk: String = "played_" + out["pattern"]
	stats[pk] = stats.get(pk, 0) + 1
	var fp: Array = stats.get("forms_played", [])
	if not fp.has(out["form"]):
		fp.append(out["form"])
	stats["forms_played"] = fp
	plays_left -= 1
	stats["lines"] += 1
	stats["best_line"] = max(stats["best_line"], out["score"])
	_check_round_end()
	out["phase"] = phase
	return out


## Groups a line's scoring events for display: Chips from the digits themselves, each Relic
## that triggered, and other bonuses (special cells, finishes, pending digits, Boss, Rule Variant).
## Each row: {label, chips, mult, x_mult, dollars, triggers} or, for Boss and Rule rows,
## {label, chips_from, chips_to, mult_from, mult_to}.
func breakdown(events: Array) -> Dictionary:
	var digits := 0
	var relics: Array = []
	var bonuses: Array = []
	var rows := {}
	for e in events:
		var src: String = e.get("source", "")
		if src == "base":
			continue
		if src == "tile":
			digits += int(e.get("chips", 0))
			continue
		if e.has("chips_to"):
			var kind := "bosses" if src.begins_with("boss:") else "bags"
			bonuses.append({"label": entry(kind, src.split(":")[1]).get("name", src), "chips_from": e["chips_from"],
				"chips_to": e["chips_to"], "mult_from": e["mult_from"], "mult_to": e["mult_to"]})
			continue
		var key := src
		var label := ""
		var is_relic := false
		match src:
			"coating": label = "Special cells"
			"finish": label = "Cell finishes"
			"held": label = "Pending digits"
			_:
				key = src.split(":")[0]
				label = entry("modifiers", key).get("name", key)
				is_relic = true
		if not rows.has(key):
			rows[key] = {"label": label, "chips": 0, "mult": 0, "x_mult": 1.0, "dollars": 0, "triggers": 0}
			(relics if is_relic else bonuses).append(rows[key])
		var row: Dictionary = rows[key]
		row["chips"] += e.get("chips", 0)
		row["mult"] += e.get("mult", 0)
		row["x_mult"] *= float(e.get("x_mult", 1.0))
		row["dollars"] += e.get("dollars", 0)
		row["triggers"] += 1
	return {"digits": digits, "relics": relics, "bonuses": bonuses}


## Crystal coating: after its line scores, each Crystal cell has a 1 in 4 chance to shatter,
## losing the coating (the digit stays). out["shattered"] lists the cells; stats count them.
func _shatter_crystal(li: int, out: Dictionary) -> void:
	var shattered := []
	for c in grid.lines[li]["cells"]:
		var sp: Dictionary = grid.specials.get(c, {})
		if sp.get("coating", "") == "crystal_c" and rng.chance("crystal", 4):
			sp.erase("coating")
			if sp.is_empty():
				grid.specials.erase(c)
			shattered.append(c)
	if not shattered.is_empty():
		out["shattered"] = shattered
		stats["shattered"] = stats.get("shattered", 0) + shattered.size()


func _boss_after_play(e: Dictionary, pattern: String, out: Dictionary) -> void:
	money += e.get("dollars", 0)
	var rewritten := []
	for i in e.get("rewrite_random", 0):
		var open := open_lines().filter(func(x): return not rewritten.has(x))
		if open.is_empty():
			break
		var li: int = rng.pick("boss", open)
		grid.rewrite_target(rng, li)
		rewritten.append(li)
	if not rewritten.is_empty():
		out["rewritten"] = rewritten
	if e.get("level_down", false):
		var k := "pattern:" + pattern
		if levels.get(k, 1) > 1:
			levels[k] = levels.get(k, 1) - 1
			out["level_down"] = pattern


func open_lines() -> Array:
	var out := []
	for i in grid.lines.size():
		if grid.is_open(i):
			out.append(i)
	return out


## Spend a Rewrite: an unplayed line gets a new target (still reachable from locked digits).
func rewrite(li: int) -> Dictionary:
	if phase != "round" or rewrites_left <= 0:
		return _err("no Rewrites left")
	if li < 0 or li >= grid.lines.size() or not grid.is_open(li):
		return _err("choose an unplayed line")
	var before: int = grid.lines[li]["target"]
	grid.rewrite_target(rng, li)
	rewrites_left -= 1
	stats["rewrites_used"] = stats.get("rewrites_used", 0) + 1
	for m in modifiers:
		m.on_rewrite({"run": self, "line": li})
	_check_round_end()
	return {"ok": true, "from": before, "to": grid.lines[li]["target"], "phase": phase}


## A Challenge is won the moment the score reaches the requirement. It is lost when Plays run
## out, when the Ante's grid has no lines left, or when no open line can still be submitted and
## no Rewrites are left. Unplayed lines and locked digits carry over to the next Challenge.
func _check_round_end() -> void:
	if score >= requirement:
		phase = "cash_out"
		stats["rounds"] += 1
		if blind == 2 and ante == int(trial_rule("constant_after_ante", -1)):
			for m in modifiers:
				m.state["constant"] = true
			params["mod_slots"] = modifiers.size()
		_compute_cash_out()
	elif plays_left <= 0 or open_lines().is_empty() or (rewrites_left <= 0 and not _any_line_playable()):
		phase = "lost"
		stats["defeated_by"] = boss_id if blind == 2 else BLIND_KINDS[blind]


func _any_line_playable() -> bool:
	return open_lines().any(func(li): return line_submittable(li))


## True when some digits could still be submitted on an open line: they hit its target around the
## locked digits and, in a Boss round, pass the Boss rule.
func line_submittable(li: int) -> bool:
	if not grid.line_playable(li):
		return false
	if not active_boss() or grid.lines[li]["cells"].size() > 4:
		return true
	var cells: Array = grid.lines[li]["cells"]
	var run_ctx := _run_ctx(0)
	for t in grid.line_candidates(li):
		var tiles := []
		for j in cells.size():
			tiles.append(grid.tiles[cells[j]] if grid.tiles.has(cells[j]) else {"value": t[0][j]})
		for ops in Grid._op_seqs(cells.size() - 1):
			if ops.any(func(o): return rules["banned_ops"].has(o)):
				continue
			var ev: Dictionary = Expr.evaluate(t[0], ops)
			if not ev["ok"] or ev["value"] != grid.lines[li]["target"]:
				continue
			if active_boss().validate_line(scoring.make_ctx({"tiles": tiles, "ops": ops, "held": []}, run_ctx)) == "":
				return true
	return false


## True when no digits can hit an open line's target around the digits locked in so far
## (only a Rewrite can rescue it).
func line_stuck(li: int) -> bool:
	return phase == "round" and grid.is_open(li) and not grid.line_playable(li)

func _compute_cash_out() -> void:
	var rows := []
	if reward_for(blind) > 0:   # a Trial can take the reward away
		rows.append({"label": "Challenge reward", "dollars": reward_for(blind)})
	if plays_left > 0 and rules["money_per_play"] > 0:
		rows.append({"label": "%d unused Plays" % plays_left, "dollars": plays_left * rules["money_per_play"]})
	if rewrites_left > 0 and rules["money_per_rewrite"] > 0:
		rows.append({"label": "%d unused Rewrites" % rewrites_left, "dollars": rewrites_left * rules["money_per_rewrite"]})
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
	var banned: Array = trial_rule("banned_relics", [])
	var mods: Array = catalog["modifiers"].filter(func(e): return Registry.is_implemented("modifiers", e["id"]) and not owned.has(e["id"]) and RARITY_WEIGHT.has(e["rarity"]) and not banned.has(e["id"]))
	if trial_rule("no_shop_relics", false) or params["mod_slots"] <= 0:
		mods = []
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


## Why item i cannot be bought right now, or "" when it can (the shop greys its Buy button).
func buy_blocker(i: int) -> String:
	if phase != "shop" or i < 0 or i >= shop["items"].size():
		return "nothing to buy"
	var it: Dictionary = shop["items"][i]
	if it["sold"]:
		return "sold out"
	if money < it["cost"]:
		return "not enough money"
	if it["kind"] == "modifier" and modifiers.size() >= params["mod_slots"]:
		return "no free Modifier slot"
	if it["kind"] != "modifier" and consumables.size() >= params["consumable_slots"]:
		return "no free consumable slot"
	return ""


## Buy an Upgrade and use it at once. It never takes a slot, so it works with the slots full.
func buy_and_use(i: int) -> Dictionary:
	if phase != "shop" or i < 0 or i >= shop["items"].size():
		return _err("nothing to buy")
	var it: Dictionary = shop["items"][i]
	if it["kind"] != "celestial":
		return _err("only Upgrades can be used straight away")
	if it["sold"]:
		return _err("sold out")
	if money < it["cost"]:
		return _err("not enough money")
	money -= it["cost"]
	it["sold"] = true
	stats["purchased"] = stats.get("purchased", 0) + 1
	var key := celestial_key(it["id"])
	levels[key] = levels.get(key, 1) + 1
	return {"ok": true, "levelled": key}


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
		var bought = Registry.make("modifiers", entry("modifiers", it["id"]))
		if trial_rule("all_constant", false):
			bought.state["constant"] = true
		modifiers.append(bought)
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
	if is_constant(m):
		return _err("a Constant Relic cannot be sold")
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
		"version": 2, "seed": seed_text, "bag_id": bag_id, "phase": phase, "ante": ante, "blind": blind,
		"money": money, "params": params, "levels": levels, "allowed_digits": allowed_digits,
		"modifiers": modifiers.map(func(m): return {"id": m.id, "state": m.state}),
		"consumables": consumables, "boss_used": boss_used, "boss_id": boss_id, "stats": stats, "won": won,
		"rng": rng.save(), "shop": shop, "last_cash_out": last_cash_out,
		"trial_id": trial_id, "trial_state": trial_state,
	}
	if grid:
		var ent := []
		for c in entries:
			ent.append([c.x, c.y, entries[c]])
		d["round"] = {"grid": grid.to_dict(), "entries": ent, "plays_left": plays_left,
			"rewrites_left": rewrites_left, "score": score, "requirement": requirement, "rules": rules,
			"round_patterns": round_patterns, "completion_paid": completion_paid, "grid_ante": grid_ante}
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
	r.allowed_digits = d.get("allowed_digits", ALL_DIGITS).map(func(x): return int(x))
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
	r.trial_id = d.get("trial_id", "")
	r.trial_state = _deep_ints(d.get("trial_state", {}))
	r.shop = _deep_ints(d["shop"])
	r.last_cash_out = _deep_ints(d["last_cash_out"])
	if d.has("round"):
		var rd: Dictionary = d["round"]
		r.grid = Grid.from_dict(rd["grid"])
		for c in r.grid.tiles:
			r.grid.tiles[c] = _ints(r.grid.tiles[c])
		for e in rd["entries"]:
			r.entries[Vector2i(int(e[0]), int(e[1]))] = int(e[2])
		r.plays_left = int(rd["plays_left"])
		r.rewrites_left = int(rd["rewrites_left"])
		r.score = int(rd["score"])
		r.requirement = int(rd["requirement"])
		r.rules = _ints(rd["rules"])
		r.rules["req_mult"] = float(r.rules["req_mult"])
		r.rules["digits"] = rd["rules"]["digits"].map(func(x): return int(x))
		r.round_patterns = rd["round_patterns"]
		r.completion_paid = rd["completion_paid"]
		r.grid_ante = int(rd.get("grid_ante", r.ante))
	return r


## JSON turns every number into a float; restore whole numbers as ints.
## JSON turns every number into a float: whole numbers back to ints, through nested data.
static func _deep_ints(v):
	if v is float and v == floor(v):
		return int(v)
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _deep_ints(v[k])
		return out
	if v is Array:
		return v.map(func(x): return _deep_ints(x))
	return v


static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		var v = d[k]
		out[k] = int(v) if v is float and v == floor(v) else v
	return out
