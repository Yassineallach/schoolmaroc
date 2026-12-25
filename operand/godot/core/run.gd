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
const Tools = preload("res://core/tools.gd")
const Lemmas = preload("res://core/lemmas.gd")
const Anomalies = preload("res://core/anomalies.gd")

const REQUIREMENTS := [300, 800, 1800, 3500, 6000, 9000, 12500, 17000]   # tuned: docs/06-balance.md
const WIN_ANTE := 8
const BLIND_KINDS := ["small", "big", "boss"]
const BLIND_MULT := [1.0, 1.5]
const BLIND_REWARD := [3, 4, 5]
const SHOWDOWN_REWARD := 8
const ALL_DIGITS := [1, 2, 3, 4, 5, 6, 7, 8, 9]
const OPS := ["+", "-", "*", "/"]
const RARITY_WEIGHT := {"common": 70, "uncommon": 25, "rare": 5}
## Finish surcharges and the chance a shop Relic has one (the reference's edition odds:
## Negative 0.3%, Polychrome 0.3%, Holographic 1.4%, Foil 2%).
const FINISH_COST := {"etched": 2, "prismatic": 3, "fractal": 5, "inverse": 5}
const MAX_RIGOR := 8
## Relics that use themselves up or work by being sold: never Constant or Transient.
const NO_STICKER := ["decay", "depreciation", "shrinking_bound", "fizz", "diminishing_returns", "half_life",
	"isotope", "invariant", "counterexample", "doubling", "approximation"]
const SHOP_WEIGHT := {"modifier": 20, "celestial": 4, "tool": 4, "anomaly": 2, "cell": 4}

var catalog: Dictionary
var rng
var scoring
var seed_text := ""
var seeded := false   # the player chose the seed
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
	# Changed by Theorems (docs/02-design.md §9):
	"shop_slots": 2, "price_mult": 1.0, "celestial_weight": 1, "extra_specials": 0,
	"boss_rerolls": 0, "parallax": false, "tool_weight": 1,
	"anomaly_weight": 0,   # Anomalies in the shop only with Anomalous Rules
	"finish_rate": 1,      # Refinement ×2, Fine Structure ×4 (shop Relic finishes)
	"cell_weight": 0,      # Tile Market: special cells in the shop
	"cell_extras": false,  # Coated Market: shop cells may also carry a finish and a mark
	"anomaly_in_toolkit": false,   # Anomaly Detector: 1 in 5 Toolkit Pack choices is an Anomaly
	"kept_upgrades_mult": false,   # Celestial Mechanics
	"brackets": 0,         # 1 one pair of parentheses (Brackets), 2 any (Nested Brackets)
	"near_tol": 0, "near_mult": 1.0,   # Estimation ±1 at ×0.75; Error Bound ±2, no penalty

}
var allowed_digits: Array = ALL_DIGITS.duplicate()   # set by the Rule Variant
var levels := {}                # "pattern:<id>" / "form:<id>" → level (default 1)
var modifiers: Array = []       # Effect objects, left to right
var consumables: Array = []     # [{"id", "kind"}]
var boss_used := {}
var boss_id := ""
var boss                        # Effect for this Ante's Boss
var chaos_id := ""              # Chaos Rules: the Boss rule riding on this Minor / Major Challenge
var chaos = null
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
## The revealed area (docs/02-design.md §4): AREA (8) open lines when a Challenge starts, at least
## AREA_NEW of them new; more grow whenever open lines fall below the Plays left.
const AREA := 8
const AREA_NEW := 2
var area_new: Array = []         # lines revealed at the start of this Challenge (for the UI)
var rewrites_this_round := 0
var boss_off := false           # Counterexample sold: this Challenge's Boss ability is off
var boss_state := {}            # this Challenge's Boss: hidden lines, pinned cell, switched-off Relic …
var start_rewritten: Array = []  # lines rewritten for free when this Challenge started
var last_cash_out := {}

# Shop state
var shop := {"items": [], "reroll_cost": 5, "rerolls": 0, "packs": [], "theorem": {}, "theorem_ante": 0}
var theorems: Array = []        # ids of redeemed Theorems, in order
var pack_open := {}             # a Pack being opened: {"id", "size", "choices", "taken", "picks_left"}
var boss_rerolls_used := 0      # this Ante
var last_consumable := {}       # the last Tool or Upgrade used (for Recall): {"id", "kind"}
var lemmas: Array = []          # held Lemmas: [{"id", "pattern"?}], oldest first
var blind_lemmas: Array = []    # this Ante's Lemmas for skipping the Minor and the Major Challenge
var cell_specials: Array = []  # special cells collected from Cell Packs: put on every new grid
var locked: Array = []          # ids still locked for this player (Unlocks); never offered
var req_table: Array = []       # balance measurements only: a requirement curve to try instead
var rigor := 1                  # difficulty level 1–8 (the reference's Stakes), cumulative
var next_line := {}             # one-shot rules for the next line submitted (Parenthesis, Rounding)
var skipped: Array = []         # Challenges (0 Minor, 1 Major) skipped this Ante
var lemma_events: Array = []    # what Lemmas just did, for the screen to show (drained by the UI)

## Theorems that work today (the shop offers only these; docs/03-catalog.md has the rest).
const THEOREMS_READY := ["refinement", "fine_structure", "anomaly_detector", "celestial_mechanics",
	"tile_market", "coated_market", "brackets", "nested_brackets", "estimation", "error_bound", "tool_supply", "tool_monopoly", "pigeonhole", "pigeonhole_2", "discount", "halving", "recursion_base",
	"recursive_step", "extra_memory", "induction_step", "strong_induction", "scrap_paper", "recycling",
	"star_catalog", "sky_survey", "interest_bound", "unbounded_growth", "empty_set", "power_set",
	"regression", "deep_regression", "counterproof", "reformulation", "working_memory",
	"extended_memory", "parallax"]
const THEOREM_COST := 10
const BOSS_REROLL_COST := 10
## Packs that work today, and their sizes: shown, picks, base price.
const PACKS_READY := {"orbit_p": 4, "toolkit_p": 4, "modifier_p": 2, "anomaly_p": 1, "tile_p": 4}      # kind → shop weight
const PACK_SIZES := {
	"orbit_p": {"normal": [3, 1, 4], "jumbo": [5, 1, 6], "mega": [5, 2, 8]},
	"toolkit_p": {"normal": [3, 1, 4], "jumbo": [5, 1, 6], "mega": [5, 2, 8]},
	"modifier_p": {"normal": [2, 1, 4], "jumbo": [4, 1, 6], "mega": [4, 2, 8]},
	"anomaly_p": {"normal": [2, 1, 4], "jumbo": [4, 1, 6], "mega": [4, 2, 8]},
	"tile_p": {"normal": [3, 1, 4], "jumbo": [5, 1, 6], "mega": [5, 2, 8]},
}
## Coatings a Cell Pack or Anomaly can give (Variable waits on wildcard digits).
const CELL_COATINGS := ["weighted", "charged", "iron_c", "crystal_c", "gilded", "probable", "zero", "variable_c"]
const CELL_MARKS := ["gold_m", "echo_m", "orbit_m", "insight_m"]
const PACK_SIZE_WEIGHT := {"normal": 8, "jumbo": 4, "mega": 1}


static func new_run(cat: Dictionary, seed: String, bag_key := "draft", rigor_level := 1):
	var r = load("res://core/run.gd").new()
	r.catalog = cat
	r.seed_text = seed
	r.rng = Rng.new(seed)
	r.scoring = Scoring.new(cat)
	r.bag_id = bag_key
	r.rigor = clampi(rigor_level, 1, MAX_RIGOR)
	if r.rigor >= 5:
		r.params["rewrites"] = maxi(0, r.params["rewrites"] - 1)   # Rigor: −1 Rewrite per round
	r.bag = Registry.make("bags", r.entry("bags", bag_key))
	r.bag.on_run_start(r)
	r.choose_boss()
	r.roll_chaos()
	r.roll_blind_lemmas()
	return r


## The two Lemmas on offer this Ante (one for skipping each of the Minor and Major Challenges).
func roll_blind_lemmas() -> void:
	blind_lemmas = [Lemmas.roll(self), Lemmas.roll(self)]


func can_skip() -> String:
	if phase != "blind_select":
		return "only while choosing a Challenge"
	if blind >= 2:
		return "a Boss cannot be skipped"
	if not pack_open.is_empty():
		return "finish the Pack first"
	return ""


## Skip the Minor or Major Challenge for its Lemma. The next Challenge comes up at once.
func skip_blind() -> Dictionary:
	var why := can_skip()
	if why != "":
		return _err(why)
	var l: Dictionary = blind_lemmas[blind] if blind < blind_lemmas.size() else Lemmas.roll(self)
	stats["skips"] = stats.get("skips", 0) + 1
	skipped.append(blind)
	blind += 1
	roll_chaos()
	for m in active_relics():
		m.on_skip({"run": self})
	var events: Array = Lemmas.add(self, l)
	events += Lemmas.fire(self, "select")
	lemma_events += events
	return {"ok": true, "lemma": l, "events": events}


## Chaos Rules: a random Boss rule (not this Ante's Boss) for the coming Minor or Major Challenge.
func roll_chaos() -> void:
	chaos_id = ""
	chaos = null
	if bag_id != "chaos" or blind >= 2:
		return
	var pool := []
	for b in catalog["bosses"]:
		if Registry.is_implemented("bosses", b["id"]) and not b.get("showdown", false) and int(b.get("min_ante", 1)) <= max(ante, 1) and b["id"] != boss_id and _boss_possible(b["id"]):
			pool.append(b["id"])
	if pool.is_empty():
		return
	pool.sort()
	chaos_id = rng.pick("chaos", pool)
	chaos = Registry.make("bosses", entry("bosses", chaos_id))


## Turns a fresh run into a Trial (content/trials.gd). Only ready Trials can be applied.
func apply_trial(id: String) -> Dictionary:
	if not Trials.is_ready(id):
		return _err("this Trial is not ready yet")
	trial_id = id
	var sp := Trials.spec(id)
	for k in sp.get("params", {}):
		params[k] = sp["params"][k]
	money = int(sp.get("money", money))
	for d in sp.get("banned_digits", []):
		allowed_digits.erase(d)
	for t in sp.get("theorems", []):
		theorems.append(t)
		_apply_theorem(t)
	for rl in sp.get("relics", []):
		var m = Registry.make("modifiers", entry("modifiers", rl["id"]))
		for k in rl:
			if k != "id":
				m.state[k] = rl[k]          # constant, finish, fixed …
		if trial_rule("all_constant", false):
			m.state["constant"] = true
		modifiers.append(m)
	for c in sp.get("consumables", []):
		consumables.append(c.duplicate())
	if sp.has("ante"):
		ante = int(sp["ante"])
	boss_used = {}
	choose_boss()   # again, so the Boss fits the starting Ante and the Trial's bans
	roll_blind_lemmas()
	return {"ok": true}


func trial_rule(key: String, default = null):
	return Trials.spec(trial_id).get(key, default) if trial_id != "" else default


## Blindfold Trial: a hidden line's target shows once every cell of it holds a digit.
func target_hidden(li: int) -> bool:
	if grid == null or not grid.is_open(li):
		return false
	if active_boss() and active_boss().id == "fog":
		# The Fog: hidden until a digit is written in the line.
		if not grid.lines[li]["cells"].any(func(c): return entries.has(c)):
			return true
	if not trial_state.get("hidden", []).has(li) and not boss_state.get("hidden", []).has(li):
		return false
	for c in grid.lines[li]["cells"]:
		if digit_at(c) < 0:
			return true
	return false


