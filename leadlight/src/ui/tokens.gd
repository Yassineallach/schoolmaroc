class_name Tokens
## Draws clue studs: ivory enamel with a dark rim, readable on any glass.

const SYMBOL_COLOURS: Array[Color] = [Color("a81f30"), Color("1f4f9e"), Color("8a5200"), Color("1c6b41")]
const SHADE := Color("c7b190")  # enamel at the lower right
const SHINE := Color("fffaf0")  # and at the upper left
const CAST := Color(0.05, 0.02, 0.1, 0.13)
const SYMBOL_NAMES: Array[String] = ["Circle", "Square", "Triangle", "Diamond"]


static func draw(ci: CanvasItem, clue: Dictionary, at: Vector2, cell: float) -> void:
	var n := int(clue.get("n", 0))
	match clue.t:
		"area":
			_stud(ci, at, cell * 0.32)
			_number(ci, str(n), at, cell * 0.46)
		"symbol":
			_stud(ci, at, cell * 0.32)
			symbol(ci, n, at, cell * 0.19)
		"poly":
			_plate(ci, at, cell * 0.33)
			shape(ci, Shapes.parse(clue.shape), at, cell * 0.5, Kit.INK)
		"palisade":
			_palisade(ci, n, at, cell)
		"compass":
			_compass(ci, clue.reach, at, cell)
		"watch":
			var r := cell * 0.24
			var p := PackedVector2Array([at + Vector2(0, -r), at + Vector2(r, 0), at + Vector2(0, r), at + Vector2(-r, 0)])
			var o := PackedVector2Array()
			for q in p:
				o.append(at + (q - at) * 1.28)
			ci.draw_colored_polygon(o, Kit.LEAD)
			ci.draw_colored_polygon(p, Kit.IVORY)
			_number(ci, str(n), at, cell * 0.32)
		"gemini":
			_stud(ci, at, cell * 0.2)
			for x in [-1, 1]:
				ci.draw_line(at + Vector2(x * cell * 0.055, -cell * 0.09), at + Vector2(x * cell * 0.055, cell * 0.09), Kit.INK, cell * 0.05)
			for y in [-1, 1]:
				ci.draw_line(at + Vector2(-cell * 0.11, y * cell * 0.1), at + Vector2(cell * 0.11, y * cell * 0.1), Kit.INK, cell * 0.03)
		"delta":
			_stud(ci, at, cell * 0.2)
			_triangle(ci, at + Vector2(0, cell * 0.015), cell * 0.12, Kit.INK)
			_triangle(ci, at + Vector2(0, cell * 0.02), cell * 0.05, Kit.IVORY)
		"ineq":
			_stud(ci, at, cell * 0.2)
			var turn := (0.0 if n == 1 else PI) + (0.0 if int(clue.get("d", 0)) == 0 else PI / 2)
			var pts := PackedVector2Array()
			for q: Vector2 in [Vector2(-0.07, -0.1), Vector2(0.09, 0), Vector2(-0.07, 0.1)]:
				pts.append(at + (q * cell).rotated(turn))
			ci.draw_polyline(pts, Kit.INK, cell * 0.055, true)
		"diff":
			_plate(ci, at, cell * 0.18)
			_number(ci, str(n), at, cell * 0.32)


static func _stud(ci: CanvasItem, at: Vector2, r: float) -> void:
	for k in 3:
		ci.draw_circle(at + Vector2(r, r * 1.35) * 0.12, r * (1.12 + 0.08 * k), CAST, true, -1, true)
	ci.draw_circle(at, r * 1.12, Kit.LEAD, true, -1, true)
	# Each layer is smaller, lighter and closer to the light, so the enamel looks domed.
	for k in 5:
		var t := k / 4.0
		ci.draw_circle(at - Vector2(0.06, 0.08) * r * t, r * (1.0 - 0.17 * t), SHADE.lerp(Kit.IVORY, sqrt(t)), true, -1, true)
	ci.draw_arc(at, r * 0.9, PI * 1.02, PI * 1.72, 20, SHINE, r * 0.07, true)


static func _plate(ci: CanvasItem, at: Vector2, r: float) -> void:
	var v := Vector2(r, r)
	for k in 3:
		ci.draw_rect(Rect2(at - v * (1.12 + 0.07 * k) + Vector2(r, r * 1.35) * 0.12, v * (2.24 + 0.14 * k)), CAST)
	ci.draw_rect(Rect2(at - v * 1.13, v * 2.26), Kit.LEAD)
	_tile(ci, at, r, SHINE, Kit.IVORY_DOWN, SHADE)
	_tile(ci, at - v * 0.02, r * 0.87, SHINE.lerp(Kit.IVORY, 0.4), Kit.IVORY, Kit.IVORY.lerp(SHADE, 0.3))


