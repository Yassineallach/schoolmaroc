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
		"brush", "both" when dip.a > 0:  # the tip has taken up the colour
			var tip: Array = [11, 11.5, 13.5, 14, 11, 19, 4, 21, 6, 14.5, 11, 11.5]
			if id == "brush":
				line.call([20, 3, 11, 13])
			else:
				tip = [14.5, 10.8, 16.8, 13.2, 14.5, 18, 8, 20, 9.7, 13.6, 14.5, 10.8]
				line.call([4, 2.5, 4, 21.5])
				line.call([21.5, 3.5, 14.5, 12])
			var shape := PackedVector2Array()
			for i in range(0, tip.size() - 2, 2):
				shape.append(at.call(tip[i], tip[i + 1]))
			ci.draw_colored_polygon(shape, dip)
			w *= 0.62
			line.call(tip)
		"cut":  # a pane parted by a lead line
			line.call([3, 4, 9, 4, 9, 20, 3, 20, 3, 4])
			line.call([15, 4, 21, 4, 21, 20, 15, 20, 15, 4])
			line.call([12, 1.5, 12, 22.5])
		"both":  # a lead line beside the brush
			line.call([4, 2.5, 4, 21.5])
			line.call([21.5, 3.5, 14.5, 12])
			fill.call([14.5, 10.8, 16.8, 13.2, 14.5, 18, 8, 20, 9.7, 13.6])
		"eraser":
			line.call([9, 20, 3.5, 14.5, 13.5, 4.5, 20.5, 11.5, 12, 20, 9, 20])
			line.call([8.5, 9.5, 15.5, 16.5])
		"whole":  # four corners of a frame
			for k in [[4, 9, 4, 4, 9, 4], [15, 4, 20, 4, 20, 9], [20, 15, 20, 20, 15, 20], [9, 20, 4, 20, 4, 15]]:
				line.call(k)
		"brush":
			line.call([20, 3, 11, 13])
			fill.call([11, 11.5, 13.5, 14, 11, 19, 4, 21, 6, 14.5])
		"note":
			line.call([5, 19, 6, 14.5, 16.5, 4, 20, 7.5, 9.5, 18, 5, 19])
			line.call([14, 6.5, 17.5, 10])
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
