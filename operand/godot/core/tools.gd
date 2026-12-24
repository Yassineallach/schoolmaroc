## Tools (the reference's Tarot cards): what each needs as targets and what it does.
## docs/03-catalog.md, "Tools"; docs/02-design.md §9.
##
## Target kinds (chosen on the grid before Apply):
##   none     used at once, anywhere (shop, Challenge select, round)
##   cells    white cells that still belong to an open line (for coatings)
##   digits   pending digits (written, not yet submitted)
##   locked   locked digits (scored)
##   lines    unplayed lines
##   pair     exactly 2 cells: the first takes the special property of the second
## Tools that need targets can only be used in a round, where the grid is on screen.
extends RefCounted

const Registry = preload("res://content/registry.gd")
const Anomalies = preload("res://core/anomalies.gd")
const SHOP_RARITIES := ["common", "uncommon", "rare"]

## id → [target kind, min targets, max targets]
const SPEC := {
	"recall": ["none", 0, 0],
	"probability": ["cells", 1, 2],
	"star_chart": ["none", 0, 0],
	"charge": ["cells", 1, 2],
	"toolbox": ["none", 0, 0],
	"weight": ["cells", 1, 2],
	"iron": ["cells", 1, 1],
	"crystal": ["cells", 1, 1],
	"doubling_time": ["none", 0, 0],
	"coin_flip": ["none", 0, 0],
	"increment_tool": ["digits", 1, 2],
	"erase": ["locked", 1, 2],
	"copy": ["pair", 2, 2],
	"liquidate": ["none", 0, 0],
	"gild": ["cells", 1, 1],
	"nullify": ["cells", 1, 1],
	"double": ["digits", 1, 2],
	"halve": ["digits", 1, 2],
	"complement": ["digits", 1, 3],
	"decrement": ["digits", 1, 2],
	"construct": ["none", 0, 0],
	"retarget": ["lines", 1, 1],
	"swap_targets": ["lines", 2, 2],
	"lift": ["locked", 1, 1],
	"variable": ["cells", 1, 1],
	"parenthesis": ["none", 0, 0],
	"rounding": ["none", 0, 0],
}

const COATING := {"probability": "probable", "charge": "charged", "weight": "weighted",
	"iron": "iron_c", "crystal": "crystal_c", "gild": "gilded", "nullify": "zero", "variable": "variable_c"}
const FINISHES := ["etched", "prismatic", "fractal"]


static func is_ready(id: String) -> bool:
	return SPEC.has(id)


## [kind, min, max] for a Tool or an Anomaly (they share the targeting screen).
static func spec(id: String) -> Array:
	return SPEC.get(id, Anomalies.SPEC.get(id, ["none", 0, 0]))


static func target_kind(id: String) -> String:
	return spec(id)[0]


## Needs the grid on screen: targets to choose, or a change to the current Challenge.
static func needs_targets(id: String) -> bool:
	return target_kind(id) != "none"


## Has targets to choose (the choosing banner); "round" items act at once in a Challenge.
static func chooses_targets(id: String) -> bool:
	return not target_kind(id) in ["none", "round"]


## Is `t` (a cell Vector2i, or a line index for "lines") a valid target for this Tool now?
static func valid_target(run, id: String, t) -> bool:
	var g = run.grid
	if g == null or run.phase != "round":
		return false
	match target_kind(id):
		"cells", "pair":
			return t is Vector2i and not g.is_block(t) and g.lines_at(t).any(func(li): return g.is_open(li))
		"special":
			return t is Vector2i and not g.is_block(t) and not g.specials.get(t, {}).is_empty()
		"digits":
			return t is Vector2i and run.entries.has(t)
		"locked":
			return t is Vector2i and g.tiles.has(t)
		"lines":
			return t is int and t >= 0 and t < g.lines.size() and g.is_open(t)
	return false


