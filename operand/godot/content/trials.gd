## Trials: fixed-rule runs (docs/03-catalog.md, "Trials"; docs/02-design.md §14b).
## A Trial is a normal run (Standard Rules) with the changes below applied at the start.
## Only Trials whose every part works are READY and can be started; the others are listed in
## the menu with what they still need, so nothing half-working is ever offered.
##
## Spec keys (all optional):
##   params       run parameters to override (plays, rewrites, mod_slots, banned_ops …)
##   money, ante  starting money and Ante
##   no_reward    Challenge kinds (0 Minor, 1 Major, 2 Boss) that pay no reward
##   no_shop_relics      the shop never offers Relics
##   banned_bosses       Bosses that never appear
##   banned_relics       Relics that never appear in the shop
##   all_constant        every Relic gained is Constant (cannot be sold or destroyed)
##   constant_after_ante after this Ante's Boss, owned Relics become Constant and no more can be added
##   hidden_targets      1 in N line targets stay hidden until the line is full
##   rewrite_tax         −1 Rewrite per this many dollars held, counted when each Challenge starts
##   echo_every_cell     every cell carries an Echo Mark
##   burn_scored_digits  a digit that scores cannot be written again this Challenge
##   relics, theorems, consumables   what the run starts with (relics: {"id", constant?, finish?, fixed?})
##   banned_theorems, banned_tools, banned_anomalies, banned_packs, banned_lemmas, banned_digits
##   double_score_digits  these digits score twice
##   chips_cap_money      a line's Chips never exceed your current money
##   zero_on_high         a 7, 8 or 9 written into the grid turns its cell into a Zero cell
##   price_inflation      every price rises $1 per purchase made this run
##   all_crystal          every special cell is Crystal
##   rewrite_cost         each Rewrite costs this many dollars
extends RefCounted

const READY := {
	"c_xray": {"hidden_targets": 4},
	"c_lux": {"params": {"rewrites": 6}, "rewrite_tax": 5},
	"c_double": {"echo_every_cell": true, "burn_scored_digits": true},
	"c_cruelty": {"no_reward": [0, 1], "params": {"mod_slots": 3}},
	"c_jokerless": {"params": {"mod_slots": 0}, "no_shop_relics": true,
		"banned_tools": ["construct"], "banned_anomalies": ["ruin", "genius"], "banned_theorems": ["power_set"],
		"banned_lemmas": ["uncommon_l", "rare_l", "etched_l", "prismatic_l", "fractal_l", "inverse_l", "modifier_l", "topup_l"],
		"banned_bosses": ["permutation", "null_function", "sacrifice"]},
	"c_sink": {"ante": 4, "money": 20},
	# Only + is allowed, so the Boss that bans + would leave nothing: it never appears.
	"c_kakuro": {"params": {"banned_ops": ["-", "*", "/"]}, "banned_bosses": ["abstainer"]},
	"c_nonperish": {"all_constant": true, "banned_relics": ["fizz", "approximation", "decay", "depreciation",
		"shrinking_bound", "diminishing_returns", "half_life", "isotope", "invariant", "counterexample", "doubling"],
		"banned_bosses": ["sacrifice"]},   # nothing can be sold
	"c_typecast": {"constant_after_ante": 4, "banned_bosses": ["sacrifice"]},
	"c_omelette": {"relics": [{"id": "accrual"}, {"id": "accrual"}, {"id": "accrual"}, {"id": "accrual"}, {"id": "accrual"}],
		"no_reward": [0, 1, 2], "params": {"money_per_play": 0, "no_interest": true},
		"banned_theorems": ["interest_bound", "unbounded_growth"],
		"banned_relics": ["exponential_growth", "escape_velocity", "annuity", "survey"]},
	"c_city": {"relics": [{"id": "composite_streak", "constant": true}, {"id": "step_skip", "constant": true}],
		"banned_digits": [1, 2, 3], "double_score_digits": [7, 8, 9]},
	"c_rich": {"money": 100, "theorems": ["interest_bound", "unbounded_growth"], "chips_cap_money": true},
	"c_knife": {"params": {"plays": 3}, "relics": [{"id": "absorption", "constant": true, "fixed": true}]},
	"c_mad": {"relics": [{"id": "pseudoprime", "constant": true, "finish": "inverse"}, {"id": "dividend", "constant": true}],
		"params": {"money_per_play": 0, "no_interest": true}, "banned_digits": [1], "banned_bosses": ["sieve_boss"]},
	"c_medusa": {"relics": [{"id": "zero_generator", "constant": true}], "zero_on_high": true},
	"c_inflation": {"price_inflation": true, "relics": [{"id": "negative_balance"}], "banned_theorems": ["discount", "halving"]},
	"c_bram": {"no_shop_relics": true, "relics": [{"id": "absorb_coating", "constant": true}],
		"consumables": [{"id": "charge", "kind": "tool"}, {"id": "toolbox", "kind": "tool"}],
		"theorems": ["tile_market", "coated_market"]},
	"c_fragile": {"all_crystal": true, "relics": [{"id": "loaded_die", "constant": true, "finish": "inverse"}, {"id": "loaded_die", "constant": true, "finish": "inverse"}],
		"banned_packs": ["tile_p"], "banned_lemmas": ["tile_l"], "banned_tools": ["probability", "charge", "weight", "iron", "crystal", "gild", "nullify", "variable"]},
	"c_monolith": {"params": {"plays": 3}, "relics": [{"id": "variance", "constant": true}, {"id": "zero_generator", "constant": true}]},
	"c_blast": {"params": {"plays": 2, "rewrites": 2, "mod_slots": 4},
		"relics": [{"id": "astrolabe", "constant": true}, {"id": "escape_velocity", "constant": true}],
		"theorems": ["star_catalog", "sky_survey"], "banned_theorems": ["induction_step", "strong_induction"], "banned_relics": ["trade_off"]},
	"c_five": {"params": {"plays": 3, "rewrites": 6, "mod_slots": 7}, "relics": [{"id": "recurrence_relation"}, {"id": "unit"}],
		"banned_relics": ["capacity", "breadth", "shrinking_bound"]},
	"c_needle": {"params": {"plays": 1, "rewrites": 6}, "money": 10, "rewrite_cost": 1, "relics": [{"id": "negative_balance"}],
		"banned_theorems": ["induction_step", "strong_induction"], "banned_relics": ["trade_off"]},
}

## What each Trial that is not ready yet is waiting for (shown in the menu).
const NEEDS := {}


static func is_ready(id: String) -> bool:
	return READY.has(id)


static func spec(id: String) -> Dictionary:
	return READY.get(id, {})
