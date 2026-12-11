extends "res://core/effect.gd"
## The Tax: playing your most-played Pattern sets money to $0 (debt stays debt).

func on_play(ctx: Dictionary) -> Dictionary:
	var played: Dictionary = ctx["run"].get("played", {})
	var best := ""
	var n := 0
	for k in played:
		if str(k).begins_with("played_") and int(played[k]) > n:
			n = int(played[k])
			best = str(k).trim_prefix("played_")
	return {"money_zero": true} if best != "" and ctx["pattern"] == best else {}
