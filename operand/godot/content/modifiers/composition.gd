extends "res://core/effect.gd"
## Composition: copies the scoring ability of the Relic to its right (never another copier,
## and never the part that grows a Relic, so nothing upgrades twice).

func _target(ctx: Dictionary):
	var mods: Array = ctx.get("mods", [])
	var i: int = mods.find(self)
	if i < 0:
		return null
	var t = mods[i + 1] if i + 1 < mods.size() else null
	if t == null or t == self or t.id in ["composition", "recursion"]:
		return null
	return t


func on_line_scored(ctx: Dictionary) -> Dictionary:
	var t = _target(ctx)
	return t.on_line_scored(ctx) if t else {}


func on_tile_scored(ctx: Dictionary) -> Dictionary:
	var t = _target(ctx)
	return t.on_tile_scored(ctx) if t else {}


func on_held(ctx: Dictionary) -> Dictionary:
	var t = _target(ctx)
	return t.on_held(ctx) if t else {}


func on_tile_repeat(ctx: Dictionary) -> int:
	var t = _target(ctx)
	return t.on_tile_repeat(ctx) if t else 0


func on_held_repeat(ctx: Dictionary) -> int:
	var t = _target(ctx)
	return t.on_held_repeat(ctx) if t else 0