## A Relic marked Constant cannot be sold or destroyed.
static func is_constant(m) -> bool:
	return bool(m.state.get("constant", false))


## Inverse items take no slot (the reference's Negative edition: +1 slot).
func relic_count() -> int:
	return modifiers.filter(func(m): return m.state.get("finish", "") != "inverse").size()


func relic_room() -> bool:
	return relic_count() < mod_slots() and not trial_state.get("closed", false)


## Room for this shop Relic: an Inverse one takes no slot, so it fits even when they are full.
func relic_fits(it: Dictionary) -> bool:
	return relic_room() or (it.get("finish", "") == "inverse" and not trial_state.get("closed", false))


## A Relic just joined: the ones that act at once on the shop or the Boss.
func relic_added(m) -> void:
	_best_cache = {}
	match m.id:
		"entropy":
			if phase == "shop":
				shop["free_rerolls"] = int(shop.get("free_rerolls", 0)) + 1
		"stargazer":
			refresh_prices()
		"hilbert":
			if phase == "round" and not boss_off:
				disable_boss()


func _relic_removed(m) -> void:
	_best_cache = {}
	match m.id:
		"entropy":
			shop["free_rerolls"] = maxi(0, int(shop.get("free_rerolls", 0)) - 1)
		"stargazer":
			refresh_prices()


## Switches this Challenge's Boss off (Counterexample, Hilbert) and gives back what its rule took:
## operators, the banned digit, Plays and Rewrites, hidden targets, and any requirement above the
## usual Boss ×2.
func disable_boss() -> void:
	boss_off = true
	var undo: Dictionary = boss_state.get("undo", {})
	for o in undo.get("ops", []):
		rules["banned_ops"].erase(o)
	if undo.has("digit") and not rules["digits"].has(int(undo["digit"])) and not trial_state.get("burned", []).has(int(undo["digit"])):
		rules["digits"].append(int(undo["digit"]))
		rules["digits"].sort()
	rules["plays"] += int(undo.get("plays", 0))
	plays_left += int(undo.get("plays", 0))
	if not rules.get("no_rewrites", false):
		rules["rewrites"] += int(undo.get("rewrites", 0))
		rewrites_left += int(undo.get("rewrites", 0))
	for k in ["undo", "hidden", "pin", "off_relic", "face_down"]:
		boss_state.erase(k)
	grid.digits = rules["digits"].duplicate()
	grid.banned_ops = rules["banned_ops"].duplicate()
	_ease_requirement()
	_best_cache = {}


## Without its ability a Boss asks the usual ×2 (The Bound ×4 and The Infinity ×6 come down).
func _ease_requirement() -> void:
	var m: float = float(entry("bosses", boss_id).get("mult", 2))
	if blind == 2 and m > 2.0:
		requirement = int(round(requirement * 2.0 / m))


## Relic slots after Relics that change them (Draft Paper −1).
func mod_slots() -> int:
	var n: int = params["mod_slots"]
	for m in active_relics():
		n += m.slot_delta()
	return n


## Adjacency: locked digits of other lines touching the played line side-on (not crossing it).
func _adjacent_tiles(li: int) -> Array:
	if not has_relic("adjacency") or grid == null:
		return []
	var cells: Array = grid.lines[li]["cells"]
	var out := []
	var seen := {}
	for c in cells:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if cells.has(n) or seen.has(n) or not grid.tiles.has(n):
				continue
			seen[n] = true
			var t: Dictionary = {"value": int(grid.tiles[n]["value"])}
			t.merge(grid.specials.get(n, {}))
			out.append(t)
	return out


## Money spent and items bought, for unlocks (career totals).
func _spent(amount: int, kind := "") -> void:
	stats["dollars_spent"] = int(stats.get("dollars_spent", 0)) + maxi(amount, 0)
	if kind != "":
		var k: String = {"tool": "tools_bought", "celestial": "planets_bought", "cell": "cells_bought"}.get(kind, "")
		if k != "":
			stats[k] = int(stats.get(k, 0)) + 1
	stats["max_relics"] = maxi(int(stats.get("max_relics", 0)), modifiers.size())


## Item usage for the Stats screen's item stats (the reference's card stats): Tools,
## Anomalies and Upgrades used, Theorems redeemed, Relics held through a won Challenge.
func note_use(id: String) -> void:
	var used: Dictionary = stats.get("used", {})
	used[id] = int(used.get(id, 0)) + 1
	stats["used"] = used


## Upgrades used: a counter and the set of Planets (Astrolabe, Survey).
func _note_upgrade(id: String) -> void:
	note_use(id)
	var used: Array = stats.get("upgrades_used", [])
	if not used.has(id):
		used.append(id)
	stats["upgrades_used"] = used
	if id.begins_with("planet_"):
		stats["planets_used"] = stats.get("planets_used", 0) + 1
		var seen: Array = stats.get("planets_seen", [])
		if not seen.has(id):
			seen.append(id)
		stats["planets_seen"] = seen


## Prices everything on sale again after something that changes them: discounts, Inflation, or
## Stargazer (Upgrades and Orbit Packs cost nothing). Items a Lemma made free stay free, and a
## Leased Relic is always $1.
func refresh_prices() -> void:
	var star := has_relic("stargazer")
	for it in shop.get("items", []) + shop.get("packs", []):
		if it.get("free", false) or it["sold"]:
			continue
		if star and (it.get("kind", "") == "celestial" or it.get("id", "") == "orbit_p"):
			it["cost"] = 0
		elif it.get("leased", false):
			it["cost"] = 1
		else:
			it["cost"] = price(int(it.get("base_cost", it["cost"])))
	for k in ["theorem", "theorem2"]:
		var t: Dictionary = shop.get(k, {})
		if not t.is_empty() and not t["sold"]:
			t["cost"] = price(THEOREM_COST)


## Counts a purchase. Inflation: everything still on sale goes up at once.
func _count_purchase() -> void:
	stats["purchased"] = int(stats.get("purchased", 0)) + 1
	if trial_rule("price_inflation", false):
		refresh_prices()


## Relics whose time ran out (Popcorn-like decay, Half-Life …) leave; Constant ones never do.
func _sweep_destroyed() -> Array:
	var gone := []
	for m in modifiers.duplicate():
		if m.state.get("destroyed", false) and not is_constant(m):
			modifiers.erase(m)
			gone.append(m.id)
		elif m.state.get("destroyed", false):
			m.state.erase("destroyed")
	return gone


## Some Relics only exist at certain times (Isotope after Half-Life has decayed; Half-Life not
## after that). Used by every pool that offers Relics.
func relic_allowed(id: String) -> bool:
	if locked.has(id):
		return false
	if id == "isotope":
		return stats.get("half_life_decayed", false)
	if id == "half_life":
		return not stats.get("half_life_decayed", false)
	return true


func cons_count() -> int:
	return consumables.filter(func(c): return c.get("finish", "") != "inverse").size()


func cons_room() -> bool:
	return cons_count() < params["consumable_slots"]


func has_relic(id: String) -> bool:
	return active_relics().any(func(m): return m.id == id)


## Relics that act: all but Transient ones whose time is up (they stay, switched off).
func active_relics() -> Array:
	return modifiers.filter(func(m): return not m.state.get("disabled", false))


## Digits taken off the grid by an item ("item") or written but left unsubmitted when the next
## Challenge starts ("unsubmitted"). Never the player's own ⌫. Relics count them (Eratosthenes, Euler).
func note_erased(digits: Array, by: String) -> void:
	if digits.is_empty():
		return
	stats["erased"] = stats.get("erased", 0) + digits.size()
	if by != "unsubmitted":
		boss_state["sevens"] = int(boss_state.get("sevens", 0)) + digits.filter(func(d): return int(d) == 7).size()
		stats["max_sevens"] = maxi(int(stats.get("max_sevens", 0)), int(boss_state["sevens"]))
	for m in active_relics():
		m.on_digits_erased({"run": self, "digits": digits, "by": by})


# ── Catalog helpers ─────────────────────────────────────────────────────────────

func entry(kind: String, id: String) -> Dictionary:
	for e in catalog[kind]:
		if e["id"] == id:
			return e
	return {"id": id, "name": id}


func blind_kind() -> String:
	return BLIND_KINDS[blind]


func requirement_for(a: int, b: int) -> int:
	var table: Array = req_table if not req_table.is_empty() else REQUIREMENTS
	var base: float = table[a - 1] if a <= WIN_ANTE else table[-1] * pow(1.6, a - WIN_ANTE)
	# Axiom (Rigor 3) and Formalism (6): requirements grow faster with each Ante (about ×2 and
	# ×3 by Ante 8).
	if rigor >= 6:
		base *= 1.0 + 0.28 * (a - 1)
	elif rigor >= 3:
		base *= 1.0 + 0.14 * (a - 1)
	var m: float = BLIND_MULT[b] if b < 2 else float(entry("bosses", boss_id).get("mult", 2))
	return int(round(base * m * params["req_mult"]))


func reward_for(b: int) -> int:
	if trial_rule("no_reward", []).has(b) or (rigor >= 2 and b == 0):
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
		if bool(b.get("showdown", false)) == showdown and (showdown or int(b.get("min_ante", 1)) <= max(ante, 1)):
			pool.append(b["id"])
	if pool.is_empty():  # no showdown Boss implemented yet: use the regular pool
		for b in catalog["bosses"]:
			if Registry.is_implemented("bosses", b["id"]) and not b.get("showdown", false) and int(b.get("min_ante", 1)) <= ante:
				pool.append(b["id"])
	var banned: Array = trial_rule("banned_bosses", [])
	pool = pool.filter(func(id): return not banned.has(id) and _boss_possible(id))
	var least := 1 << 30
	for id in pool:
		least = min(least, boss_used.get(id, 0))
	pool = pool.filter(func(id): return boss_used.get(id, 0) == least)
	pool.sort()
	boss_id = rng.pick("boss", pool)
	boss_used[boss_id] = boss_used.get(boss_id, 0) + 1
	boss = Registry.make("bosses", entry("bosses", boss_id))


## A Boss whose demand this run's own rules make impossible never comes up: The Obelus without ÷
## (Multiplication Rules), The Examiner with a single operator (Classic Kakuro).
func _boss_possible(id: String) -> bool:
	var ops: Array = OPS.filter(func(o): return not params["banned_ops"].has(o))
	match id:
		"obelus_boss": return ops.has("/")
		"examiner": return ops.size() >= 2
		"prime_master": return allowed_digits.any(func(d): return d in [2, 3, 5, 7])
	return true


# ── Round ───────────────────────────────────────────────────────────────────────

