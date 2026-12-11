## Line scoring pipeline (docs/02-design.md §8). Order confirmed against the reference:
##   before_line → base from Pattern + Form levels → Boss modify_base →
##   tiles in reading order (with retriggers): tile effects, then each Modifier's on_tile_scored →
##   held tiles (with retriggers) → each Modifier: finish +, on_line_scored, finish × →
##   Boss and Bag final_step → floor(chips × mult) → after_line.
## Pure logic: returns totals plus an event list the UI plays back as animation.
extends RefCounted

const Hands = preload("res://core/hands.gd")

var hands: Hands


func _init(catalog: Dictionary) -> void:
	hands = Hands.new(catalog)


## A tile is an int (its digit) or a Dictionary {value, coating?, finish?, mark?}.
static func tile_dict(t) -> Dictionary:
	return t if t is Dictionary else {"value": int(t)}


## Levelled base values for a hand definition.
static func levelled(def: Dictionary, level: int) -> Dictionary:
	var l: int = max(level, 1) - 1
	return {"chips": int(def["chips"]) + l * int(def["lvl_chips"]), "mult": int(def["mult"]) + l * int(def["lvl_mult"])}


## Variable cells count as every digit for Patterns: each tries 1–9 and the best Pattern wins
## (up to two Variable cells are searched; more stay as written).
func _detect_with_wild(tiles: Array, digits: Array, opts: Dictionary) -> Dictionary:
	var scored: Array = tiles.filter(func(t): return t.get("coating", "") != "zero")
	var wild := []
	for i in scored.size():
		if scored[i].get("coating", "") == "variable_c" and wild.size() < 2:
			wild.append(i)
	var best := hands.detect_pattern(digits, opts)
	if wild.is_empty():
		return best
	var trial := digits.duplicate()
	for a in range(1, 10):
		for b in (range(1, 10) if wild.size() > 1 else [0]):
			trial[wild[0]] = a
			if wild.size() > 1:
				trial[wild[1]] = b
			var p := hands.detect_pattern(trial, opts)
			if hands.rank_of(p["pattern"]) > hands.rank_of(best["pattern"]):
				best = p
	return best


static func _with_pattern(analysis: Dictionary, pat: Dictionary) -> Dictionary:
	if analysis["pattern"] != pat["pattern"]:
		analysis["pattern"] = pat["pattern"]
		analysis["contains"] = pat["contains"].filter(func(id): return id != pat["pattern"] and id != "scatter")
	return analysis


## line: {"tiles": [...], "ops": [...], "held": [...]}; levels: {"pattern:<id>"|"form:<id>": int}
## mods: Array of Effect (left to right). boss and bag: Effect or null. run: shared run data.
## The context every hook receives: hand classification plus the line's tiles.
func make_ctx(line: Dictionary, run := {}, rng = null) -> Dictionary:
	var tiles: Array = line["tiles"].map(tile_dict)
	var held: Array = line.get("held", []).map(tile_dict)
	var ops: Array = line["ops"]
	var digits: Array = tiles.filter(func(t): return t.get("coating", "") != "zero").map(func(t): return int(t["value"]))
	var opts := {"tolerance": run.get("tolerance", false), "step_skip": run.get("step_skip", false)}
	var pat := _detect_with_wild(tiles, digits, opts)
	return {
		"pattern": pat["pattern"], "contains": pat["contains"], "form": hands.detect_form(ops, run.get("smear", false), opts["tolerance"]),
		"analysis": _with_pattern(hands.analyze(digits, ops, run.get("smear", false), opts), pat),
		"digits": digits, "ops": ops, "tiles": tiles, "held": held, "run": run, "rng": rng,
		"tile": -1, "tile_index": -1, "tile_data": {},
	}


