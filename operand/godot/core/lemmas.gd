## Lemmas (the reference's Tags): the reward for skipping a Minor or Major Challenge.
## docs/03-catalog.md, "Lemmas"; docs/02-design.md §9, Lemmas.
##
## Each Ante offers one Lemma on the Minor Challenge and one on the Major (rolled when the Ante
## starts, so the player sees them before choosing). Skipping takes it. Held Lemmas wait for
## their moment ("when"), act once, and are gone:
##   now          as soon as it is taken
##   select       when the Challenge choice is shown (after a skip, after the shop); only the
##                first such Lemma acts each time
##   round_start  when the next Challenge starts
##   cash_out     at the cash out after a Boss
##   shop_start   when the shop opens, before it is stocked
##   shop_relic   replaces one Relic the shop stocks (also on rerolls)
##   shop_modify  changes one plain Relic the shop stocks (also on rerolls)
##   shop_theorem after the shop is stocked: an extra Theorem
##   shop_final   after the shop is stocked: everything free
##   lemma_added  when another Lemma is taken
extends RefCounted

const Registry = preload("res://content/registry.gd")

## id → [when, minimum Ante]
const SPEC := {
	"uncommon_l": ["shop_relic", 1],
	"rare_l": ["shop_relic", 1],
	"etched_l": ["shop_modify", 1],
	"prismatic_l": ["shop_modify", 1],
	"fractal_l": ["shop_modify", 1],
	"investment_l": ["cash_out", 1],
	"theorem_l": ["shop_theorem", 1],
	"boss_l": ["select", 1],
	"toolkit_l": ["select", 1],
	"orbit_l": ["select", 2],
	"modifier_l": ["select", 2],
	"handy_l": ["now", 2],
	"garbage_l": ["now", 2],
	"coupon_l": ["shop_final", 1],
	"double_l": ["lemma_added", 1],
	"juggle_l": ["round_start", 1],
	"d6_l": ["shop_start", 1],
	"topup_l": ["now", 2],
	"speed_l": ["now", 1],
	"orbital_l": ["now", 2],
	"economy_l": ["now", 1],
	"anomaly_l": ["select", 2],
	"inverse_l": ["shop_modify", 2],
	"tile_l": ["select", 2],
}

const FINISH := {"etched_l": "etched", "prismatic_l": "prismatic", "fractal_l": "fractal", "inverse_l": "inverse"}
const PACK := {"toolkit_l": "toolkit_p", "orbit_l": "orbit_p", "modifier_l": "modifier_p", "anomaly_l": "anomaly_p", "tile_l": "tile_p"}
const PACK_SIZE := {"anomaly_l": "normal"}     # the others open a Mega Pack
const RARITY := {"uncommon_l": "uncommon", "rare_l": "rare"}


static func is_ready(id: String) -> bool:
	return SPEC.has(id)


static func when(id: String) -> String:
	return SPEC.get(id, ["", 1])[0]


## A new Lemma for an Ante: any ready Lemma whose minimum Ante is reached.
static func roll(run) -> Dictionary:
	var banned: Array = run.trial_rule("banned_lemmas", [])
	var pool: Array = SPEC.keys().filter(func(id): return run.ante >= SPEC[id][1] and not banned.has(id))
	pool.sort()
	var l := {"id": run.rng.pick("lemma", pool)}
	if l["id"] == "orbital_l":
		var pats: Array = run.catalog["patterns"].map(func(p): return p["id"])
		l["pattern"] = run.rng.pick("lemma", pats)
	return l


## Takes a Lemma: held Double Lemmas copy it first, then every "now" Lemma acts.
## Returns the events, in order, for the screen: [{"id", "text", "dollars"?, …}].
static func add(run, l: Dictionary) -> Array:
	var events := []
	var copies := []
	if l["id"] != "double_l":
		for h in run.lemmas.duplicate():
			if h["id"] == "double_l":
				run.lemmas.erase(h)
				copies.append(l.duplicate())
				events.append({"id": "double_l", "text": "Copied"})
	run.lemmas.append(l)
	for c in copies:
		run.lemmas.append(c)
	run.stats["lemmas"] = run.stats.get("lemmas", 0) + 1 + copies.size()
	events += fire(run, "now")
	return events