func start_blind() -> Dictionary:
	if phase != "blind_select":
		return _err("not choosing a Challenge")
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	rules = params.duplicate(true)
	rules["digits"] = allowed_digits.duplicate()
	var rule_boss = boss if blind == 2 else chaos
	if has_relic("hilbert"):
		rule_boss = null           # Hilbert: no Boss ability at all
	var undo := {}                 # what the Boss rule takes, given back if it is switched off
	if rule_boss:
		var was: Dictionary = rules.duplicate(true)
		rule_boss.modify_rules(rules)
		undo = {"plays": was["plays"] - rules["plays"], "rewrites": was["rewrites"] - rules["rewrites"],
			"ops": rules["banned_ops"].filter(func(o): return not was["banned_ops"].has(o))}
	bag.on_blind_start({"run": self, "rules": rules})
	for m in active_relics():
		m.modify_rules(rules)       # Relics that change Plays and Rewrites per round
	if rules.get("no_rewrites", false):
		rules["rewrites"] = 0       # Trade-Off: after every other change
	if rules.get("ban_random_digit", false) and rules["digits"].size() > 3:
		var gone: int = rng.pick("boss", rules["digits"])
		rules["digits"].erase(gone)
		undo["digit"] = gone
	var new_grid := false
	if grid == null or grid_ante != ante:
		_new_grid()
		new_grid = true
	if trial_rule("burn_scored_digits", false):
		trial_state["burned"] = []   # spent digits come back with each Challenge
	grid.digits = rules["digits"].duplicate()
	grid.banned_ops = rules["banned_ops"].duplicate()
	# This Challenge's area: lines carried over from the last Challenge plus new ones growing
	# from the revealed part, AREA open lines in all (at least AREA_NEW new ones).
	var carried: int = open_lines().size()
	area_new = _grow(maxi(AREA_NEW, int(params.get("area", AREA)) - carried))
	if new_grid:
		_dress_new_grid()
	# This Challenge's rules (a Boss's banned digit or operator) can leave a clue impossible:
	# such clues are rewritten for free.
	var freed := []
	for li in open_lines():
		if not grid.line_playable(li):
			grid.rewrite_target(rng, li)
			freed.append(li)
	start_rewritten = freed
	note_erased(entries.values(), "unsubmitted")   # written digits not submitted last time
	entries = {}
	_best_cache = {}
	plays_left = rules["plays"]
	rewrites_left = rules["rewrites"]
	rewrites_this_round = 0
	boss_off = false
	boss_state = {"fresh_grid": carried == 0, "undo": undo}     # no line carried over
	if trial_rule("rewrite_tax", 0) > 0:
		rewrites_left = maxi(0, rewrites_left - maxi(money, 0) / int(trial_rule("rewrite_tax")))
	score = 0
	requirement = requirement_for(ante, blind)
	if has_relic("hilbert"):
		_ease_requirement()
	round_patterns = []
	completion_paid = false
	phase = "round"
	if active_boss():
		active_boss().on_blind_start({"run": self})   # Bosses that set something up (Veil, Pin …)
	for m in active_relics():
		m.on_blind_start({"run": self})
	var ev: Array = Lemmas.fire(self, "round_start")
	lemma_events += ev
	return {"ok": true, "events": ev}


## Makes this Ante's grid (or its replacement: the old one used up, or Divide by Zero), with the
## special cells that every new grid gets.
func _new_grid() -> void:
	var use: Array = rules["digits"] if rules["digits"].size() >= 3 else allowed_digits
	grid = Grid.generate(rng, ante, use, rules["banned_ops"], true)
	grid.digits = rules["digits"].duplicate()
	grid_ante = ante
	entries = {}
	var extra: int = params.get("extra_specials", 0) + active_relics().filter(func(m): return m.id == "capacity").size()
	if extra > 0:
		grid.add_specials(rng, extra)   # Working / Extended Memory, Capacity
	_trial_new_grid()


## The cells collected from Cell Packs and the Tile Market go inside the first area of a new grid.
func _dress_new_grid() -> void:
	for sp in cell_specials:
		_place_cell_special(sp)
	if trial_rule("all_crystal", false):
		for c in grid.specials:
			grid.specials[c]["coating"] = "crystal_c"   # Fragile: every special cell is Crystal


## Divide by Zero: a new grid in the middle of a Challenge.
func replace_grid() -> void:
	_new_grid()
	_grow(int(params.get("area", AREA)))
	_dress_new_grid()
	_boss_new_grid()


## Hidden and pinned places of the old grid mean nothing on a new one: the Boss marks it afresh.
func _boss_new_grid() -> void:
	boss_state.erase("hidden")
	boss_state.erase("pin")
	if active_boss() and active_boss().id in ["veil", "fixed_point"]:
		active_boss().on_blind_start({"run": self})


## Trial changes to a newly made grid (one per Ante).
func _trial_new_grid() -> void:
	if phase != "round":
		trial_state["burned"] = []     # digits spent this Challenge stay spent on a second grid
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


## The Boss rule in force: this Ante's Boss in its Challenge, or a Chaos rule before it.
func active_boss():
	if phase != "round" or has_relic("hilbert") or boss_off:
		return null
	if blind == 2:
		return boss
	return chaos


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
	if trial_rule("zero_on_high", false) and d >= 7:
		# Gorgon: a 7, 8 or 9 written into the grid turns its cell into a Zero cell.
		var sp: Dictionary = grid.specials.get(c, {}).duplicate()
		sp["coating"] = "zero"
		grid.specials[c] = sp
		_best_cache = {}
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
		str(modifiers.map(func(m): return m.data["id"])), str(rules["banned_ops"]), money, round_patterns.size()] + str(check_opts())
	if _best_cache.has(key):
		return _best_cache[key]
	var placed := _placed(li)
	var held: Array = held_cells(li).map(_cell_tile)
	var run_ctx := _run_ctx(placed.size(), li)
	var best := none.duplicate()
	for ops in Grid._op_seqs(cells.size() - 1):
		if ops.any(func(o): return rules["banned_ops"].has(o)):
			continue
		best["tried"] += 1
		var r: Dictionary = grid.check(li, placed, ops, has_relic("floor_function"), check_opts())
		if not r.get("hit", false):
			continue
		run_ctx["rounded"] = r.get("rounded", false)
		run_ctx["near_mult"] = near_mult(int(r.get("off", 0)))
		var line := {"tiles": r["tiles"], "ops": ops, "held": held, "extra": _adjacent_tiles(li)}
		if active_boss() and active_boss().validate_line(scoring.make_ctx(line, run_ctx)) != "":
			continue
		best["ways"] += 1
		var est: Dictionary = scoring.score_line(line, levels, _modifier_copies(), active_boss(), bag, run_ctx, Rng.load_from(rng.save()))
		if not best["found"] or est["score"] > best["score"]:
			best["found"] = true
			best["ops"] = ops
			best["score"] = est["score"]
			best["value"] = r.get("value", 0)
			best["off"] = int(r.get("off", 0))
			best["text"] = r.get("text", "")
			best["bracketed"] = r.get("bracketed", false)
	_best_cache[key] = best
	return best


## Relics that take part in scoring: all of them, except one The Null Function has switched off.
func scoring_relics() -> Array:
	var off: int = int(boss_state.get("off_relic", -1)) if active_boss() and active_boss().id == "null_function" else -1
	var out := []
	for i in modifiers.size():
		if i != off and not modifiers[i].state.get("disabled", false):
			out.append(modifiers[i])
	return out


## The Null Function: a different random Relic is switched off.
func _switch_relic() -> void:
	boss_state["off_relic"] = rng.randi_in("boss", 0, modifiers.size() - 1) if not modifiers.is_empty() else -1
	_best_cache = {}


## The Fixed Point: the pinned cell moves to a random empty cell of an open, playable line.
func _move_pin() -> void:
	var cands := []
	for li in open_lines():
		if not grid.line_playable(li):
			continue
		for c in grid.lines[li]["cells"]:
			if not grid.tiles.has(c) and not cands.has(c):
				cands.append(c)
	cands.sort()
	if cands.is_empty():
		boss_state.erase("pin")
	else:
		var c: Vector2i = rng.pick("boss", cands)
		boss_state["pin"] = [c.x, c.y]
	_best_cache = {}


func pinned_cell() -> Vector2i:
	if not active_boss() or active_boss().id != "fixed_point" or not boss_state.has("pin"):
		return Vector2i(-1, -1)
	return Vector2i(int(boss_state["pin"][0]), int(boss_state["pin"][1]))


func pin_error(li: int) -> String:
	var pin := pinned_cell()
	return "" if pin == Vector2i(-1, -1) or grid.lines[li]["cells"].has(pin) else "the pinned cell must be in the line"


