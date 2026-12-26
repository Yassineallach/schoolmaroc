class_name Icons
## Line icons drawn for this game, on a 24 x 24 grid centred on the given point.


static func draw(ci: CanvasItem, id: String, centre: Vector2, size: float, c: Color, dip := Color.TRANSPARENT) -> void:
	var u := size / 24.0
	var w := 2.4 * u
	var at := func(x: float, y: float) -> Vector2: return centre + Vector2(x - 12, y - 12) * u
	var line := func(points: Array) -> void:
		var p := PackedVector2Array()
		for i in range(0, points.size(), 2):
			p.append(at.call(points[i], points[i + 1]))
		ci.draw_polyline(p, c, w, true)
		for q in [p[0], p[-1]]:
			ci.draw_circle(q, w / 2, c, true, -1, true)
	var fill := func(points: Array) -> void:
		var p := PackedVector2Array()
		for i in range(0, points.size(), 2):
			p.append(at.call(points[i], points[i + 1]))
		ci.draw_colored_polygon(p, c)
	var ring := func(x: float, y: float, r: float) -> void:
		ci.draw_arc(at.call(x, y), r * u, 0, TAU, 40, c, w, true)
	var dot := func(x: float, y: float, r: float) -> void:
		ci.draw_circle(at.call(x, y), r * u, c, true, -1, true)
	match id:
		"brush", "both":
			var turn := Vector2(0.71, 0.71)
			var from := Vector2(20.5, 3.5) if id == "brush" else Vector2(14.5, 1.8)
			var by := 1.0 if id == "brush" else 0.78
			_brush(ci, at.call(from.x, from.y), Vector2(-turn.x, turn.y), u * by, c, dip)
			if id == "both":
				_knife(ci, at.call(22.2, 9.2), Vector2(-turn.x, turn.y), u * 0.78, c)
		"cut":  # a lead knife on the line it follows
			_knife(ci, at.call(21, 2.5), Vector2(-0.71, 0.71), u, c)
			for y in [3.0, 8.0, 13.0]:
				line.call([4, y, 4, y + 2.2])
			line.call([4, 18, 4, 21.5, 8, 21.5])
		"eraser":
			line.call([9, 20, 3.5, 14.5, 13.5, 4.5, 20.5, 11.5, 12, 20, 9, 20])
			line.call([8.5, 9.5, 15.5, 16.5])
		"whole":  # four corners of a frame
			for k in [[4, 9, 4, 4, 9, 4], [15, 4, 20, 4, 20, 9], [20, 15, 20, 20, 15, 20], [9, 20, 4, 20, 4, 15]]:
				line.call(k)
		"note":
			line.call([5, 19, 6, 14.5, 16.5, 4, 20, 7.5, 9.5, 18, 5, 19])
			line.call([14, 6.5, 17.5, 10])
		"eye":
			var lid := PackedVector2Array()
			for k in 25:
				var x := k / 24.0
				lid.append(at.call(1.5 + 21 * x, 12 - 7.5 * sin(PI * x)))
			for k in 25:
				var x := 1.0 - k / 24.0
				lid.append(at.call(1.5 + 21 * x, 12 + 6.0 * sin(PI * x)))
			ci.draw_polyline(lid, c, w, true)
			dot.call(12, 11.6, 4.3)
		"undo", "redo":
			var f := func(x: float) -> float: return x if id == "undo" else 24 - x
			line.call([f.call(8), 4, f.call(3.5), 8.5, f.call(8), 13])
			line.call([f.call(3.5), 8.5, f.call(14), 8.5, f.call(18.5), 10.5, f.call(20.3), 14, f.call(18.5), 17.5, f.call(14), 19.5, f.call(8), 19.5])
		"back":
			line.call([14.5, 4, 6.5, 12, 14.5, 20])
		"more":
			for y in [5, 12, 19]:
				dot.call(12, y, 2.1)
		"view":  # half shaded, half outline
			line.call([4, 4, 20, 4, 20, 20, 4, 20, 4, 4])
			fill.call([4, 4, 12, 4, 12, 20, 4, 20])
		"view_off":
			line.call([4, 4, 20, 4, 20, 20, 4, 20, 4, 4])
			line.call([12, 4, 12, 20])
		"journal":
			line.call([12, 6, 9, 4, 3, 4, 3, 18, 9, 18, 12, 20, 15, 18, 21, 18, 21, 4, 15, 4, 12, 6, 12, 20])
		"settings":
			for row in [[6, 8], [12, 16], [18, 10]]:
				line.call([3, row[0], 21, row[0]])
				dot.call(row[1], row[0], 3)
		"bench":  # a glazier's hammer
			line.call([4, 20, 13, 11])
			fill.call([10, 6, 14, 2.5, 21.5, 10, 18, 14])
		"ad":  # a film on a screen
			line.call([4, 5, 20, 5, 20, 19, 4, 19, 4, 5])
			fill.call([9.5, 8, 16, 12, 9.5, 16])
		"check":
			line.call([4, 13, 9.5, 18.5, 20, 6])
		"close":
			line.call([5, 5, 19, 19])
			line.call([19, 5, 5, 19])
		"plus":
			line.call([12, 4, 12, 20])
			line.call([4, 12, 20, 12])
		"minus":
			line.call([4, 12, 20, 12])
		"hole":
			line.call([4, 4, 20, 4, 20, 20, 4, 20, 4, 4])
			line.call([8, 8, 16, 16])
			line.call([16, 8, 8, 16])
		"clue":
			ring.call(12, 12, 9)
			dot.call(12, 12, 3.2)