## Runs the held Lemmas waiting for `moment`. Each acts once and is removed.
static func fire(run, moment: String, ctx := {}) -> Array:
	var events := []
	for h in run.lemmas.duplicate():
		if when(h["id"]) != moment or not run.lemmas.has(h):
			continue
		var ev: Dictionary = _act(run, h, ctx)
		if ev.is_empty():
			continue          # not its moment after all (kept for later)
		run.lemmas.erase(h)
		ev["id"] = h["id"]
		events.append(ev)
		if moment == "select" or moment == "shop_relic" or moment == "shop_modify":
			break             # one per occasion
	return events


static func _act(run, h: Dictionary, ctx: Dictionary) -> Dictionary:
	var id: String = h["id"]
	match id:
		"speed_l":
			var d: int = 5 * int(run.stats.get("skips", 0))
			run.money += d
			return {"text": "+$%d" % d, "dollars": d}
		"garbage_l":
			var d: int = int(run.stats.get("unused_rewrites", 0))
			run.money += d
			return {"text": "+$%d" % d, "dollars": d}
		"handy_l":
			var d: int = int(run.stats.get("lines", 0))
			run.money += d
			return {"text": "+$%d" % d, "dollars": d}
		"economy_l":
			var d: int = mini(40, maxi(0, run.money))
			run.money += d
			return {"text": "+$%d" % d, "dollars": d}
		"orbital_l":
			var key: String = "pattern:" + str(h.get("pattern", "pair"))
			run.levels[key] = run.levels.get(key, 1) + 3
			return {"text": "+3 levels", "levelled": key}
		"topup_l":
			var made := []
			for k in 2:
				if not run.relic_room():
					break
				var owned: Array = run.modifiers.map(func(m): return m.id)
				var pool: Array = run.catalog["modifiers"].filter(func(e): return e["rarity"] == "common" and Registry.is_implemented("modifiers", e["id"]) and run.relic_allowed(e["id"]) and not owned.has(e["id"]) and not run.trial_rule("banned_relics", []).has(e["id"]))
				if pool.is_empty():
					break
				var e: Dictionary = run.rng.pick("lemma", pool)
				var m = Registry.make("modifiers", e)
				if run.trial_rule("all_constant", false):
					m.state["constant"] = true
				run.modifiers.append(m)
				run.relic_added(m)
				made.append(e["id"])
			return {"text": "+%d Relic%s" % [made.size(), "" if made.size() == 1 else "s"] if not made.is_empty() else "Nope", "created": made, "nope": made.is_empty()}
		"boss_l":
			var before: String = run.boss_id
			for i in 8:
				run.choose_boss()
				if run.boss_id != before:
					break
			return {"text": "New Boss", "from": before, "to": run.boss_id}
		"toolkit_l", "orbit_l", "modifier_l", "anomaly_l", "tile_l":
			var kind: String = PACK[id]
			var size: String = PACK_SIZE.get(id, "mega")
			var spec: Array = run.PACK_SIZES[kind][size]
			var choices: Array = run._pack_choices(kind, spec[0])
			if choices.is_empty():
				return {"text": "Nope", "nope": true}
			run.pack_open = {"id": kind, "size": size, "choices": choices, "taken": [], "picks_left": spec[1], "free": true}
			return {"text": "Free Pack", "pack": kind}
		"juggle_l":
			run.rewrites_left += 3
			return {"text": "+3 Rewrites"}
		"investment_l":
			if not ctx.get("boss", false):
				return {}
			return {"text": "+$25", "dollars": 25, "row": true}
		"d6_l":
			run.shop["free_rerolls_base"] = true
			run.shop["reroll_cost"] = int(run.shop["rerolls"])
			return {"text": "Rerolls from $0"}
		"uncommon_l", "rare_l":
			var item: Dictionary = run._shop_relic_of(RARITY[id])
			if item.is_empty():
				return {"text": "Nope", "nope": true}
			item["cost"] = 0
			item["free"] = true
			return {"text": "Free Relic", "item": item}
		"etched_l", "prismatic_l", "fractal_l", "inverse_l":
			var it: Dictionary = ctx.get("item", {})
			if it.is_empty() or it["kind"] != "modifier" or it.get("finish", "") != "":
				return {}
			it["finish"] = FINISH[id]
			it["cost"] = 0
			it["free"] = true
			return {"text": "Free " + FINISH[id].capitalize()}
		"theorem_l":
			var t: Dictionary = run._roll_theorem(true)
			if t.is_empty():
				return {"text": "Nope", "nope": true}
			run.shop["theorem2"] = t
			return {"text": "+1 Theorem"}
		"coupon_l":
			for it in run.shop["items"] + run.shop.get("packs", []):
				it["cost"] = 0
				it["free"] = true
			return {"text": "All free"}
	return {}