func _modifier_copies() -> Array:
	return scoring_relics().map(func(m):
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


func _run_ctx(entered: int, li := -1) -> Dictionary:
	var coats := {}
	if grid:
		for c in grid.specials:
			var co: String = grid.specials[c].get("coating", "")
			if co != "":
				coats[co] = coats.get(co, 0) + 1
	var empty := 0
	if grid:
		for c in grid.white_cells():
			if not grid.tiles.has(c) and not entries.has(c):
				empty += 1
	return {"entered": entered, "round_patterns": round_patterns, "money": money, "skips": int(stats.get("skips", 0)),
		"plays_left": plays_left, "rewrites_left": rewrites_left, "mod_slots": mod_slots(),
		"relics": modifiers.map(func(m): return {"id": m.id, "rarity": m.data.get("rarity", ""), "sell": sell_value(m), "inverse": m.state.get("finish", "") == "inverse"}),
		"played": stats, "empty_cells": empty, "coatings": coats, "forbidden": 9 - allowed_digits.size(),
		"tools_used": int(stats.get("tools_used", 0)), "planets_used": int(stats.get("planets_used", 0)),
		"all_prime": has_relic("pseudoprime"), "smear": has_relic("smear"), "tolerance": has_relic("tolerance_mod"),
		"step_skip": has_relic("step_skip"), "prob": prob_mult(), "last_pattern": str(stats.get("last_pattern", "")),
		"target": int(grid.lines[li]["target"]) if grid and li >= 0 else 0,
		"junctions": grid.lines[li]["cells"].size() - entered if grid and li >= 0 else 0,
		"specials": grid.specials.size() if grid else 0,
		"zero_cells": grid.specials.values().filter(func(sp): return sp.get("coating", "") == "zero").size() if grid else 0, "sacrificed": boss_state.get("sacrificed", false),
		"double_digits": trial_rule("double_score_digits", []), "chips_cap": money if trial_rule("chips_cap_money", false) else -1,
		"kept_upgrades": consumables.filter(func(c): return c["kind"] == "celestial").map(func(c): return celestial_key(c["id"])) if params.get("kept_upgrades_mult", false) else []}


## How lines may be read: brackets (Theorems, Parenthesis) and near-miss tolerance (Theorems,
## Rounding). Empty when neither applies, so the plain exact check runs.
func check_opts() -> Dictionary:
	var b: int = maxi(int(params.get("brackets", 0)), int(next_line.get("brackets", 0)))
	var t: int = maxi(int(params.get("near_tol", 0)), int(next_line.get("tol", 0)))
	if b == 0 and t == 0:
		return {}
	return {"brackets": b, "tol": t}


## Score multiplier for a line that missed its target by `off` (0 when exact).
func near_mult(off: int) -> float:
	if off <= 0:
		return 1.0
	if off <= int(next_line.get("tol", 0)):
		return 1.0                                 # Rounding: no penalty
	return float(params.get("near_mult", 1.0))


## Loaded Die doubles every listed chance (stacking).
func prob_mult() -> float:
	return pow(2.0, active_relics().filter(func(m): return m.id == "loaded_die").size())


## Money can go into debt down to −$20 with Negative Balance.
func can_afford(cost: int) -> bool:
	return cost <= 0 or money - cost >= (-20 if has_relic("negative_balance") else 0)


## Relics, Tools and Upgrades already owned or on sale are not offered again, unless Showman-like
## Duplicate is held.
func dupes_allowed() -> bool:
	return has_relic("duplicate_mod")


## Special cells an item added to the grid (Replication counts them).
func note_special_added(n: int) -> void:
	if n <= 0:
		return
	for m in active_relics():
		m.on_special_added({"run": self, "n": n})


## Live readout for a line: value, hit, Pattern, Form, base and an estimated score.
## Never changes the run: Relics are scored on copies with a throwaway RNG.
func preview(li: int) -> Dictionary:
	if phase != "round" or li < 0 or li >= grid.lines.size():
		return {}
	var placed := _placed(li)
	var ops := ops_for(li)
	var r: Dictionary = grid.check(li, placed, ops, has_relic("floor_function"), check_opts())
	var cells: Array = grid.lines[li]["cells"]
	r["filled"] = cells.filter(func(c): return digit_at(c) >= 0).size()
	r["cells"] = cells.size()
	if not r.has("tiles"):
		return r
	var line := {"tiles": r["tiles"], "ops": ops, "held": held_cells(li).map(_cell_tile), "extra": _adjacent_tiles(li)}
	var pctx := _run_ctx(placed.size(), li)
	pctx["rounded"] = r.get("rounded", false)
	pctx["near_mult"] = near_mult(int(r.get("off", 0)))
	var ctx: Dictionary = scoring.make_ctx(line, pctx)
	r["pattern"] = ctx["pattern"]
	r["form"] = ctx["form"]
	r["analysis"] = ctx["analysis"]
	r.merge(base_for(ctx["pattern"], ctx["form"]))
	r["banned"] = ops.any(func(o): return rules["banned_ops"].has(o))
	r["boss_error"] = active_boss().validate_line(ctx) if active_boss() else ""
	if r["boss_error"] == "":
		r["boss_error"] = pin_error(li)
	if r["ok"]:
		var est: Dictionary = scoring.score_line(line, levels, _modifier_copies(), active_boss(), bag, pctx, Rng.load_from(rng.save()))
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
		var chk: Dictionary = grid.check(li, placed, ops_for(li), has_relic("floor_function"), check_opts())
		if not chk.has("tiles"):
			return _err(chk["error"])
		return _err("no operator combination reaches %d" % grid.lines[li]["target"])
	var ops: Array = best["ops"]
	var r: Dictionary = grid.check(li, placed, ops, has_relic("floor_function"), check_opts())
	var run_ctx := _run_ctx(placed.size(), li)
	run_ctx["rounded"] = r.get("rounded", false)
	run_ctx["near_mult"] = near_mult(int(r.get("off", 0)))
	var held: Array = held_cells(li)
	var line := {"tiles": r["tiles"], "ops": ops, "held": held.map(_cell_tile), "extra": _adjacent_tiles(li)}
	var ctx: Dictionary = scoring.make_ctx(line, run_ctx)
	var err: String = active_boss().validate_line(ctx) if active_boss() else ""
	if err == "":
		err = pin_error(li)
	if err != "":
		return _err(err)
	var s: Dictionary = scoring.score_line(line, levels, scoring_relics(), active_boss(), bag, run_ctx, rng)
	grid.commit(li, placed)
	for c in placed:
		entries.erase(c)
	_best_cache = {}
	round_patterns.append(s["pattern"])
	next_line = {}                     # Parenthesis / Rounding are used up by this line
	var out := {"ok": true, "hit": true, "line": li, "held_cells": held, "value": r["value"],
		"off": int(r.get("off", 0)), "text": r.get("text", ""), "bracketed": r.get("bracketed", false),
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
	var first_line: bool = round_patterns.size() == 1
	stats["last_pattern"] = s["pattern"]
	for m in active_relics():
		m.on_line_played({"run": self, "line": li, "result": s, "entered": placed.size(), "first": first_line, "written": placed.values().map(func(t): return int(t["value"])),
			"cells": grid.lines[li]["cells"], "money_before": money - s["dollars"]})
	if open_lines().is_empty():
		stats["grids_completed"] = stats.get("grids_completed", 0) + 1
		for m in active_relics():
			m.on_grid_complete({"run": self})
	out["destroyed"] = _sweep_destroyed()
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
	# For Achievements: operator variety, a 4-cell Ratio, 1-2-4-8, a whole grid in one Challenge.
	var kinds := {}
	for o in ops:
		kinds[o] = true
	stats["max_op_types"] = maxi(int(stats.get("max_op_types", 0)), kinds.size())
	if out["pattern"] == "geometric" and grid.lines[li]["cells"].size() == 4:
		stats["ratio4"] = true
	if out["numbers"] == [1, 2, 4, 8]:
		stats["doubling_seq"] = true
	# For unlocks: primes scored, operators used, a 7 in an All Divide line, Gilded cells played,
	# and whether every line of this Challenge was All Plus.
	stats["primes_scored"] = int(stats.get("primes_scored", 0)) + out["numbers"].filter(func(n): return n in [2, 3, 5, 7]).size()
	for o in ops:
		stats["ops_" + o] = int(stats.get("ops_" + o, 0)) + 1
	if out["form"] == "quotient" and out["numbers"].has(7):
		stats["seven_quotient"] = true
	if r["tiles"].any(func(t): return t is Dictionary and t.get("coating", "") == "gilded"):
		stats["gilded_played"] = true
	if out["form"] != "sum":
		boss_state["not_all_plus"] = true
	if open_lines().is_empty() and boss_state.get("fresh_grid", false):
		stats["grid_in_one"] = true
	if score < requirement and plays_left > open_lines().size():
		out["grown"] = _grow(plays_left - open_lines().size())    # never run out of lines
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
		if src == "debuffed":
			continue
		if e.has("chips_to"):
			var label_to: String = "Chips capped by your money"
			if ":" in src:
				var kind := "bosses" if src.begins_with("boss:") else "bags"
				label_to = entry(kind, src.split(":")[1]).get("name", src)
			bonuses.append({"label": label_to, "chips_from": e["chips_from"],
				"chips_to": e["chips_to"], "mult_from": e["mult_from"], "mult_to": e["mult_to"]})
			continue
		var key := src
		var label := ""
		var is_relic := false
		match src:
			"coating": label = "Special cells"
			"finish": label = "Cell finishes"
			"held": label = "Pending digits"
			"near": label = "Near miss"
			"upgrade": label = "Kept Upgrades"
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
		if sp.get("coating", "") == "crystal_c" and rng.chance("crystal", 4, prob_mult()):
			sp.erase("coating")
			if sp.is_empty():
				grid.specials.erase(c)
			shattered.append(c)
	if not shattered.is_empty():
		out["shattered"] = shattered
		stats["shattered"] = stats.get("shattered", 0) + shattered.size()
		for m in active_relics():
			m.on_shattered({"run": self, "n": shattered.size()})


func _boss_after_play(e: Dictionary, pattern: String, out: Dictionary) -> void:
	if not e.is_empty():
		# Exploit: $8 each time the Boss ability does something.
		var n: int = active_relics().filter(func(m): return m.id == "exploit").size()
		if n > 0:
			money += 8 * n
			out["exploit"] = 8 * n
	money += e.get("dollars", 0)
	if e.get("money_zero", false):
		out["money_zero"] = money
		money = mini(money, 0)               # The Tax
	if e.get("erase_pending", false) and not entries.is_empty():
		out["erased"] = entries.keys()       # The Recurrence
		note_erased(entries.values(), "boss")
		entries = {}
		_best_cache = {}
	if e.get("hide_crossing", false) and out.has("line"):
		var hid: Array = boss_state.get("hidden", [])
		for c in grid.lines[out["line"]]["cells"]:
			for li in grid.lines_at(c):
				if grid.is_open(li) and not hid.has(li):
					hid.append(li)            # The Murk
		boss_state["hidden"] = hid
	if e.get("move_pin", false):
		_move_pin()                           # The Fixed Point
	if e.get("switch_relic", false):
		_switch_relic()                       # The Null Function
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
		if e.get("hide_rewritten", false):
			var hid2: Array = boss_state.get("hidden", [])
			for li in rewritten:
				if not hid2.has(li):
					hid2.append(li)           # The Eraser: new targets stay hidden
			boss_state["hidden"] = hid2
	if e.get("level_down", false):
		var k := "pattern:" + pattern
		if levels.get(k, 1) > 1:
			levels[k] = levels.get(k, 1) - 1
			out["level_down"] = pattern


## Reveals up to n more lines of the grid, crossing lines already revealed. A revealed line whose
## hidden fill no longer fits the digits locked around it (or no longer reaches its target) gets a
## fresh target, so it can always be played. When the whole grid is used up, the Ante goes on in a
## fresh grid. Returns the revealed line indices.
func _grow(n: int) -> Array:
	if grid == null or n <= 0 or not grid.staged:
		return []
	var fresh := false
	var got: Array = grid.reveal(rng, n)
	if got.size() < n and open_lines().size() + got.size() == 0:
		# Written digits always sit on open lines, and none are open: nothing is lost here.
		_new_grid()
		fresh = true
		stats["grids_exhausted"] = int(stats.get("grids_exhausted", 0)) + 1
		got = grid.reveal(rng, n)
	for li in got:
		if not _line_consistent(li) or not grid.line_playable(li):
			grid.rewrite_target(rng, li)
	if fresh:
		_dress_new_grid()
		_boss_new_grid()
	_best_cache = {}
	return got


## The hidden fill of line li, with locked digits where the player locked them, uses each digit
## once and reaches the target with its hidden operators.
func _line_consistent(li: int) -> bool:
	var ds := []
	for c in grid.lines[li]["cells"]:
		var d: int = int(grid.tiles[c]["value"]) if grid.tiles.has(c) else int(grid.solution.get(c, -1))
		if d < 0 or ds.has(d):
			return false
		ds.append(d)
	for j in ds.size():
		if grid.is_zero(grid.lines[li]["cells"][j]):
			ds[j] = 0
	var ops: Array = grid.lines[li]["solution_ops"]
	if ops.size() != ds.size() - 1:
		return false
	var r: Dictionary = Expr.evaluate(ds, ops)
	return r["ok"] and int(r["value"]) == int(grid.lines[li]["target"])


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
	var cost: int = int(trial_rule("rewrite_cost", 0))
	if not can_afford(cost):
		return _err("a Rewrite costs $%d" % cost)
	money -= cost
	_spent(cost)
	_best_cache = {}
	var before: int = grid.lines[li]["target"]
	grid.rewrite_target(rng, li)
	rewrites_left -= 1
	rewrites_this_round += 1
	stats["rewrites_used"] = stats.get("rewrites_used", 0) + 1
	var written: Array = []
	for c in grid.lines[li]["cells"]:
		if entries.has(c):
			written.append(entries[c])
	if written.size() >= 3 and scoring.hands.detect_pattern(written)["pattern"] == "geometric":
		stats["rewrote_ratio"] = true
	var paid := 0
	for m in active_relics():
		paid += int(m.on_rewrite({"run": self, "line": li, "written": written, "first": rewrites_this_round == 1,
			"cells": grid.lines[li]["cells"], "target": grid.lines[li]["target"]}).get("dollars", 0))
	money += paid
	# Insight Mark: each marked cell of the rewritten line creates a Tool (room permitting).
	for c in grid.lines[li]["cells"]:
		if grid.specials.get(c, {}).get("mark", "") == "insight_m" and cons_room():
			var pool: Array = tool_pool()
			pool.sort()
			consumables.append({"id": rng.pick("tool", pool), "kind": "tool"})
			lemma_events.append({"id": "", "text": "Insight Mark: a Tool", "mark": "insight_m"})
	_check_round_end()
	return {"ok": true, "from": before, "to": grid.lines[li]["target"], "phase": phase, "dollars": paid}


## A Challenge is won the moment the score reaches the requirement. It is lost when Plays run
## out, when the Ante's grid has no lines left, or when no open line can still be submitted and
## no Rewrites are left. Unplayed lines and locked digits carry over to the next Challenge.
func _check_round_end() -> void:
	if score >= requirement:
		phase = "cash_out"
		stats["rounds"] += 1
		for m in modifiers:
			note_use(m.id)
		stats["unused_rewrites"] = stats.get("unused_rewrites", 0) + rewrites_left
		_orbit_marks()
		var used_plays: int = int(rules["plays"]) - plays_left
		stats["single_streak"] = int(stats.get("single_streak", 0)) + 1 if used_plays == 1 else 0
		stats["max_single_streak"] = maxi(int(stats.get("max_single_streak", 0)), int(stats["single_streak"]))
		if blind == 2 and used_plays == 1 and rewrites_this_round == 0:
			stats["boss_one_play"] = true
		if blind == 2 and not round_patterns.is_empty() and round_patterns[-1] == "scatter":
			stats["boss_scatter"] = true
		if used_plays > 0 and not boss_state.get("not_all_plus", false):
			stats["all_plus_challenge"] = true
		if int(rules["rewrites"]) <= 1:
			stats["few_rewrites_win"] = true
		if blind == 2:
			bag.on_boss_defeated(self)
		if blind == 2 and ante == int(trial_rule("constant_after_ante", -1)):
			for m in modifiers:
				m.state["constant"] = true
			var delta: int = mod_slots() - int(params["mod_slots"])
			params["mod_slots"] = relic_count() - delta
			trial_state["closed"] = true
		_compute_cash_out()
	elif plays_left <= 0 or open_lines().is_empty() or (rewrites_left <= 0 and not _any_line_playable()):
		# Approximation: 25% of the requirement is enough, once; the Relic is used up.
		for m in active_relics():
			if m.id == "approximation" and score * 4 >= requirement:
				modifiers.erase(m)
				stats["saved_by"] = "approximation"
				lemma_events.append({"id": "", "text": "Approximation saved the run (used up)"})
				score = requirement
				_check_round_end()
				last_cash_out["saved"] = true
				return
		phase = "lost"
		stats["defeated_by"] = boss_id if blind == 2 else BLIND_KINDS[blind]


## Orbit Mark: a cell holding a written digit when a Challenge is won creates the Upgrade for
## the last Pattern played (if there is a free slot).
func _orbit_marks() -> void:
	if round_patterns.is_empty():
		return
	for c in grid.specials:
		if grid.specials[c].get("mark", "") == "orbit_m" and entries.has(c) and cons_room():
			consumables.append({"id": "planet_" + str(round_patterns[-1]), "kind": "celestial"})
			lemma_events.append({"id": "", "text": "Orbit Mark: an Upgrade", "mark": "orbit_m"})


func _any_line_playable() -> bool:
	return open_lines().any(func(li): return line_submittable(li))


## True when some digits could still be submitted on an open line: they hit its target around the
## locked digits and, in a Boss round, pass the Boss rule.
## Tells the grid's solver which readings count right now, so it never calls a line stuck
## that brackets, a near miss or Floor Function could still finish.
func _sync_grid_rules() -> void:
	if grid == null:
		return
	var o := check_opts()
	grid.read_tol = int(o.get("tol", 0))
	grid.read_loose = int(o.get("brackets", 0)) > 0 or has_relic("floor_function")


func line_submittable(li: int) -> bool:
	_sync_grid_rules()
	if pin_error(li) != "":
		return false
	if not grid.line_playable(li):
		return false
	if not active_boss() or grid.lines[li]["cells"].size() > 4:
		return true
	var cells: Array = grid.lines[li]["cells"]
	var run_ctx := _run_ctx(cells.filter(func(c): return not grid.tiles.has(c)).size(), li)
	var seqs: Array = Grid._op_seqs(cells.size() - 1).filter(func(s): return not s.any(func(o): return rules["banned_ops"].has(o)))
	var tiles_of := func(d: Array) -> Array:
		var tiles := []
		for j in cells.size():
			var t: Dictionary = {"value": d[j]}
			t.merge(grid.specials.get(cells[j], {}))
			tiles.append(grid.tiles[cells[j]] if grid.tiles.has(cells[j]) else t)
		return tiles
	var passes := func(tiles: Array, ops: Array) -> bool:
		return active_boss().validate_line(scoring.make_ctx({"tiles": tiles, "ops": ops, "held": []}, run_ctx)) == ""
	if grid.line_loose(li):
		# Brackets, Floor Function or a Zero cell: too many readings to search. Every Boss rule looks
		# at the digits or at the operators, never both, so ask whether either can satisfy it.
		var all: Array = grid.line_candidates(li, true)
		if all.is_empty() or seqs.is_empty():
			return false
		var first: Array = tiles_of.call(all[0][0])
		return seqs.any(func(s): return passes.call(first, s)) or all.any(func(t): return passes.call(tiles_of.call(t[0]), seqs[0]))
	for t in grid.line_candidates(li):
		var tiles: Array = tiles_of.call(t[0])
		for ops in seqs:
			var ev: Dictionary = Expr.evaluate(t[0], ops)
			if ev["ok"] and absi(int(ev["value"]) - int(grid.lines[li]["target"])) <= grid.read_tol and passes.call(tiles, ops):
				return true
	return false


## True when no digits can hit an open line's target around the digits locked in so far
## (only a Rewrite can rescue it).
## The lines no digits can solve any more (li → true). The search is slow, so the answer is
## kept until the grid itself changes: writing a digit does not change it, locking one does.
var _stuck_key := 0
var _stuck := {}


func stuck_lines() -> Dictionary:
	if phase != "round" or grid == null:
		return {}
	_sync_grid_rules()
	var key := hash([grid.to_dict(), grid.read_tol, grid.read_loose, grid.digits, grid.get_instance_id()])
	if key != _stuck_key:
		_stuck_key = key
		_stuck = {}
		for li in grid.lines.size():
			if line_stuck(li):
				_stuck[li] = true
	return _stuck


func line_stuck(li: int) -> bool:
	_sync_grid_rules()
	return phase == "round" and grid.is_open(li) and not grid.line_playable(li)

func _compute_cash_out() -> void:
	var rows := []
	if reward_for(blind) > 0:   # a Trial can take the reward away
		rows.append({"label": "Challenge reward", "dollars": reward_for(blind)})
	if plays_left > 0 and rules["money_per_play"] > 0:
		rows.append({"label": "%d unused Plays" % plays_left, "dollars": plays_left * rules["money_per_play"], "kind": "plays", "count": plays_left, "each": rules["money_per_play"]})
	if rewrites_left > 0 and rules["money_per_rewrite"] > 0:
		rows.append({"label": "%d unused Rewrites" % rewrites_left, "dollars": rewrites_left * rules["money_per_rewrite"], "kind": "rewrites", "count": rewrites_left, "each": rules["money_per_rewrite"]})
	var gilded := 0
	if grid:
		for c in grid.specials:
			if grid.specials[c].get("coating", "") == "gilded" and entries.has(c):
				gilded += 1
	if gilded > 0:
		rows.append({"label": "%d Gilded cell%s" % [gilded, "" if gilded == 1 else "s"], "dollars": 3 * gilded})
	if not rules["no_interest"] and money >= 5:
		var interest: int = rules["interest_per"] * min(money / 5, rules["interest_cap"] / 5)
		rows.append({"label": "Interest", "dollars": interest, "kind": "interest", "per": rules["interest_per"], "cap": rules["interest_per"] * rules["interest_cap"] / 5})
		if money / 5 >= rules["interest_cap"] / 5:
			stats["interest_streak"] = int(stats.get("interest_streak", 0)) + 1
		else:
			stats["interest_streak"] = 0
		stats["max_interest_streak"] = maxi(int(stats.get("max_interest_streak", 0)), int(stats["interest_streak"]))
	var rent := 0
	for m in modifiers:
		if m.state.get("leased", false):
			rent += 3
		if m.state.has("transient") and not m.state.get("disabled", false):
			m.state["transient"] = int(m.state["transient"]) - 1
			if int(m.state["transient"]) <= 0:
				m.state["disabled"] = true    # Transient: switched off for good
	if rent > 0:
		rows.append({"label": "Leased Relics", "dollars": -rent})
	for m in active_relics():
		var d: int = m.on_round_end({"run": self}).get("dollars", 0)
		if d != 0:
			rows.append({"label": m.data.get("name", m.id), "dollars": d, "kind": "relic"})
	var gone := _sweep_destroyed()
	if not gone.is_empty():
		lemma_events.append({"id": "", "text": "%s used up" % ", ".join(gone.map(func(g): return entry("modifiers", g).get("name", g)))})
	for ev in Lemmas.fire(self, "cash_out", {"boss": blind == 2}):
		rows.append({"label": entry("lemmas", ev["id"]).get("name", ev["id"]), "dollars": ev["dollars"], "lemma": ev["id"]})
	var total := 0
	for r in rows:
		total += r["dollars"]
	last_cash_out = {"rows": rows, "total": total}


func cash_out() -> Dictionary:
	if phase != "cash_out":
		return _err("round not won")
	money += last_cash_out["total"]
	stats["max_money"] = maxi(int(stats.get("max_money", 0)), money)
	phase = "shop"
	shop["rerolls"] = 0
	shop["free_rerolls_base"] = false
	shop["free_rerolls"] = active_relics().filter(func(m): return m.id == "entropy").size()
	shop["theorem2"] = {}
	shop["reroll_cost"] = maxi(0, params["reroll_base"])
	# Lemmas act on the shop in the reference's order: start, stock, Theorem, final pass.
	lemma_events += Lemmas.fire(self, "shop_start")
	_fill_shop()
	_fill_packs()
	if int(shop.get("theorem_ante", 0)) != ante:
		shop["theorem"] = _roll_theorem()   # one Theorem per Ante; it stays until bought
		shop["theorem_ante"] = ante
	lemma_events += Lemmas.fire(self, "shop_theorem")
	lemma_events += Lemmas.fire(self, "shop_final")
	refresh_prices()
	return {"ok": true, "dollars": last_cash_out["total"]}


# ── Shop ────────────────────────────────────────────────────────────────────────

func _fill_shop() -> void:
	shop["items"] = []
	for i in params.get("shop_slots", 2):
		var it := {}
		for ev in Lemmas.fire(self, "shop_relic"):   # Uncommon / Rare Lemma: a free Relic
			lemma_events.append(ev)
			it = ev.get("item", {})
		if it.is_empty():
			it = _roll_item()
		shop["items"].append(it)
		if it["kind"] == "modifier" and it.get("finish", "") == "":
			lemma_events += Lemmas.fire(self, "shop_modify", {"item": it})


## A shop Relic of this rarity (for the Uncommon and Rare Lemmas), or {} when none is left.
func _shop_relic_of(rarity: String) -> Dictionary:
	var owned: Array = modifiers.map(func(m): return m.id) + shop["items"].map(func(it): return it["id"])
	var banned: Array = trial_rule("banned_relics", [])
	var pool: Array = catalog["modifiers"].filter(func(e): return e["rarity"] == rarity and Registry.is_implemented("modifiers", e["id"]) and relic_allowed(e["id"]) and not owned.has(e["id"]) and not banned.has(e["id"]))
	if pool.is_empty():
		return {}
	var e: Dictionary = rng.pick("lemma", pool)
	return {"kind": "modifier", "id": e["id"], "base_cost": int(e["cost"]), "cost": price(int(e["cost"])), "sold": false}


## A shop price after discounts (never below $1).
func price(base: int) -> int:
	var p := maxi(1, int(round(base * float(params.get("price_mult", 1.0)))))
	if trial_rule("price_inflation", false):
		p += int(stats.get("purchased", 0))     # Inflation: $1 more after every purchase
	return p


## Tools that can be offered or created (a Trial can ban some).
func tool_pool() -> Array:
	var banned: Array = trial_rule("banned_tools", [])
	var pool: Array = Tools.SPEC.keys().filter(func(t): return not banned.has(t))
	pool.sort()
	return pool


func _roll_item() -> Dictionary:
	var owned: Array = [] if dupes_allowed() else modifiers.map(func(m): return m.id) + shop["items"].map(func(it): return it["id"])
	var banned: Array = trial_rule("banned_relics", [])
	var mods: Array = catalog["modifiers"].filter(func(e): return Registry.is_implemented("modifiers", e["id"]) and relic_allowed(e["id"]) and not owned.has(e["id"]) and RARITY_WEIGHT.has(e["rarity"]) and not banned.has(e["id"]))
	if trial_rule("no_shop_relics", false) or params["mod_slots"] <= 0:
		mods = []
	var cel_w: int = SHOP_WEIGHT["celestial"] * int(params.get("celestial_weight", 1))
	var tool_w: int = SHOP_WEIGHT["tool"] * int(params.get("tool_weight", 1))
	var ano_w: int = SHOP_WEIGHT["anomaly"] * int(params.get("anomaly_weight", 0))
	var cell_w: int = SHOP_WEIGHT["cell"] * int(params.get("cell_weight", 0))
	var total: int = SHOP_WEIGHT["modifier"] + cel_w + tool_w + ano_w + cell_w
	if not mods.is_empty() and rng.randi_in("shop", 1, total) <= SHOP_WEIGHT["modifier"]:
		var rar := _roll_rarity()
		var of_rarity: Array = mods.filter(func(e): return e["rarity"] == rar)
		var e: Dictionary = rng.pick("shop", of_rarity if not of_rarity.is_empty() else mods)
		var it := {"kind": "modifier", "id": e["id"], "base_cost": int(e["cost"]), "cost": price(int(e["cost"])), "sold": false}
		var fin := _poll_finish()
		if fin != "":
			it["finish"] = fin
			it["base_cost"] += FINISH_COST[fin]
			it["cost"] = price(it["base_cost"])
		_roll_stickers(it)
		return it
	var roll2: int = rng.randi_in("shop", 1, cel_w + tool_w + ano_w + cell_w)
	if roll2 > cel_w + tool_w + ano_w:
		# Tile Market: a special cell with a coating (Coated Market: maybe a finish and a mark too).
		var sp := {"coating": rng.pick("shop", CELL_COATINGS)}
		if params.get("cell_extras", false):
			var full := _roll_cell_special()
			for key in ["finish", "mark"]:
				if full.has(key):
					sp[key] = full[key]
		return {"kind": "cell", "id": "cell", "cell": sp, "base_cost": 2, "cost": price(2), "sold": false}
	if roll2 > cel_w + tool_w:
		var ids: Array = Anomalies.pool(self)
		return {"kind": "anomaly", "id": rng.pick("shop", ids), "base_cost": 4, "cost": price(4), "sold": false}
	if roll2 > cel_w:
		var tools: Array = tool_pool()
		tools.sort()
		var tc: int = maxi(1, 3 - int(params.get("tool_discount", 0)))    # Tool Monopoly: $1 off
		return {"kind": "tool", "id": rng.pick("shop", tools), "base_cost": tc, "cost": price(tc), "sold": false}
	var c: Dictionary = rng.pick("shop", catalog["celestials"])
	return {"kind": "celestial", "id": c["id"], "base_cost": 3, "cost": price(3), "sold": false}


## Rigor stickers on a shop Relic, as in the reference: one roll for Constant (30%, Rigor 4+)
## or else Transient (the next 30%, Rigor 7+); a separate roll for Leased (30%, Rigor 8).
func _roll_stickers(it: Dictionary) -> void:
	if rigor < 4:
		return
	var roll: float = rng.randf_in("sticker")
	if not NO_STICKER.has(it["id"]):
		if roll > 0.7:
			it["sticker"] = "constant"
		elif rigor >= 7 and roll > 0.4:
			it["sticker"] = "transient"
	if rigor >= 8 and rng.randf_in("sticker") > 0.7:
		it["leased"] = true
		it["cost"] = 1                 # Leased: $1 to buy, then $3 every round


func _poll_finish() -> String:
	# The reference's poll_edition: thresholds scale with the edition rate (Refinement ×2, ×4).
	var k: float = float(params.get("finish_rate", 1))
	var roll: float = rng.randf_in("finish")
	if roll > 1.0 - 0.003 * k:
		return "inverse"
	if roll > 1.0 - 0.006 * k:
		return "fractal"
	if roll > 1.0 - 0.02 * k:
		return "prismatic"
	if roll > 1.0 - 0.04 * k:
		return "etched"
	return ""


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
	if not can_afford(it["cost"]):
		return "not enough money"
	if it["kind"] == "modifier" and not relic_fits(it):
		return "no free Relic slot"
	if it["kind"] != "modifier" and it["kind"] != "cell" and not cons_room():
		return "no free consumable slot"
	return ""


## Buy an Upgrade and use it at once. It never takes a slot, so it works with the slots full.
func buy_and_use(i: int) -> Dictionary:
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	if phase != "shop" or i < 0 or i >= shop["items"].size():
		return _err("nothing to buy")
	var it: Dictionary = shop["items"][i]
	if it["kind"] == "tool" or it["kind"] == "anomaly":
		if Tools.needs_targets(it["id"]):
			return _err("this item needs the grid: buy it and use it in a Challenge")
		if not can_afford(it["cost"]):
			return _err("not enough money")
		if it["sold"]:
			return _err("sold out")
		money -= it["cost"]
		var tr: Dictionary = Tools.use(self, it["id"], [])
		if not tr.get("ok", false):
			money += it["cost"]
			return tr
		_spent(it["cost"], it["kind"])
		it["sold"] = true
		_count_purchase()
		if it["kind"] in ["tool", "anomaly"]:
			note_use(it["id"])
		if it["kind"] == "tool":
			stats["tools_used"] = stats.get("tools_used", 0) + 1
		if it["kind"] == "tool" and it["id"] != "recall":
			last_consumable = {"id": it["id"], "kind": "tool"}
		tr["tool"] = it["id"]
		return tr
	if it["kind"] != "celestial":
		return _err("only Upgrades and Tools can be used straight away")
	if it["sold"]:
		return _err("sold out")
	if not can_afford(it["cost"]):
		return _err("not enough money")
	money -= it["cost"]
	_spent(it["cost"], it["kind"])
	it["sold"] = true
	_count_purchase()
	var key := celestial_key(it["id"])
	levels[key] = levels.get(key, 1) + 1
	_note_upgrade(it["id"])
	last_consumable = {"id": it["id"], "kind": "celestial"}
	return {"ok": true, "levelled": key}


func buy(i: int) -> Dictionary:
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	if phase != "shop" or i < 0 or i >= shop["items"].size():
		return _err("nothing to buy")
	var it: Dictionary = shop["items"][i]
	if it["sold"]:
		return _err("sold out")
	if not can_afford(it["cost"]):
		return _err("not enough money")
	if it["kind"] == "modifier":
		if not relic_fits(it):
			return _err("no free Relic slot")
		var bought = Registry.make("modifiers", entry("modifiers", it["id"]))
		if it.get("finish", "") != "":
			bought.state["finish"] = it["finish"]
		if it.get("sticker", "") == "constant":
			bought.state["constant"] = true
		elif it.get("sticker", "") == "transient":
			bought.state["transient"] = 5      # rounds left before it switches off
		if it.get("leased", false):
			bought.state["leased"] = true
		if trial_rule("all_constant", false):
			bought.state["constant"] = true
		modifiers.append(bought)
		relic_added(bought)
	elif it["kind"] == "cell":
		cell_specials.append(it["cell"].duplicate())   # joins your cells: now and every new grid
		_place_cell_special(it["cell"])
	else:
		if not cons_room():
			return _err("no free consumable slot")
		consumables.append({"id": it["id"], "kind": it["kind"]})
	money -= it["cost"]
	_spent(it["cost"], it["kind"])
	it["sold"] = true
	_count_purchase()
	return {"ok": true}


func sell_value(m) -> int:
	if m.state.get("leased", false):
		return 1 + int(m.state.get("extra_value", 0))     # it cost $1, so it sells as a $1 Relic
	return max(1, (int(m.data.get("cost", 2)) + int(FINISH_COST.get(m.state.get("finish", ""), 0))) / 2 + int(m.state.get("extra_value", 0)))


func sell_modifier(i: int) -> Dictionary:
	if i < 0 or i >= modifiers.size():
		return _err("no such Modifier")
	var m = modifiers[i]
	if is_constant(m):
		return _err("a Constant Relic cannot be sold")
	money += sell_value(m) + int(m.on_sell({"run": self}).get("dollars", 0))
	var off = _off_relic()
	modifiers.remove_at(modifiers.find(m))
	_set_off_relic(off)
	_relic_removed(m)
	stats["relics_sold"] = int(stats.get("relics_sold", 0)) + 1
	if phase == "round":
		boss_state["sacrificed"] = true      # The Sacrifice: cells score again
		_best_cache = {}
	for o in active_relics():
		o.on_item_sold({"run": self, "item": m.id})
	if phase == "round" and score >= requirement:
		_check_round_end()                   # a switched-off Boss may ask for less
	return {"ok": true}


## The Null Function's switched-off Relic, wherever it moves to in the row.
func _off_relic():
	var i: int = int(boss_state.get("off_relic", -1))
	return modifiers[i] if i >= 0 and i < modifiers.size() else null


func _set_off_relic(m) -> void:
	if boss_state.has("off_relic"):
		boss_state["off_relic"] = modifiers.find(m) if m != null else -1


func move_modifier(from: int, to: int) -> void:
	if modifiers.any(func(m): return m.state.get("fixed", false)) and (from == 0 or to == 0):
		return       # a Relic fixed in the leftmost slot stays there (Knife's Edge)
	if from >= 0 and from < modifiers.size() and to >= 0 and to < modifiers.size():
		var m = modifiers[from]
		var off = _off_relic()
		modifiers.remove_at(from)
		modifiers.insert(to, m)
		_set_off_relic(off)
		_best_cache = {}


func reroll() -> Dictionary:
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	if phase != "shop":
		return _err("not in the shop")
	if not can_afford(shop["reroll_cost"]) and int(shop.get("free_rerolls", 0)) <= 0:
		return _err("not enough money")
	stats["rerolls"] = stats.get("rerolls", 0) + 1
	if int(shop.get("free_rerolls", 0)) > 0:
		shop["free_rerolls"] -= 1        # Entropy: free, and the price does not go up
	else:
		money -= shop["reroll_cost"]
		_spent(shop["reroll_cost"])
		shop["rerolls"] += 1
		shop["reroll_cost"] = (0 if shop.get("free_rerolls_base", false) else maxi(0, params["reroll_base"])) + shop["rerolls"]
	_fill_shop()   # items only: Packs and the Theorem stay
	refresh_prices()
	for m in active_relics():
		m.on_reroll({"run": self})
	return {"ok": true}


## Planets level a Pattern, Moons level a Form. Usable any time outside scoring.
func use_consumable(i: int, targets: Array = []) -> Dictionary:
	if i < 0 or i >= consumables.size():
		return _err("no such item")
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	var c: Dictionary = consumables[i]
	if c["kind"] == "tool" or c["kind"] == "anomaly":
		# The used Tool leaves first, so a Tool that creates items has its slot to fill.
		consumables.remove_at(i)
		var r: Dictionary = Tools.use(self, c["id"], targets)
		if not r.get("ok", false):
			consumables.insert(i, c)
			return r
		_best_cache = {}
		if c["kind"] in ["tool", "anomaly"]:
			note_use(c["id"])
		if c["kind"] == "tool":
			stats["tools_used"] = stats.get("tools_used", 0) + 1
		if c["kind"] == "tool" and c["id"] != "recall":
			last_consumable = {"id": c["id"], "kind": "tool"}   # Recall repeats Tools and Upgrades, not Anomalies
		r["tool"] = c["id"]
		return r
	if c["kind"] != "celestial":
		return _err("not usable yet")
	var key := celestial_key(c["id"])
	levels[key] = levels.get(key, 1) + 1
	_note_upgrade(c["id"])
	consumables.remove_at(i)
	last_consumable = {"id": c["id"], "kind": c["kind"]}
	return {"ok": true, "levelled": key}


## "planet_<pattern>" → "pattern:<pattern>", "moon_<form>" → "form:<form>".
static func celestial_key(id: String) -> String:
	return ("pattern:" + id.trim_prefix("planet_")) if id.begins_with("planet_") else ("form:" + id.trim_prefix("moon_"))


# ── Theorems (vouchers) ─────────────────────────────────────────────────────────

func _theorem_id_by_name(name: String) -> String:
	for t in catalog["theorems"]:
		if t["name"] == name:
			return t["id"]
	return ""


## Ready, not owned, and its prerequisite (if any) already redeemed.
func theorem_available(id: String) -> bool:
	if not THEOREMS_READY.has(id) or theorems.has(id) or trial_rule("banned_theorems", []).has(id) or locked.has(id):
		return false
	var req: String = entry("theorems", id).get("requires", "—")
	return req == "—" or req == "" or theorems.has(_theorem_id_by_name(req))


func _roll_theorem(extra := false) -> Dictionary:
	var pool: Array = catalog["theorems"].map(func(t): return t["id"]).filter(theorem_available)
	if extra:   # Theorem Lemma: not the one already on offer
		var cur: Dictionary = shop.get("theorem", {})
		if not cur.is_empty() and not cur.get("sold", false):
			pool.erase(cur["id"])
	if pool.is_empty():
		return {}
	var id: String = rng.pick("theorem", pool)
	return {"id": id, "base_cost": THEOREM_COST, "cost": price(THEOREM_COST), "sold": false}


func redeem_theorem(which := 0) -> Dictionary:
	if phase != "shop":
		return _err("not in the shop")
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	var t: Dictionary = shop.get("theorem2" if which == 1 else "theorem", {})
	if t.is_empty() or t["sold"]:
		return _err("no Theorem to redeem")
	if not can_afford(t["cost"]):
		return _err("not enough money")
	money -= t["cost"]
	_spent(t["cost"])
	t["sold"] = true
	theorems.append(t["id"])
	note_use(t["id"])
	_count_purchase()
	if t["id"] == "empty_set":
		stats["empty_set"] = int(stats.get("empty_set", 0)) + 1
	_apply_theorem(t["id"])
	return {"ok": true, "id": t["id"]}


## What a Theorem changes, once, when redeemed.
func _apply_theorem(id: String) -> void:
	match id:
		"pigeonhole", "pigeonhole_2":
			params["shop_slots"] += 1
			if phase == "shop":
				shop["items"].append(_roll_item())   # the extra slot fills at once
		"discount":
			_reprice(0.75)
		"halving":
			_reprice(0.5)
		"refinement":
			params["finish_rate"] = maxi(params["finish_rate"], 2)
		"fine_structure":
			params["finish_rate"] = 4
		"anomaly_detector":
			params["anomaly_in_toolkit"] = true
		"celestial_mechanics":
			params["kept_upgrades_mult"] = true
		"tile_market":
			params["cell_weight"] = 1
		"coated_market":
			params["cell_extras"] = true
		"brackets":
			params["brackets"] = maxi(params["brackets"], 1)
		"nested_brackets":
			params["brackets"] = 2
		"estimation":
			params["near_tol"] = maxi(params["near_tol"], 1)
			params["near_mult"] = minf(float(params["near_mult"]), 0.75) if params["near_tol"] < 2 else params["near_mult"]
		"error_bound":
			params["near_tol"] = 2
			params["near_mult"] = 1.0
		"recursion_base", "recursive_step":
			params["reroll_base"] -= 2
			shop["reroll_cost"] = maxi(0, shop["reroll_cost"] - 2)
		"extra_memory":
			params["consumable_slots"] += 1
		"induction_step", "strong_induction":
			params["plays"] += 1
		"scrap_paper", "recycling":
			params["rewrites"] += 1
		"tool_supply":
			params["tool_weight"] = 2
		"tool_monopoly":
			# 4× Tools crowded Relics out of the shop and cost the bot 1.75 Antes
			# (docs/06-balance.md); instead Tools keep Tool Supply's rate and cost $1 less.
			params["tool_weight"] = 2
			params["tool_discount"] = 1
		"star_catalog":
			params["celestial_weight"] = 2
		"sky_survey":
			params["celestial_weight"] = 4
		"interest_bound":
			params["interest_cap"] = 50      # interest up to $10
		"unbounded_growth":
			params["interest_cap"] = 100     # up to $20
		"power_set":
			params["mod_slots"] += 1
		"regression":
			ante = maxi(1, ante - 1)
			params["plays"] = maxi(1, params["plays"] - 1)
		"deep_regression":
			ante = maxi(1, ante - 1)
			params["rewrites"] = maxi(0, params["rewrites"] - 1)
		"counterproof":
			params["boss_rerolls"] = maxi(params["boss_rerolls"], 1)
		"reformulation":
			params["boss_rerolls"] = -1      # unlimited
		"working_memory", "extended_memory":
			params["extra_specials"] += 1
		"parallax":
			params["parallax"] = true
		_:
			pass   # Empty Set does nothing


func _reprice(mult: float) -> void:
	params["price_mult"] = minf(float(params["price_mult"]), mult)
	refresh_prices()


## Counterproof / Reformulation: choose this Ante's Boss again for $10, before it is played.
func can_reroll_boss() -> String:
	if phase != "blind_select":
		return "only while choosing a Challenge"
	var limit: int = params.get("boss_rerolls", 0)
	if limit == 0:
		return "needs Counterproof"
	if limit > 0 and boss_rerolls_used >= limit:
		return "already rerolled this Ante"
	if not can_afford(BOSS_REROLL_COST):
		return "not enough money"
	return ""


func reroll_boss() -> Dictionary:
	var why := can_reroll_boss()
	if why != "":
		return _err(why)
	var before := boss_id
	money -= BOSS_REROLL_COST
	_spent(BOSS_REROLL_COST)
	boss_rerolls_used += 1
	for i in 8:
		choose_boss()
		if boss_id != before:
			break
	return {"ok": true, "from": before, "to": boss_id}


# ── Packs (boosters) ────────────────────────────────────────────────────────────

func _pack_kinds() -> Array:
	var kinds: Array = PACKS_READY.keys()
	if trial_rule("no_shop_relics", false) or params["mod_slots"] <= 0:
		kinds.erase("modifier_p")
	for k in trial_rule("banned_packs", []):
		kinds.erase(k)
	return kinds


func _fill_packs() -> void:
	shop["packs"] = []
	var kinds := _pack_kinds()
	for i in 2:
		if kinds.is_empty():
			break
		var total := 0
		for k in kinds:
			total += PACKS_READY[k]
		var roll: int = rng.randi_in("pack", 1, total)
		var kind: String = kinds[0]
		for k in kinds:
			roll -= PACKS_READY[k]
			if roll <= 0:
				kind = k
				break
		var stotal := 0
		for sz in PACK_SIZE_WEIGHT:
			stotal += PACK_SIZE_WEIGHT[sz]
		var sroll: int = rng.randi_in("pack", 1, stotal)
		var size := "normal"
		for sz in PACK_SIZE_WEIGHT:
			sroll -= PACK_SIZE_WEIGHT[sz]
			if sroll <= 0:
				size = sz
				break
		var base: int = PACK_SIZES[kind][size][2]
		shop["packs"].append({"id": kind, "size": size, "base_cost": base, "cost": price(base), "sold": false})


func open_pack(i: int) -> Dictionary:
	if phase != "shop" or i < 0 or i >= shop.get("packs", []).size():
		return _err("no such Pack")
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	var pk: Dictionary = shop["packs"][i]
	if pk["sold"]:
		return _err("already opened")
	if not can_afford(pk["cost"]):
		return _err("not enough money")
	var spec: Array = PACK_SIZES[pk["id"]][pk["size"]]
	var choices := _pack_choices(pk["id"], spec[0])
	if choices.is_empty():
		return _err("nothing left to find in this Pack")
	money -= pk["cost"]
	_spent(pk["cost"])
	pk["sold"] = true
	_count_purchase()
	pack_open = {"id": pk["id"], "size": pk["size"], "choices": choices, "taken": [], "picks_left": spec[1]}
	for m in active_relics():
		m.on_pack_open({"run": self})
	return {"ok": true, "choices": choices}


func _pack_choices(kind: String, n: int) -> Array:
	if kind == "tile_p":
		var cells := []
		for k in n:
			cells.append(_roll_cell_special())
		return cells
	var pool: Array
	if kind == "orbit_p":
		pool = catalog["celestials"].map(func(c): return c["id"])
	elif kind == "toolkit_p":
		pool = tool_pool()
		pool.sort()
		if params.get("anomaly_in_toolkit", false):
			# Anomaly Detector: each choice has a 1 in 5 chance to be an Anomaly instead.
			var anos: Array = Anomalies.pool(self)
			rng.shuffle("pack", pool)
			var mixed := []
			for t in pool.slice(0, n):
				mixed.append(rng.pick("pack", anos) if rng.chance("omen", 5) else t)
			pool = mixed
	elif kind == "anomaly_p":
		pool = Anomalies.pool(self)
	else:
		var banned: Array = trial_rule("banned_relics", [])
		var owned: Array = [] if dupes_allowed() else modifiers.map(func(m): return m.id)
		pool = catalog["modifiers"].filter(func(e): return Registry.is_implemented("modifiers", e["id"]) and relic_allowed(e["id"]) and RARITY_WEIGHT.has(e["rarity"]) and not owned.has(e["id"]) and not banned.has(e["id"])).map(func(e): return e["id"])
	pool = pool.duplicate()
	var out := []
	if kind == "orbit_p" and params.get("parallax", false):
		# Parallax: the Upgrade for the most played Pattern is always among the choices.
		var best := ""
		var most := 0
		for k in stats:
			if str(k).begins_with("played_") and int(stats[k]) > most:
				most = int(stats[k])
				best = "planet_" + str(k).trim_prefix("played_")
		if best != "" and pool.has(best):
			out.append(best)
			pool.erase(best)
	rng.shuffle("pack", pool)
	for id in pool:
		if out.size() >= n:
			break
		out.append(id)
	# Rare hidden cards (the reference's The Soul and Black Hole): each choice has a 0.3% chance
	# to be Genius (Toolkit and Anomaly Packs) or Singularity (Orbit and Anomaly Packs).
	for j in out.size():
		if kind in ["toolkit_p", "anomaly_p"] and not out.has("genius") and rng.randf_in("soul") > 0.997 and not trial_rule("banned_anomalies", []).has("genius"):
			out[j] = "genius"
		elif kind in ["orbit_p", "anomaly_p"] and not out.has("singularity") and rng.randf_in("soul") > 0.997:
			out[j] = "singularity"
	return out


## A Cell Pack choice, in the reference's Standard Pack proportions: a coating 40% of the time,
## a finish at twice the shop rate (never Inverse), a mark 20%; a choice is never plain (a
## coating is given when nothing else came up).
func _roll_cell_special() -> Dictionary:
	var sp := {}
	if rng.randf_in("cellpack") > 0.6:
		sp["coating"] = rng.pick("cellpack", CELL_COATINGS)
	var roll: float = rng.randf_in("cellpack")
	if roll > 0.988:
		sp["finish"] = "fractal"
	elif roll > 0.96:
		sp["finish"] = "prismatic"
	elif roll > 0.92:
		sp["finish"] = "etched"
	if rng.randf_in("cellpack") > 0.8:
		sp["mark"] = rng.pick("cellpack", CELL_MARKS)
	if sp.is_empty():
		sp["coating"] = rng.pick("cellpack", CELL_COATINGS)
	return sp


## Puts one collected special on a random empty cell of the current grid (no digit, no special
## yet). Returns the cell, or (-1, -1) when the grid has no room.
func _place_cell_special(sp: Dictionary) -> Vector2i:
	if grid == null:
		return Vector2i(-1, -1)
	var ok := func(c): return not grid.specials.has(c) and not grid.tiles.has(c) and not entries.has(c)
	var free: Array = grid.visible_cells().filter(ok)       # where the player can see it
	if free.is_empty():
		free = grid.white_cells().filter(ok)
	if free.is_empty():
		return Vector2i(-1, -1)
	free.sort()
	var c: Vector2i = rng.pick("cellpack", free)
	grid.specials[c] = sp.duplicate()
	_best_cache = {}
	note_special_added(1)
	return c


## Take choice j: an Upgrade levels its hand at once; a Relic needs a free slot.
func pick_from_pack(j: int) -> Dictionary:
	if pack_open.is_empty():
		return _err("no Pack open")
	var choices: Array = pack_open["choices"]
	if j < 0 or j >= choices.size() or pack_open["taken"].has(j):
		return _err("not available")
	if pack_open["id"] == "tile_p":
		# A special cell joins the collection: on the grid now and on every new grid.
		var sp: Dictionary = choices[j]
		cell_specials.append(sp.duplicate())
		var placed := _place_cell_special(sp)
		pack_open["taken"].append(j)
		pack_open["picks_left"] -= 1
		var co := {"ok": true, "cell": sp, "placed": placed != Vector2i(-1, -1)}
		if pack_open["picks_left"] <= 0:
			pack_open = {}
			co["closed"] = true
		return co
	var id: String = choices[j]
	var out := {"ok": true, "id": id}
	if Anomalies.is_ready(id) and pack_open["id"] != "anomaly_p" and not Tools.needs_targets(id):
		# Genius or Singularity found in another Pack: used at once.
		var saved := pack_open
		pack_open = {}
		var ar: Dictionary = Tools.use(self, id, [])
		pack_open = saved
		if not ar.get("ok", false):
			return ar
		out.merge(ar)
	elif pack_open["id"] == "orbit_p":
		var key := celestial_key(id)
		levels[key] = levels.get(key, 1) + 1
		_note_upgrade(id)
		out["levelled"] = key
		last_consumable = {"id": id, "kind": "celestial"}
	elif pack_open["id"] == "toolkit_p" or pack_open["id"] == "anomaly_p":
		# A Tool or Anomaly that needs the grid is kept to use in a Challenge; others act now.
		var ckind := "anomaly" if Anomalies.is_ready(id) else "tool"
		if Tools.needs_targets(id):
			if not cons_room():
				return _err("no free slot")
			consumables.append({"id": id, "kind": ckind})
			out["kept"] = true
		else:
			var saved_pack := pack_open
			pack_open = {}        # Tools.use and use_consumable refuse while a Pack is open
			var tr: Dictionary = Tools.use(self, id, [])
			pack_open = saved_pack
			if not tr.get("ok", false):
				return tr
			note_use(id)
			if ckind == "tool":
				stats["tools_used"] = stats.get("tools_used", 0) + 1
			if ckind == "tool" and id != "recall":
				last_consumable = {"id": id, "kind": "tool"}
			out.merge(tr)
	else:
		if not relic_room():
			return _err("no free Relic slot")
		var m = Registry.make("modifiers", entry("modifiers", id))
		if trial_rule("all_constant", false):
			m.state["constant"] = true
		modifiers.append(m)
		relic_added(m)
	pack_open["taken"].append(j)
	pack_open["picks_left"] -= 1
	if pack_open["picks_left"] <= 0:
		pack_open = {}
		out["closed"] = true
	return out


func skip_pack() -> Dictionary:
	if pack_open.is_empty():
		return _err("no Pack open")
	pack_open = {}
	for m in active_relics():
		m.on_pack_skip({"run": self})
	return {"ok": true}


func leave_shop() -> Dictionary:
	if not pack_open.is_empty():
		return _err("finish the Pack first")
	if phase != "shop":
		return _err("not in the shop")
	for m in active_relics():
		m.on_shop_leave({"run": self})
	blind += 1
	if blind > 2:
		blind = 0
		ante += 1
		boss_rerolls_used = 0
		if ante > WIN_ANTE and not won:
			won = true
			phase = "won"
			return {"ok": true, "won": true}
		choose_boss()
		roll_blind_lemmas()
		skipped = []
	roll_chaos()
	phase = "blind_select"
	var ev: Array = Lemmas.fire(self, "select")
	lemma_events += ev
	return {"ok": true, "events": ev}


## After a win: keep going in Endless mode.
## One more try at a lost Challenge, with extra Plays and Rewrites. Not in Trials (fixed rules),
## nor when the grid has no lines left to play.
func can_continue() -> bool:
	return phase == "lost" and trial_id == "" and grid != null and not open_lines().is_empty()


func continue_lost(plays: int, rewrites: int) -> Dictionary:
	if not can_continue():
		return _err("this run cannot go on")
	rules["plays"] += plays            # so Plays used so far are still counted right
	rules["rewrites"] += rewrites
	plays_left += plays
	rewrites_left += rewrites
	stats.erase("defeated_by")
	phase = "round"
	return {"ok": true}


func continue_endless() -> void:
	if phase == "won":
		choose_boss()
		roll_blind_lemmas()
		skipped = []
		roll_chaos()
		phase = "blind_select"


func _err(msg: String) -> Dictionary:
	return {"ok": false, "error": msg}


# ── Save ────────────────────────────────────────────────────────────────────────

func to_dict() -> Dictionary:
	var d := {
		"version": 2, "seed": seed_text, "seeded": seeded, "bag_id": bag_id, "phase": phase, "ante": ante, "blind": blind,
		"money": money, "params": params, "levels": levels, "allowed_digits": allowed_digits,
		"modifiers": modifiers.map(func(m): return {"id": m.id, "state": m.state}),
		"consumables": consumables, "boss_used": boss_used, "boss_id": boss_id, "stats": stats, "won": won,
		"rng": rng.save(), "shop": shop, "last_cash_out": last_cash_out,
		"trial_id": trial_id, "trial_state": trial_state,
		"theorems": theorems, "pack_open": pack_open, "boss_rerolls_used": boss_rerolls_used,
		"chaos_id": chaos_id, "last_consumable": last_consumable,
		"lemmas": lemmas, "blind_lemmas": blind_lemmas, "next_line": next_line, "boss_state": boss_state, "rigor": rigor, "locked": locked, "skipped": skipped, "cell_specials": cell_specials,
	}
	if grid:
		var ent := []
		for c in entries:
			ent.append([c.x, c.y, entries[c]])
		d["round"] = {"grid": grid.to_dict(), "entries": ent, "plays_left": plays_left,
			"rewrites_left": rewrites_left, "score": score, "requirement": requirement, "rules": rules,
			"round_patterns": round_patterns, "completion_paid": completion_paid, "grid_ante": grid_ante,
			"boss_off": boss_off, "rewrites_this_round": rewrites_this_round}
	return d


static func from_dict(cat: Dictionary, d: Dictionary):
	var r = load("res://core/run.gd").new()
	r.catalog = cat
	r.scoring = Scoring.new(cat)
	r.seed_text = d["seed"]
	r.seeded = bool(d.get("seeded", false))
	r.rng = Rng.load_from(d["rng"])
	r.bag_id = d["bag_id"]
	r.bag = Registry.make("bags", r.entry("bags", r.bag_id))
	r.phase = d["phase"]
	r.ante = int(d["ante"])
	r.blind = int(d["blind"])
	r.money = int(d["money"])
	var saved_params: Dictionary = _ints(d["params"])
	for k in saved_params:
		r.params[k] = saved_params[k]   # keys added since the save keep their defaults
	r.params["req_mult"] = float(r.params["req_mult"])
	r.params["price_mult"] = float(r.params["price_mult"])
	r.params["near_mult"] = float(r.params.get("near_mult", 1.0))
	r.levels = _ints(d["levels"])
	r.allowed_digits = d.get("allowed_digits", ALL_DIGITS).map(func(x): return int(x))
	for m in d["modifiers"]:
		var e = Registry.make("modifiers", r.entry("modifiers", m["id"]))
		e.state = _deep_ints(m["state"])
		r.modifiers.append(e)
	r.consumables = d["consumables"]
	r.boss_used = _ints(d["boss_used"])
	r.boss_id = d["boss_id"]
	r.boss = Registry.make("bosses", r.entry("bosses", r.boss_id))
	r.stats = _ints(d["stats"])
	if r.stats.get("used") is Dictionary:
		r.stats["used"] = _ints(r.stats["used"])   # item usage counts (Stats screen)
	r.won = d["won"]
	r.trial_id = d.get("trial_id", "")
	r.theorems = d.get("theorems", [])
	r.pack_open = _deep_ints(d.get("pack_open", {}))
	r.boss_rerolls_used = int(d.get("boss_rerolls_used", 0))
	r.chaos_id = d.get("chaos_id", "")
	r.last_consumable = d.get("last_consumable", {})
	r.lemmas = d.get("lemmas", [])
	r.next_line = _deep_ints(d.get("next_line", {}))
	r.rigor = int(d.get("rigor", 1))
	r.locked = d.get("locked", [])
	r.boss_state = _deep_ints(d.get("boss_state", {}))
	r.blind_lemmas = d.get("blind_lemmas", [])
	r.skipped = d.get("skipped", []).map(func(x): return int(x))
	r.cell_specials = d.get("cell_specials", [])
	if r.blind_lemmas.size() < 2:      # saves from before Lemmas
		r.blind_lemmas = [Lemmas.roll(r), Lemmas.roll(r)]
	if r.chaos_id != "":
		r.chaos = Registry.make("bosses", r.entry("bosses", r.chaos_id))
	r.trial_state = _deep_ints(d.get("trial_state", {}))
	r.shop = _deep_ints(d["shop"])
	for k in ["packs", "theorem", "theorem_ante"]:   # saves from before Theorems and Packs
		if not r.shop.has(k):
			r.shop[k] = {"packs": [], "theorem": {}, "theorem_ante": 0}[k]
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
		r.boss_off = bool(rd.get("boss_off", false))
		r.rewrites_this_round = int(rd.get("rewrites_this_round", 0))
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
