## Anomalies (the reference's Spectral cards): rare, strong one-use items.
## docs/03-catalog.md, "Anomalies"; docs/02-design.md §9, Anomalies.
##
## Target kinds work like Tools (core/tools.gd reads this SPEC too, so one targeting screen
## serves both):
##   none     used at once, anywhere
##   round    no targets, but only during a Challenge (they change the grid)
##   cells    1 white cell of an open line (for marks and finishes)
##   special  1 cell that has a special property (Duplicate copies it)
extends RefCounted

const Registry = preload("res://content/registry.gd")

## id → [target kind, min targets, max targets]
const SPEC := {
	"prime_spawn": ["round", 0, 0],
	"unity": ["round", 0, 0],
	"composites": ["round", 0, 0],
	"gold_mark": ["cells", 1, 1],
	"finish": ["cells", 1, 1],
	"ruin": ["none", 0, 0],
	"mirror_field": ["round", 0, 0],
	"monad": ["round", 0, 0],
	"annihilate": ["round", 0, 0],
	"clone": ["none", 0, 0],
	"echo_mark": ["cells", 1, 1],
	"fractalize": ["none", 0, 0],
	"orbit_mark": ["cells", 1, 1],
	"insight_mark": ["cells", 1, 1],
	"duplicate": ["special", 1, 1],
	"singularity": ["none", 0, 0],
	"divide_by_zero": ["round", 0, 0],
	"negation": ["none", 0, 0],
	"genius": ["none", 0, 0],
}
## Never in the shop or an Anomaly Pack's normal pool: they turn up only as a rare 0.3% swap
## inside Packs (the reference's The Soul and Black Hole).
const HIDDEN := ["genius", "singularity"]

const MARK := {"gold_mark": "gold_m", "echo_mark": "echo_m", "orbit_mark": "orbit_m", "insight_mark": "insight_m"}
## Coatings an Anomaly can give (Variable waits on wildcard digits).
const COATINGS := ["weighted", "charged", "iron_c", "crystal_c", "gilded", "probable", "zero", "variable_c"]   # same as Run.CELL_COATINGS
const FINISHES := ["etched", "prismatic", "fractal"]


static func is_ready(id: String) -> bool:
	return SPEC.has(id)


## Anomalies that can be offered or created (never the hidden two; a Trial can ban some).
static func pool(run) -> Array:
	var banned: Array = run.trial_rule("banned_anomalies", [])
	var ids: Array = SPEC.keys().filter(func(a): return not HIDDEN.has(a) and not banned.has(a))
	ids.sort()
	return ids


## Empty cells of open lines: no digit, no special property yet.
static func _empty_cells(run) -> Array:
	var g = run.grid
	var out := []
	for c in g.white_cells():
		if g.tiles.has(c) or run.entries.has(c) or g.specials.has(c):
			continue
		if g.lines_at(c).any(func(li): return g.is_open(li)):
			out.append(c)
	out.sort()
	return out


static func _erase_random_pending(run) -> Array:
	var pend: Array = run.entries.keys()
	if pend.is_empty():
		return []
	pend.sort()
	var c: Vector2i = run.rng.pick("anomaly", pend)
	run.note_erased([run.entries[c]], "item")
	run.entries.erase(c)
	return [c]


## Gives `n` random empty cells a random Coating (and, for Unity, an Echo Mark).
static func _coat_random(run, n: int, echo := false) -> Array:
	var cells := _empty_cells(run)
	run.rng.shuffle("anomaly", cells)
	var done := []
	for c in cells.slice(0, n):
		var sp := {"coating": run.rng.pick("anomaly", COATINGS)}
		if echo:
			sp["mark"] = "echo_m"
		run.grid.specials[c] = sp
		done.append(c)
	run.note_special_added(done.size())
	return done