func score_line(line: Dictionary, levels := {}, mods := [], boss = null, bag = null, run := {}, rng = null) -> Dictionary:
	var ctx := make_ctx(line, run, rng)
	ctx["mods"] = mods
	var tiles: Array = ctx["tiles"] + line.get("extra", []).map(tile_dict)   # extra: Adjacency's cells
	var held: Array = ctx["held"]
	var pat := {"pattern": ctx["pattern"]}
	var form: String = ctx["form"]
	var events: Array = []
	var dollars := 0

	for m in mods:
		_apply(m.before_line(ctx), {"chips": 0, "mult": 0}, events, m.id)

	var pb := levelled(hands.pattern_def(pat["pattern"]), levels.get("pattern:" + pat["pattern"], 1))
	var base_form: String = boss.swap_form(form) if boss else form
	var fb := levelled(hands.form_def(base_form), levels.get("form:" + base_form, 1))
	var t := {"chips": pb["chips"] + fb["chips"], "mult": pb["mult"] + fb["mult"]}
	events.append({"source": "base", "chips": t["chips"], "mult": t["mult"]})
	var base := {"chips": t["chips"], "mult": t["mult"], "pattern_chips": pb["chips"], "pattern_mult": pb["mult"],
		"form_chips": fb["chips"], "form_mult": fb["mult"]}
	if boss:
		boss.modify_base(ctx, t)
		_adjusted(t, base, events, "boss:" + boss.id)

	# Scored tiles, in reading order
	for i in tiles.size():
		var td: Dictionary = tiles[i]
		ctx["tile"] = int(td["value"]); ctx["tile_index"] = i; ctx["tile_data"] = td
		if boss and boss.debuff_tile(ctx):
			events.append({"source": "debuffed", "tile": i})   # this cell scores nothing
			continue
		var reps := 1 + (1 if td.get("mark", "") == "echo_m" else 0)
		if run.get("double_digits", []).has(int(td["value"])):
			reps += 1                       # a Trial: these digits score twice
		for m in mods:
			reps += m.on_tile_repeat(ctx)
		for r in reps:
			var effs: Array = [[{"chips": _digit_chips(td)}, "tile"], [_coating(td), "coating"]]
			if td.get("coating", "") == "probable" and rng:
				# Probable: 1 in 5 for +20 Mult, 1 in 15 for $20, rolled each time it scores.
				var pe := {}
				var pm: float = float(run.get("prob", 1.0))
				if rng.chance("probable", 5, pm):
					pe["mult"] = 20
				if rng.chance("probable", 15, pm):
					pe["dollars"] = 20
				if not pe.is_empty():
					for m in mods:
						m.on_probable_hit()
				effs.append([pe, "coating"])
			for m in mods:
				effs.append([m.on_tile_scored(ctx), m.id])
			for e in effs:
				dollars += _apply(e[0], t, events, e[1], i)
			dollars += _apply(_finish(td.get("finish", "")), t, events, "finish", i)

	# Held tiles
	for i in held.size():
		var hd: Dictionary = held[i]
		ctx["tile"] = int(hd["value"]); ctx["tile_index"] = i; ctx["tile_data"] = hd
		if boss and boss.debuff_tile(ctx):
			continue
		var reps := 1 + (1 if hd.get("mark", "") == "echo_m" else 0)
		for m in mods:
			reps += m.on_held_repeat(ctx)
		for r in reps:
			var effs: Array = [[_held_own(hd), "held"]]
			for m in mods:
				effs.append([m.on_held(ctx), m.id])
			for e in effs:
				dollars += _apply(e[0], t, events, e[1], i, true)

	# Celestial Mechanics: each Upgrade kept for this Pattern or Form gives ×1.5 Mult
	for key in run.get("kept_upgrades", []):
		if key == "pattern:" + pat["pattern"] or key == "form:" + form:
			dollars += _apply({"x_mult": 1.5}, t, events, "upgrade")
	# Modifiers, left to right; a Modifier's finish wraps its own effect
	ctx["tile"] = -1; ctx["tile_index"] = -1; ctx["tile_data"] = {}
	for m in mods:
		var fin: Dictionary = _finish(m.state.get("finish", ""))
		dollars += _apply({"chips": fin.get("chips", 0), "mult": fin.get("mult", 0)}, t, events, m.id + ":finish")
		dollars += _apply(m.on_line_scored(ctx), t, events, m.id)
		if fin.has("x_mult"):
			dollars += _apply({"x_mult": fin["x_mult"]}, t, events, m.id + ":finish")

	var cap: int = int(run.get("chips_cap", -1))
	if cap >= 0 and t["chips"] > cap:
		events.append({"source": "cap", "chips_to": cap, "mult_to": t["mult"], "chips_from": t["chips"], "mult_from": t["mult"]})
		t["chips"] = maxi(cap, 0)        # Bounded Above: Chips never exceed your money
	var nm: float = float(run.get("near_mult", 1.0))
	if nm != 1.0:
		# A near miss (Estimation): the whole line scores less.
		dollars += _apply({"x_mult": nm}, t, events, "near")
	if boss:
		var before := t.duplicate()
		boss.final_step(ctx, t)
		_adjusted(t, before, events, "boss:" + boss.id)
	if bag:
		var before := t.duplicate()
		bag.final_step(ctx, t)
		_adjusted(t, before, events, "rule:" + bag.id)
	var score := int(floor(float(t["chips"]) * float(t["mult"])))
	for m in mods:
		m.after_line(ctx)
	return {"chips": t["chips"], "mult": t["mult"], "score": score, "dollars": dollars,
		"pattern": pat["pattern"], "form": form, "events": events, "base": base,
		"contains": ctx["analysis"]["contains"], "analysis": ctx["analysis"]}


