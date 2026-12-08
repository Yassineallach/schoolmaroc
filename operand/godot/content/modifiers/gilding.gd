extends "res://core/effect.gd"
## Gilding: scored prime digits turn their cells Gilded before they score (Gilt Edge pays for them).

func before_line(ctx: Dictionary) -> Dictionary:
	for t in ctx["tiles"]:
		if is_prime(int(t["value"]), ctx) and not t.has("coating"):
			t["coating"] = "gilded"
	return {}


func on_line_played(ctx: Dictionary) -> void:
	var run = ctx["run"]
	for c in ctx["cells"]:
		var v: int = int(run.grid.tiles.get(c, {}).get("value", 0))
		if v > 0 and is_prime(v, {"run": {"all_prime": run.has_relic("pseudoprime")}}) and not run.grid.specials.get(c, {}).has("coating"):
			var sp: Dictionary = run.grid.specials.get(c, {}).duplicate()
			sp["coating"] = "gilded"
			run.grid.specials[c] = sp
