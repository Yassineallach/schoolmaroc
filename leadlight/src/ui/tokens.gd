class_name Tokens
## Draws clues so that they read on any glass: numbers and jewels lie on it with a dark rim, signs
## are small square tiles.

const SYMBOL_COLOURS: Array[Color] = [Color("a81f30"), Color("1f4f9e"), Color("8a5200"), Color("1c6b41")]
const SHADE := Color("c7b190")  # enamel at the lower right
const SHINE := Color("fffaf0")  # and at the upper left
const CAST := Color(0.05, 0.02, 0.1, 0.13)
const SYMBOL_NAMES: Array[String] = ["Circle", "Square", "Triangle", "Diamond"]


static func draw(ci: CanvasItem, clue: Dictionary, at: Vector2, cell: float) -> void:
	var n := int(clue.get("n", 0))
	match clue.t:
		"area":
			_figure(ci, str(n), at, cell * 0.6)
		"symbol":
			symbol(ci, n, at, cell * 0.27)
		"poly":
			var cells := Shapes.parse(clue.shape)
			shape(ci, cells, at + Vector2(cell, cell * 1.35) * 0.03, cell * 0.6, Color(0.05, 0.02, 0.1, 0.35), 1.18)
			shape(ci, cells, at, cell * 0.6, Kit.LEAD, 1.18)
			shape(ci, cells, at, cell * 0.6, Kit.IVORY, 0.8)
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
			_plate(ci, at, cell * 0.17)
			for x in [-1, 1]:
				ci.draw_line(at + Vector2(x * cell * 0.055, -cell * 0.09), at + Vector2(x * cell * 0.055, cell * 0.09), Kit.INK, cell * 0.05)
			for y in [-1, 1]:
				ci.draw_line(at + Vector2(-cell * 0.11, y * cell * 0.1), at + Vector2(cell * 0.11, y * cell * 0.1), Kit.INK, cell * 0.03)
		"delta":
			_plate(ci, at, cell * 0.17, true)
			_triangle(ci, at + Vector2(0, cell * 0.015), cell * 0.12, Kit.IVORY)
			_triangle(ci, at + Vector2(0, cell * 0.02), cell * 0.05, Kit.INK)
		"ineq":
			_plate(ci, at, cell * 0.17)
			var turn := (0.0 if n == 1 else PI) + (0.0 if int(clue.get("d", 0)) == 0 else PI / 2)
			var pts := PackedVector2Array()
			for q: Vector2 in [Vector2(-0.07, -0.1), Vector2(0.09, 0), Vector2(-0.07, 0.1)]:
				pts.append(at + (q * cell).rotated(turn))
			ci.draw_polyline(pts, Kit.INK, cell * 0.055, true)
		"diff":
			_plate(ci, at, cell * 0.18)
			_number(ci, str(n), at, cell * 0.32)


## "dark" turns it into slate, to be told from its opposite at a glance.
static func _plate(ci: CanvasItem, at: Vector2, r: float, dark := false) -> void:
	var v := Vector2(r, r)
	for k in 3:
		ci.draw_rect(Rect2(at - v * (1.12 + 0.07 * k) + Vector2(r, r * 1.35) * 0.12, v * (2.24 + 0.14 * k)), CAST)
	ci.draw_rect(Rect2(at - v * 1.13, v * 2.26), Kit.LEAD)
	if dark:
		_tile(ci, at, r, Kit.LEAD_SHINE, Kit.STONE_UP, Kit.LEAD)
		_tile(ci, at, r * 0.87, Kit.STONE_UP, Kit.STONE, Kit.LEAD)
		return
	_tile(ci, at, r, SHINE, Kit.IVORY_DOWN, SHADE)
	_tile(ci, at - v * 0.02, r * 0.87, SHINE.lerp(Kit.IVORY, 0.4), Kit.IVORY, Kit.IVORY.lerp(SHADE, 0.3))


## An ivory number set straight into the glass.
static func _figure(ci: CanvasItem, text: String, at: Vector2, size: float) -> void:
	var s := maxi(8, int(size * (1.0 if text.length() < 2 else 0.85)))
	var from := at + Vector2(-Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x / 2, s * 0.32)
	var rim := maxi(3, int(s * 0.2))
	ci.draw_string_outline(Kit.bold, from + Vector2(s, s * 1.35) * 0.04, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, rim, Color(0.05, 0.02, 0.1, 0.35))
	ci.draw_string_outline(Kit.bold, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, rim, Kit.LEAD)
	ci.draw_string(Kit.bold, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, SHINE)


## A square that fades from its upper left corner to its lower right one.
static func _tile(ci: CanvasItem, at: Vector2, r: float, from: Color, mid: Color, till: Color) -> void:
	ci.draw_polygon([at + Vector2(-r, -r), at + Vector2(r, -r), at + Vector2(r, r), at + Vector2(-r, r)], [from, mid, till, mid])


