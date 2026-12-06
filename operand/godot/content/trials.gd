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
extends RefCounted

const READY := {
	"c_xray": {"hidden_targets": 4},
	"c_lux": {"params": {"rewrites": 6}, "rewrite_tax": 5},
	"c_double": {"echo_every_cell": true, "burn_scored_digits": true},
	"c_cruelty": {"no_reward": [0, 1], "params": {"mod_slots": 3}},
	"c_jokerless": {"params": {"mod_slots": 0}, "no_shop_relics": true},
	"c_sink": {"ante": 4, "money": 20},
	# Only + is allowed, so the Boss that bans + would leave nothing: it never appears.
	"c_kakuro": {"params": {"banned_ops": ["-", "*", "/"]}, "banned_bosses": ["abstainer"]},
	"c_nonperish": {"all_constant": true, "banned_relics": ["fizz", "approximation"]},
	"c_typecast": {"constant_after_ante": 4},
}

## What each Trial that is not ready yet is waiting for (shown in the menu).
const NEEDS := {
	"c_omelette": "the Accrual Relic and the Theorems it bans",
	"c_city": "the Composite Streak and Step Skip Relics",
	"c_rich": "the Interest Bound and Unbounded Growth Theorems",
	"c_knife": "the Absorption Relic and fixed slots",
	"c_mad": "the Pseudoprime and Dividend Relics, and the Inverse edition",
	"c_medusa": "the Zero Generator Relic",
	"c_inflation": "the Negative Balance Relic",
	"c_bram": "the Absorb Coating Relic, coating Tools and their Theorems",
	"c_fragile": "the Loaded Die Relic, the Inverse edition and Cell packs",
	"c_monolith": "the Variance and Zero Generator Relics, and the Inverse edition",
	"c_blast": "the Astrolabe and Escape Velocity Relics and the Planet Theorems",
	"c_five": "the Recurrence Relation and Unit Vector Relics",
	"c_needle": "the Negative Balance Relic",
}


static func is_ready(id: String) -> bool:
	return READY.has(id)


static func spec(id: String) -> Dictionary:
	return READY.get(id, {})
