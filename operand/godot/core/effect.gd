## Base class for every item with behaviour: Modifiers, Bosses, Bags, Theorems, Tools.
## Mirrors the reference's context events with one method per event (docs/02-design.md §14).
## A subclass overrides only the hooks it needs. Scoring hooks return a Dictionary whose keys
## are applied in this fixed order: "chips", "mult", "dollars", "x_mult". Empty = no effect.
## `ctx` is built by core/scoring.gd: pattern, form, contains, digits, ops, cells, tile,
## tile_index, held, run, rng. `state` holds per-item counters and is saved with the run.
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
func on_discard(_ctx: Dictionary) -> Dictionary: return {}
func on_round_end(_ctx: Dictionary) -> Dictionary: return {}
func on_shop_enter(_ctx: Dictionary) -> void: pass
func on_reroll(_ctx: Dictionary) -> void: pass
func on_pack_open(_ctx: Dictionary) -> void: pass
func on_buy(_ctx: Dictionary) -> void: pass
func on_sell(_ctx: Dictionary) -> Dictionary: return {}
func on_use(_ctx: Dictionary) -> Dictionary: return {}
## Bosses, Bags and Theorems change rules here (banned operators, hand size, tolerance …).
func modify_rules(_rules: Dictionary) -> void: pass
## Bosses adjust the base Chips/Mult before tiles score (Halving …). `totals` has chips, mult.
func modify_base(_ctx: Dictionary, _totals: Dictionary) -> void: pass
## Bags adjust the final Chips/Mult before multiplication (Equilibrium …).
func final_step(_ctx: Dictionary, _totals: Dictionary) -> void: pass
## Bags: change run parameters, bag contents and starting levels (run is core/run.gd).
func on_run_start(_run) -> void: pass
## Bosses: reject a line that hits its target but breaks a rule. Returns an error or "".
func validate_line(_ctx: Dictionary) -> String: return ""
## Bosses: after each Play. May return {"dollars": n, "discard_random": n, "level_down": true}.
func on_play(_ctx: Dictionary) -> Dictionary: return {}