## A square that fades from its upper left corner to its lower right one.
static func _tile(ci: CanvasItem, at: Vector2, r: float, from: Color, mid: Color, till: Color) -> void:
	ci.draw_polygon([at + Vector2(-r, -r), at + Vector2(r, -r), at + Vector2(r, r), at + Vector2(-r, r)], [from, mid, till, mid])


static func _number(ci: CanvasItem, text: String, at: Vector2, size: float) -> void:
	var s := maxi(8, int(size * (1.0 if text.length() < 2 else 0.85)))
	var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	ci.draw_string(Kit.bold, at + Vector2(-w / 2, s * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.INK)


static func _triangle(ci: CanvasItem, at: Vector2, r: float, c: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 1.05, r * 0.8), at + Vector2(-r * 1.05, r * 0.8)]), c)


static func symbol(ci: CanvasItem, kind: int, at: Vector2, r: float) -> void:
	var c := SYMBOL_COLOURS[kind]
	match kind:
		0:
			ci.draw_circle(at, r, c, true, -1, true)
		1:
			ci.draw_rect(Rect2(at - Vector2(r, r) * 0.88, Vector2(r, r) * 1.76), c)
		2:
			_triangle(ci, at, r * 1.12, c)
		3:
			var d := r * 1.2
			ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -d), at + Vector2(d, 0), at + Vector2(0, d), at + Vector2(-d, 0)]), c)


## Four counts around a small cross. A blank side shows only its arm.
static func _compass(ci: CanvasItem, reach: Array, at: Vector2, cell: float) -> void:
	_plate(ci, at, cell * 0.35)
	for d in 4:
		var way: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][d]
		var shown := int(reach[d]) >= 0
		ci.draw_line(at, at + way * cell * (0.09 if shown else 0.24), Color(Kit.INK, 1.0 if shown else 0.4), maxf(1.5, cell * 0.035))
		if shown:
			_number(ci, str(int(reach[d])), at + way * cell * 0.22, cell * 0.29)


## Closed sides are thick, open sides a thin line.
static func _palisade(ci: CanvasItem, n: int, at: Vector2, cell: float) -> void:
	_plate(ci, at, cell * 0.3)
	var closed: Array = [[], [3], [0, 3], [1, 3], [0, 2, 3], [0, 1, 2, 3]][n]
	var r := cell * 0.18
	var corner: Array[Vector2] = [Vector2(r, -r), Vector2(r, r), Vector2(-r, r), Vector2(-r, -r)]
	for side in 4:
		var a := at + corner[side]
		var b := at + corner[(side + 1) % 4]
		ci.draw_line(a, b, Color(Kit.INK, 0.4), maxf(1.5, cell * 0.018))
	for side: int in closed:
		var a := at + corner[side]
		var b := at + corner[(side + 1) % 4]
		var ext := (b - a).normalized() * cell * 0.035
		ci.draw_line(a - ext, b + ext, Kit.INK, cell * 0.07)


static func shape(ci: CanvasItem, cells: Array[Vector2i], at: Vector2, extent: float, c: Color) -> void:
	var hi := Vector2i.ZERO
	for p in cells:
		hi = hi.max(p)
	var u := extent / maxf(2.6, maxi(hi.x, hi.y) + 1)
	var origin := at - Vector2(hi + Vector2i.ONE) * u / 2
	for p in cells:
		ci.draw_rect(Rect2(origin + Vector2(p) * u + Vector2.ONE * u * 0.05, Vector2.ONE * u * 0.9), c)


## A clue in words, for the reader. "side" is where its line lies, seen from the cell.
static func words(clue: Dictionary, side := "") -> String:
	var n := int(clue.get("n", 0))
	match clue.t:
		"area":
			return "Number %d" % n
		"symbol":
			return "Symbol: " + SYMBOL_NAMES[n].to_lower()
		"poly":
			var lines := PackedStringArray()
			for row: String in str(clue.shape).split("/"):
				lines.append(", ".join(Array(row.split("")).map(func(ch: String) -> String: return "cell" if ch == "X" else "gap")))
			return "Small shape: " + "; then ".join(lines)
		"palisade":
			return "Lead mark, %d" % n
		"compass":
			var parts := PackedStringArray()
			for d in 4:
				if int(clue.reach[d]) >= 0:
					parts.append("%s %d" % [["right", "down", "left", "up"][d], int(clue.reach[d])])
			return "Compass: " + ", ".join(parts)
		"watch":
			return "Corner number %d" % n
		"gemini":
			return "Same-shape sign %s" % side
		"delta":
			return "Different-shape sign %s" % side
		"ineq":
			var here := (n == 1) == (side in ["right", "below"])
			return "Size sign %s: the bigger piece is %s" % [side, "on this side" if here else "across it"]
		"diff":
			return "Size difference %d %s" % [n, side]
	return ""