## Checks the targets, then applies the Tool. Returns {"ok", …} or an error; on an error
## nothing has changed.
static func use(run, id: String, targets: Array) -> Dictionary:
	var anomaly := Anomalies.is_ready(id)
	if not is_ready(id) and not anomaly:
		return {"ok": false, "error": "this item is not ready yet"}
	var sp: Array = spec(id)
	var kind: String = sp[0]
	if kind != "none":
		if run.phase != "round":
			return {"ok": false, "error": "use it during a Challenge, on the grid"}
		if targets.size() < sp[1] or targets.size() > sp[2]:
			return {"ok": false, "error": "choose %s" % (str(sp[1]) if sp[1] == sp[2] else "%d to %d" % [sp[1], sp[2]])}
		var seen := {}
		for t in targets:
			if seen.has(t) or not valid_target(run, id, t):
				return {"ok": false, "error": "not a valid choice"}
			seen[t] = true
	if anomaly:
		return Anomalies.use(run, id, targets)
	match kind:
		"none":
			return _use_plain(run, id)
		"cells":
			for c in targets:
				var cell_sp: Dictionary = run.grid.specials.get(c, {}).duplicate()
				cell_sp["coating"] = COATING[id]
				run.grid.specials[c] = cell_sp
			run._best_cache = {}
			return {"ok": true, "cells": targets}
		"pair":
			var from: Dictionary = run.grid.specials.get(targets[1], {})
			if from.is_empty():
				return {"ok": false, "error": "the second cell has nothing to copy"}
			run.grid.specials[targets[0]] = from.duplicate()
			run._best_cache = {}
			return {"ok": true, "cells": targets}
		"digits":
			return _change_digits(run, id, targets)
		"locked":
			for c in targets:
				var v := int(run.grid.tiles[c]["value"])
				run.grid.tiles.erase(c)
				if id == "lift":
					run.entries[c] = v       # stays written, now changeable
				else:
					run.note_erased([v], "item")
			run._best_cache = {}
			return {"ok": true, "cells": targets}
		"lines":
			return _change_targets(run, id, targets)
	return {"ok": false, "error": "unknown Tool"}


static func _new_digit(id: String, d: int) -> int:
	match id:
		"increment_tool": return 1 if d == 9 else d + 1
		"decrement": return 9 if d == 1 else d - 1
		"double": return d * 2 if d <= 4 else -1
		"halve": return d / 2 if d % 2 == 0 else -1
		"complement": return 10 - d
	return d


## Changes pending digits; refuses when a result is not allowed or repeats a digit in a line.
static func _change_digits(run, id: String, cells: Array) -> Dictionary:
	var before := {}
	for c in cells:
		before[c] = run.entries[c]
	for c in cells:
		var nd := _new_digit(id, before[c])
		if nd < 0:
			_restore(run, before)
			return {"ok": false, "error": "%d cannot be %s" % [before[c], {"double": "doubled (only 1–4)", "halve": "halved (only even digits)"}.get(id, "changed")]}
		if not run.rules["digits"].has(nd):
			_restore(run, before)
			return {"ok": false, "error": "%d is not allowed in this Challenge" % nd}
		run.entries[c] = nd
	for c in cells:
		for li in run.grid.lines_at(c):
			var vals := []
			for o in run.grid.lines[li]["cells"]:
				var d: int = run.digit_at(o)
				if d >= 0:
					if vals.has(d):
						_restore(run, before)
						return {"ok": false, "error": "that would repeat %d in a line" % d}
					vals.append(d)
	run._best_cache = {}
	return {"ok": true, "cells": cells}


static func _restore(run, before: Dictionary) -> void:
	for c in before:
		run.entries[c] = before[c]


