class_name Badge
extends Control
## How hard a pane is: a number from 1 to 7 on a disc, a diamond or a hexagon.
## The outline tells the tier, so the colour never has to.

const FILLS: Array[Color] = [Color("f0e6d2"), Color("f2a93b"), Color("a81f30")]

var difficulty := 1


static func make(d: int) -> Badge:
	var b := Badge.new()
	b.difficulty = d
	b.custom_minimum_size = Vector2.ONE * (Kit.fs(24) * 1.9)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.accessibility_name = Words.fill("Difficulty: {rating}", {"rating": Levels.rating_text(d)})
	return b


func _draw() -> void:
	Badge.paint(self, size / 2, minf(size.x, size.y) / 2, difficulty)


static func paint(ci: CanvasItem, at: Vector2, r: float, d: int) -> void:
	var tier := Levels.tier(d)
	if tier == 0:
		ci.draw_circle(at, r * 0.94, Kit.LEAD, true, -1, true)
		ci.draw_circle(at, r * 0.78, FILLS[0], true, -1, true)
	else:
		var n := 4 if tier == 1 else 6
		for part: Array in [[1.06, Kit.LEAD], [0.86, FILLS[tier]]]:
			var p := PackedVector2Array()
			for k in n:
				p.append(at + Vector2.UP.rotated(k * TAU / n) * r * part[0])
			ci.draw_colored_polygon(p, part[1])
	var s := int(r * 1.12)
	var text := str(d)
	var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	ci.draw_string(Kit.bold, at + Vector2(-w / 2, s * 0.34), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.IVORY if tier == 2 else Kit.INK)