static func _number(ci: CanvasItem, text: String, at: Vector2, size: float) -> void:
	var s := maxi(8, int(size * (1.0 if text.length() < 2 else 0.85)))
	var w := Kit.bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	ci.draw_string(Kit.bold, at + Vector2(-w / 2, s * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, Kit.INK)


static func _triangle(ci: CanvasItem, at: Vector2, r: float, c: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -r), at + Vector2(r * 1.05, r * 0.8), at + Vector2(-r * 1.05, r * 0.8)]), c)


## A cut jewel: a dark setting, a thin bright edge and facets lit from the upper left.
static func symbol(ci: CanvasItem, kind: int, at: Vector2, r: float) -> void:
	var c := SYMBOL_COLOURS[kind]
	var rim := PackedVector2Array()
	match kind:
		0:
			for k in 24:
				rim.append(Vector2.UP.rotated(k * TAU / 24))
		1:
			rim = [Vector2(-0.88, -0.88), Vector2(0.88, -0.88), Vector2(0.88, 0.88), Vector2(-0.88, 0.88)]
		2:
			rim = [Vector2(0, -1.16), Vector2(1.18, 0.88), Vector2(-1.18, 0.88)]
		3:
			rim = [Vector2(0, -1.24), Vector2(1.24, 0), Vector2(0, 1.24), Vector2(-1.24, 0)]
	var ring := func(by: float, off := Vector2.ZERO) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p in rim:
			out.append(at + off + p * r * by)
		return out
	ci.draw_colored_polygon(ring.call(1.2, Vector2(r, r * 1.35) * 0.1), Color(0.05, 0.02, 0.1, 0.35))
	ci.draw_colored_polygon(ring.call(1.18), Kit.LEAD)
	ci.draw_colored_polygon(ring.call(1.0), SHINE)
	ci.draw_colored_polygon(ring.call(0.88), c)
	var outer: PackedVector2Array = ring.call(0.88)
	var inner: PackedVector2Array = ring.call(0.5)
	for k in rim.size():
		var n := (k + 1) % rim.size()
		var lit := (rim[k] + rim[n]).normalized().dot(Vector2(-0.6, -0.8))
		ci.draw_colored_polygon([outer[k], outer[n], inner[n], inner[k]], c.lightened(0.34 * lit) if lit > 0 else c.darkened(-0.34 * lit))
	ci.draw_colored_polygon(inner, c.lightened(0.12))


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


static func shape(ci: CanvasItem, cells: Array[Vector2i], at: Vector2, extent: float, c: Color, fat := 0.9) -> void:
	var hi := Vector2i.ZERO
	for p in cells:
		hi = hi.max(p)
	var u := extent / maxf(2.6, maxi(hi.x, hi.y) + 1)
	var origin := at - Vector2(hi + Vector2i.ONE) * u / 2
	for p in cells:
		ci.draw_rect(Rect2(origin + Vector2(p) * u + Vector2.ONE * u * (1.0 - fat) / 2, Vector2.ONE * u * fat), c)


## A clue in words, for the reader. "side" is where its line lies, seen from the cell.
static func words(clue: Dictionary, side := "") -> String:
	var n := int(clue.get("n", 0))
	var data := {"n": n, "side": Words.of(side)}
	match clue.t:
		"area":
			return Words.fill("Number {number}", {"number": n})
		"symbol":
			return Words.fill("Symbol: {symbol}", {"symbol": Words.of(SYMBOL_NAMES[n])})
		"poly":
			var lines := PackedStringArray()
			for row: String in str(clue.shape).split("/"):
				lines.append(", ".join(Array(row.split("")).map(func(ch: String) -> String: return Words.of("cell" if ch == "X" else "gap"))))
			return Words.fill("Small shape: {rows}", {"rows": "; ".join(lines)})
		"palisade":
			return Words.fill("Lead mark, {n}", data)
		"compass":
			var parts := PackedStringArray()
			for d in 4:
				if int(clue.reach[d]) >= 0:
					parts.append("%s %d" % [Words.of(["right", "below", "left", "above"][d]), int(clue.reach[d])])
			return Words.fill("Compass: {counts}", {"counts": ", ".join(parts)})
		"watch":
			return Words.fill("Corner number {n}", data)
		"gemini":
			return Words.fill("Same-shape sign, {side}", data)
		"delta":
			return Words.fill("Different-shape sign, {side}", data)
		"ineq":
			var here := (n == 1) == (side in ["right", "below"])
			return Words.fill("Size sign, {side}: the bigger piece is on this side" if here else "Size sign, {side}: the bigger piece is across it", data)
		"diff":
			return Words.fill("Size difference {n}, {side}", data)
	return ""