static func _change_targets(run, id: String, lines: Array) -> Dictionary:
	var g = run.grid
	if id == "retarget":
		g.rewrite_target(run.rng, lines[0])
		run._best_cache = {}
		return {"ok": true, "lines": lines}
	var a: int = lines[0]
	var b: int = lines[1]
	if g.lines[a]["cells"].size() != g.lines[b]["cells"].size():
		return {"ok": false, "error": "choose two lines of the same length"}
	var ta: int = g.lines[a]["target"]
	g.lines[a]["target"] = g.lines[b]["target"]
	g.lines[b]["target"] = ta
	if not g.line_playable(a) or not g.line_playable(b):
		g.lines[b]["target"] = g.lines[a]["target"]
		g.lines[a]["target"] = ta
		return {"ok": false, "error": "the digits already locked in make that swap impossible"}
	run._best_cache = {}
	return {"ok": true, "lines": lines}


## Tools that act at once, with no targets.
static func _use_plain(run, id: String) -> Dictionary:
	match id:
		"recall":
			var last: Dictionary = run.last_consumable
			if last.is_empty():
				return {"ok": false, "error": "no Tool or Upgrade used yet this run"}
			if not run.cons_room():
				return {"ok": false, "error": "no free slot"}
			run.consumables.append(last.duplicate())
			return {"ok": true, "created": [last["id"]]}
		"star_chart", "toolbox":
			var made := []
			for k in 2:
				if not run.cons_room():
					break
				var c: Dictionary
				if id == "star_chart":
					c = {"id": run.rng.pick("tool", run.catalog["celestials"])["id"], "kind": "celestial"}
				else:
					var pool: Array = run.tool_pool().filter(func(t): return t != "toolbox")
					pool.sort()
					c = {"id": run.rng.pick("tool", pool), "kind": "tool"}
				run.consumables.append(c)
				made.append(c["id"])
			if made.is_empty():
				return {"ok": false, "error": "no free slot"}
			return {"ok": true, "created": made}
		"parenthesis":
			run.next_line["brackets"] = maxi(1, int(run.next_line.get("brackets", 0)))
			return {"ok": true, "note": "Your next line may use one pair of parentheses"}
		"rounding":
			run.next_line["tol"] = 2
			return {"ok": true, "note": "Your next line counts within ±2 of its target"}
		"doubling_time":
			var gain: int = clampi(run.money, 0, 8)
			run.money += gain
			return {"ok": true, "dollars": gain}
		"coin_flip":
			var plain: Array = run.modifiers.filter(func(m): return m.state.get("finish", "") == "")
			if plain.is_empty():
				return {"ok": false, "error": "every Relic already has a finish"}
			if run.rng.chance("tool", 4, run.prob_mult()):
				var m = run.rng.pick("tool", plain)
				m.state["finish"] = run.rng.pick("tool", FINISHES)
				return {"ok": true, "finish": m.state["finish"], "relic": m.id}
			return {"ok": true, "nope": true}
		"liquidate":
			var total := 0
			for m in run.modifiers:
				total += run.sell_value(m)
			var gain: int = mini(total, 50)
			run.money += gain
			return {"ok": true, "dollars": gain}
		"construct":
			if not run.relic_room():
				return {"ok": false, "error": "no free Relic slot"}
			var owned: Array = run.modifiers.map(func(m): return m.id)
			var pool: Array = run.catalog["modifiers"].filter(func(e): return Registry.is_implemented("modifiers", e["id"]) and run.relic_allowed(e["id"]) and not owned.has(e["id"]) and SHOP_RARITIES.has(e["rarity"]) and not run.trial_rule("banned_relics", []).has(e["id"]))
			if pool.is_empty():
				return {"ok": false, "error": "no Relic left to create"}
			var e: Dictionary = run.rng.pick("tool", pool)
			var m = Registry.make("modifiers", e)
			if run.trial_rule("all_constant", false):
				m.state["constant"] = true
			run.modifiers.append(m)
			run.relic_added(m)
			return {"ok": true, "created": [e["id"]]}
	return {"ok": false, "error": "unknown Tool"}
