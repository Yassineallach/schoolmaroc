## Base class for every item with behaviour: Relics (Modifiers), Bosses, Rule Variants (Bags),
## Theorems, Tools. Nothing here is a card: items act on the grid, its lines and the run.
## Mirrors the reference's context events with one method per event (docs/02-design.md §14).
## A subclass overrides only the hooks it needs. Scoring hooks return a Dictionary whose keys
## are applied in this fixed order: "chips", "mult", "dollars", "x_mult". Empty = no effect.
## `ctx` is built by core/scoring.gd: pattern, form, contains, digits, ops, cells, tile,
## tile_index, held, run, rng. A "tile" is the digit in a grid cell plus that cell's special
## properties; "held" tiles are special cells holding a digit that is not part of the scored line. `state` holds per-item counters and is saved with the run.
extends RefCounted

var id: String
var data: Dictionary   # this item's catalog entry
var state := {}


func setup(entry: Dictionary) -> void:
	data = entry
	id = entry.get("id", "")


func before_line(_ctx: Dictionary) -> Dictionary: return {}
func on_tile_scored(_ctx: Dictionary) -> Dictionary: return {}
## Extra times the current tile scores.
func on_tile_repeat(_ctx: Dictionary) -> int: return 0
func on_held(_ctx: Dictionary) -> Dictionary: return {}
func on_held_repeat(_ctx: Dictionary) -> int: return 0
func on_line_scored(_ctx: Dictionary) -> Dictionary: return {}
func after_line(_ctx: Dictionary) -> void: pass
func on_blind_start(_ctx: Dictionary) -> void: pass
## A Rewrite gave an unplayed line a new target. ctx: run, line.
func on_rewrite(_ctx: Dictionary) -> Dictionary: return {}
func on_round_end(_ctx: Dictionary) -> Dictionary: return {}
func on_shop_enter(_ctx: Dictionary) -> void: pass
func on_reroll(_ctx: Dictionary) -> void: pass
func on_pack_open(_ctx: Dictionary) -> void: pass
func on_buy(_ctx: Dictionary) -> void: pass
func on_sell(_ctx: Dictionary) -> Dictionary: return {}
func on_use(_ctx: Dictionary) -> Dictionary: return {}
## A Minor or Major Challenge was skipped for its Lemma. ctx: run.
func on_skip(_ctx: Dictionary) -> void: pass
## Digits left the grid: ctx run, digits (values), by ("item" or "unsubmitted").
func on_digits_erased(_ctx: Dictionary) -> void: pass
## The player leaves the shop. ctx: run.
func on_shop_leave(_ctx: Dictionary) -> void: pass
## Relics: change to the number of Relic slots while held (Draft Paper −1).
func slot_delta() -> int: return 0
## A line was played (after scoring, with the run object). ctx: run, line (index), result
## (score_line output), entered (digits written), first (first line of the round).
func on_line_played(_ctx: Dictionary) -> void: pass
## A Pack was skipped. ctx: run.
func on_pack_skip(_ctx: Dictionary) -> void: pass
## Another Relic was sold. ctx: run, item (its id).
func on_item_sold(_ctx: Dictionary) -> void: pass
## Crystal cells shattered. ctx: run, n.
func on_shattered(_ctx: Dictionary) -> void: pass
## Every line of the grid has been played. ctx: run.
func on_grid_complete(_ctx: Dictionary) -> void: pass
## A Probable cell paid out while scoring.
func on_probable_hit() -> void: pass
## Special cells were added to the grid by an item (Cell Packs, Anomalies, Relics). ctx: run, n.
func on_special_added(_ctx: Dictionary) -> void: pass
## The effect text shown for this item; Relics whose target changes fill it in.
## Bosses: a cell that scores nothing at all this line (The Sieve, The Memory, The Sacrifice).
func debuff_tile(_ctx: Dictionary) -> bool: return false
## Bosses: the Form whose base Chips and Mult the line uses (The Inverter swaps them).
func swap_form(form: String) -> String: return form


func effect_text() -> String:
	var t := str(data.get("effect", ""))
	# Relics that grow show where they stand.
	if state.has("x") and float(state["x"]) != 1.0:
		t += " (now ×%s)" % str(snappedf(float(state["x"]), 0.01))
	elif state.has("mult") and int(state["mult"]) != 0:
		t += " (now +%d Mult)" % int(state["mult"])
	elif state.has("chips") and int(state["chips"]) != 0:
		t += " (now +%d Chips)" % int(state["chips"])
	return t


## A prime digit, or any digit while Pseudoprime is held (ctx["run"]["all_prime"]).
func is_prime(d: int, ctx: Dictionary) -> bool:
	return d in [2, 3, 5, 7] or bool(ctx.get("run", {}).get("all_prime", false))


## Operators of a kind in the line; with Smear, + and × count together, − and ÷ together.
func op_count(ctx: Dictionary, op: String) -> int:
	if not ctx.get("run", {}).get("smear", false):
		return ctx["ops"].count(op)
	var group := ["+", "*"] if op in ["+", "*"] else ["-", "/"]
	return ctx["ops"].filter(func(o): return group.has(o)).size()
## Rule Variants: this Ante's Boss was just beaten (before the cash out).
func on_boss_defeated(_run) -> void: pass
## Bosses, Rule Variants and Theorems change round rules here: banned operators, Plays,
## Rewrites, allowed "digits", "ban_random_digit" …
func modify_rules(_rules: Dictionary) -> void: pass
## Bosses adjust the base Chips/Mult before tiles score (Halving …). `totals` has chips, mult.
func modify_base(_ctx: Dictionary, _totals: Dictionary) -> void: pass
## Bags adjust the final Chips/Mult before multiplication (Equilibrium …).
func final_step(_ctx: Dictionary, _totals: Dictionary) -> void: pass
## Rule Variants: change run parameters, allowed digits and starting levels (run is core/run.gd).
## Rule Variants also get on_blind_start({"run", "rules"}) before the grid is generated.
func on_run_start(_run) -> void: pass
## Bosses: reject a line that hits its target but breaks a rule. Returns an error or "".
func validate_line(_ctx: Dictionary) -> String: return ""
## Bosses: after each Play. May return {"dollars": n, "rewrite_random": n, "level_down": true}.
func on_play(_ctx: Dictionary) -> Dictionary: return {}