## Applies an Anomaly (targets already checked by Tools.use). Returns {"ok", …} or an error;
## on an error nothing has changed.
static func use(run, id: String, targets: Array) -> Dictionary:
	var g = run.grid
	match id:
		"prime_spawn", "unity", "composites":
			var erased := _erase_random_pending(run)
			var n: int = {"prime_spawn": 3, "unity": 2, "composites": 4}[id]
			var cells := _coat_random(run, n, id == "unity")
			run._best_cache = {}
			return {"ok": true, "cells": cells, "erased": erased}
		"gold_mark", "echo_mark", "orbit_mark", "insight_mark":
			var sp: Dictionary = g.specials.get(targets[0], {}).duplicate()
			sp["mark"] = MARK[id]
			g.specials[targets[0]] = sp
			run._best_cache = {}
			return {"ok": true, "cells": targets}
		"finish":
			var sp: Dictionary = g.specials.get(targets[0], {}).duplicate()
			sp["finish"] = run.rng.pick("anomaly", FINISHES)
			g.specials[targets[0]] = sp
			run._best_cache = {}
			return {"ok": true, "cells": targets, "finish": sp["finish"]}
		"duplicate":
			var src: Dictionary = g.specials[targets[0]]
			var cells := _empty_cells(run)
			if cells.is_empty():
				return {"ok": false, "error": "no empty cell left to copy onto"}
			run.rng.shuffle("anomaly", cells)
			var done := []
			for c in cells.slice(0, 2):
				g.specials[c] = src.duplicate()
				done.append(c)
			run.note_special_added(done.size())
			run._best_cache = {}
			return {"ok": true, "cells": done}
		"ruin":
			var r := _create_relic(run, "rare")
			if not r.get("ok", false):
				return r
			run.money = 0
			return r
		"clone", "fractalize":
			var pool: Array = run.modifiers.duplicate()
			if id == "fractalize":
				pool = pool.filter(func(m): return m.state.get("finish", "") == "")
			if pool.is_empty():
				return {"ok": false, "error": "no Relic to %s" % ("copy" if id == "clone" else "change")}
			var keep = run.rng.pick("anomaly", pool)
			var kept := [keep]
			for m in run.modifiers:
				if m != keep and run.is_constant(m):
					kept.append(m)      # Constant Relics cannot be destroyed
			var lost: int = run.modifiers.size() - kept.size()
			run.modifiers = run.modifiers.filter(func(m): return kept.has(m))
			if id == "fractalize":
				keep.state["finish"] = "fractal"
			else:
				var copy = Registry.make("modifiers", keep.data)
				copy.state = keep.state.duplicate(true)
				if copy.state.get("finish", "") == "inverse":
					copy.state.erase("finish")      # the reference never copies a Negative edition
				run.modifiers.insert(run.modifiers.find(keep) + 1, copy)
			return {"ok": true, "relic": keep.id, "destroyed": lost}
		"mirror_field":
			var Tools = load("res://core/tools.gd")
			var pend: Array = run.entries.keys()
			if pend.is_empty():
				return {"ok": false, "error": "no written digits to mirror"}
			return Tools._change_digits(run, "complement", pend)
		"monad":
			var d: int = run.rng.pick("anomaly", run.rules["digits"])
			var pend: Array = run.entries.keys()
			pend.sort()
			var cleared := []
			for c in pend:
				# A line can hold each digit once: a later repeat is cleared instead.
				var clash: bool = g.lines_at(c).any(func(li): return g.lines[li]["cells"].any(func(o): return o != c and run.digit_at(o) == d))
				if clash:
					run.note_erased([run.entries[c]], "item")
					run.entries.erase(c)
					cleared.append(c)
				else:
					run.entries[c] = d
			run.params["rewrites"] = maxi(0, run.params["rewrites"] - 1)
			run.rewrites_left = maxi(0, run.rewrites_left - 1)
			run._best_cache = {}
			return {"ok": true, "digit": d, "cleared": cleared}
		"annihilate":
			if run.plays_left <= 1:
				return {"ok": false, "error": "needs a Play to spare"}
			var n: int = run.entries.size()
			run.note_erased(run.entries.values(), "item")
			run.entries = {}
			run.plays_left -= 1
			run.money += 10
			run._best_cache = {}
			return {"ok": true, "dollars": 10, "erased": n}
		"negation":
			var plain: Array = run.modifiers.filter(func(m): return m.state.get("finish", "") == "")
			if plain.is_empty():
				return {"ok": false, "error": "no Relic without a finish"}
			var m = run.rng.pick("anomaly", plain)
			m.state["finish"] = "inverse"
			# −1 Rewrite per round, more each time (the reference's Ectoplasm: −1, then −2, …).
			var n: int = int(run.stats.get("negations", 0)) + 1
			run.stats["negations"] = n
			run.params["rewrites"] = maxi(0, run.params["rewrites"] - n)
			run.rewrites_left = maxi(0, run.rewrites_left - n)
			return {"ok": true, "finish": "inverse", "relic": m.id}
		"genius":
			return _create_relic(run, "legendary")
		"singularity":
			for p in run.catalog["patterns"]:
				run.levels["pattern:" + p["id"]] = run.levels.get("pattern:" + p["id"], 1) + 1
			for f in run.catalog["forms"]:
				run.levels["form:" + f["id"]] = run.levels.get("form:" + f["id"], 1) + 1
			return {"ok": true, "levelled": "all"}
		"divide_by_zero":
			run.replace_grid()
			run.plays_left += 1
			run.money -= 5
			run._best_cache = {}
			return {"ok": true, "dollars": -5, "new_grid": true}
	return {"ok": false, "error": "unknown Anomaly"}


static func _create_relic(run, rarity: String) -> Dictionary:
	if not run.relic_room():
		return {"ok": false, "error": "no free Relic slot"}
	var owned: Array = run.modifiers.map(func(m): return m.id)
	var banned: Array = run.trial_rule("banned_relics", [])
	var pool: Array = run.catalog["modifiers"].filter(func(e): return e["rarity"] == rarity and Registry.is_implemented("modifiers", e["id"]) and run.relic_allowed(e["id"]) and not owned.has(e["id"]) and not banned.has(e["id"]))
	if pool.is_empty():
		return {"ok": false, "error": "no %s Relic left to create" % rarity.capitalize()}
	var e: Dictionary = run.rng.pick("anomaly", pool)
	var m = Registry.make("modifiers", e)
	if run.trial_rule("all_constant", false):
		m.state["constant"] = true
	run.modifiers.append(m)
	run.relic_added(m)
	return {"ok": true, "created": [e["id"]]}