## Records a Boss or Rule Variant change to the running totals as an event that sets them.
func _adjusted(t: Dictionary, before: Dictionary, events: Array, source: String) -> void:
	if t["chips"] != before["chips"] or t["mult"] != before["mult"]:
		events.append({"source": source, "chips_to": t["chips"], "mult_to": t["mult"],
			"chips_from": before["chips"], "mult_from": before["mult"]})


## Applies one effect in the fixed order chips → mult → dollars → x_mult. Returns dollars earned.
func _apply(e: Dictionary, t: Dictionary, events: Array, source: String, tile_index := -1, held := false) -> int:
	if e.is_empty():
		return 0
	var applied := {}
	if e.get("chips", 0) != 0:
		t["chips"] += e["chips"]; applied["chips"] = e["chips"]
	if e.get("mult", 0) != 0:
		t["mult"] += e["mult"]; applied["mult"] = e["mult"]
	var d: int = e.get("dollars", 0)
	if d != 0:
		applied["dollars"] = d
	if e.has("x_mult") and e["x_mult"] != 1.0:
		t["mult"] *= e["x_mult"]; applied["x_mult"] = e["x_mult"]
	if not applied.is_empty():
		applied["source"] = source
		if tile_index >= 0:
			applied["tile_index"] = tile_index
			applied["held"] = held
		events.append(applied)
	return d


## A scored tile's own contribution: its value as Chips plus its coating.
static func _tile_own(td: Dictionary) -> Dictionary:
	var e := _coating(td)
	e["chips"] = e.get("chips", 0) + _digit_chips(td)
	return e


## A digit scores its own value as Chips; a Zero cell's digit counts as 0.
static func _digit_chips(td: Dictionary) -> int:
	return 0 if td.get("coating", "") == "zero" else int(td["value"])


## A special cell's coating and mark when its digit scores (the digit's own Chips are separate).
static func _coating(td: Dictionary) -> Dictionary:
	var e := {}
	match td.get("coating", ""):
		"weighted": e["chips"] = 30
		"charged": e["mult"] = 4
		"crystal_c": e["x_mult"] = 2.0  # destruction chance is applied by the round, not here
		"zero": e["chips"] = 50
	if td.get("mark", "") == "gold_m":
		e["dollars"] = 3
	return e


## A held tile's contribution (only some coatings act while held).
static func _held_own(td: Dictionary) -> Dictionary:
	return {"x_mult": 1.5} if td.get("coating", "") == "iron_c" else {}


static func _finish(f: String) -> Dictionary:
	match f:
		"etched": return {"chips": 50}
		"prismatic": return {"mult": 10}
		"fractal": return {"x_mult": 1.5}
	return {}