## A paint brush drawn from the end of its handle. "dip" is the colour on its tip.
static func _brush(ci: CanvasItem, from: Vector2, way: Vector2, u: float, c: Color, dip: Color) -> void:
	var side := way.orthogonal()
	var at := func(along: float, off: float) -> Vector2: return from + (way * along + side * off) * u
	ci.draw_colored_polygon([at.call(0, -0.5), at.call(5, -1.5), at.call(10.5, -1.1), at.call(10.5, 1.1), at.call(5, 1.5), at.call(0, 0.5)], c)
	ci.draw_colored_polygon([at.call(11.3, -1.5), at.call(14, -2.1), at.call(14, 2.1), at.call(11.3, 1.5)], c)
	var tip := PackedVector2Array([at.call(14.8, -2.3), at.call(17.2, -3.1), at.call(20, -2.2), at.call(23.6, 0.6),
			at.call(19.8, 2.6), at.call(17, 2.9), at.call(14.8, 2.3)])
	ci.draw_colored_polygon(tip, dip if dip.a > 0 else c)
	if dip.a > 0:
		tip.append(tip[0])
		ci.draw_polyline(tip, c, 1.3 * u, true)


## A lead knife: a handle, a collar and a curved blade.
static func _knife(ci: CanvasItem, from: Vector2, way: Vector2, u: float, c: Color) -> void:
	var side := way.orthogonal()
	var at := func(along: float, off: float) -> Vector2: return from + (way * along + side * off) * u
	ci.draw_colored_polygon([at.call(0, -1.6), at.call(1, -2.2), at.call(9.5, -1.8), at.call(9.5, 1.8), at.call(1, 2.2), at.call(0, 1.6)], c)
	ci.draw_colored_polygon([at.call(10.4, -1.4), at.call(12, -1.4), at.call(12, 1.4), at.call(10.4, 1.4)], c)
	var blade := PackedVector2Array([at.call(13, -1.8), at.call(19, -2.6), at.call(23.6, 0.8), at.call(18, 2.2), at.call(13, 1.6), at.call(13, -1.8)])
	ci.draw_polyline(blade, c, 1.6 * u, true)
