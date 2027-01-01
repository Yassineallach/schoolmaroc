class_name Pen
## Marks drawn by hand: ticks, crosses and frames that grow like a stroke of ink.

const RED := Color("8f2219")  # corrections, always with a shape beside the colour


## The first part of a line, from 0 to 1 of its length.
static func stroke(ci: CanvasItem, pts: PackedVector2Array, share: float, c: Color, wide: float) -> void:
	if share <= 0:
		return
	var whole := 0.0
	for i in pts.size() - 1:
		whole += pts[i].distance_to(pts[i + 1])
	var left := whole * minf(share, 1.0)
	var out := PackedVector2Array([pts[0]])
	for i in pts.size() - 1:
		var d := pts[i].distance_to(pts[i + 1])
		if d >= left:
			out.append(pts[i].lerp(pts[i + 1], left / maxf(d, 0.001)))
			break
		out.append(pts[i + 1])
		left -= d
	ci.draw_polyline(out, c, wide, true)
	for end in [out[0], out[-1]]:
		ci.draw_circle(end, wide / 2, c, true, -1, true)


## A small cross on a pale edge, so that it reads on any glass.
static func cross(ci: CanvasItem, at: Vector2, r: float, share: float, alpha: float) -> void:
	var one := PackedVector2Array([at + Vector2(-r, -r * 0.9), at + Vector2(-r * 0.1, r * 0.12), at + Vector2(r, r)])
	var two := PackedVector2Array([at + Vector2(r * 0.95, -r), at + Vector2(r * 0.1, -r * 0.1), at + Vector2(-r * 0.9, r * 0.95)])
	for pass_by: Array in [[Color(Kit.IVORY, alpha), r * 1.0], [Color(RED, alpha), r * 0.5]]:
		stroke(ci, one, share * 2, pass_by[0], pass_by[1])
		stroke(ci, two, share * 2 - 1, pass_by[0], pass_by[1])


static func tick(ci: CanvasItem, at: Vector2, size: float, share: float, c: Color) -> void:
	var u := size / 24.0
	stroke(ci, PackedVector2Array([at + Vector2(-8, 1) * u, at + Vector2(-2.5, 6.5) * u, at + Vector2(1.5, -0.5) * u, at + Vector2(8, -6) * u]), share, c, 2.8 * u)


## A frame drawn in one go from the upper left, a little past its start.
static func frame(ci: CanvasItem, r: Rect2, share: float, c: Color, wide: float) -> void:
	var pts := CutBox.outline(r)
	pts.append(pts[0])
	pts.append(pts[1] + Vector2(0, 2.5))
	stroke(ci, pts, share, c, wide)
