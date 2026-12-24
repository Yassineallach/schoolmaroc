class_name ScrollBox
extends StyleBox
## A strip of parchment with torn edges, rolled up at both ends.

const ROLL := 21.0
const EDGE := Color("211b1a")
const LIGHT := Color("fdf8ec")
const MID := Color("efe4cf")
const SHADE := Color("d3c0a0")
const DEEP := Color("a98f70")

var open := 1.0:  # how far it is unrolled
	set(v):
		open = v
		emit_changed()
var trim := 0.0  # empty space above and below, so that a slim scroll is still easy to touch
var held := false  # under a finger


static func make(pad := Vector2(12, 12), space := 0.0) -> ScrollBox:
	var s := ScrollBox.new()
	s.trim = space
	s.content_margin_left = ROLL + pad.x
	s.content_margin_right = ROLL + pad.x
	s.content_margin_top = pad.y + space
	s.content_margin_bottom = pad.y + space
	return s


func _draw(to: RID, rect: Rect2) -> void:
	rect = rect.grow_individual(0, -trim, 0, -trim)
	if rect.size.x < ROLL * 3 or rect.size.y < 44:
		return
	var half := maxf(ROLL, rect.size.x / 2 * open)
	var middle := rect.get_center().x
	var sheet := Rect2(middle - half + ROLL * 0.6, rect.position.y + 6, 2 * half - ROLL * 1.2, rect.size.y - 12)
	var seed_at := rect.size.x * 0.37 + rect.size.y * 0.71
	var pts := _torn(sheet, seed_at)
	for k in 3:
		var low := PackedVector2Array()
		for p in pts:
			low.append(p + Vector2(4 + k, 7 + 2 * k))
		RenderingServer.canvas_item_add_polygon(to, low, PackedColorArray([Color(0.05, 0.02, 0.1, 0.13)]))
	var tints := PackedColorArray()
	for p in pts:
		var at := (p - sheet.position) / sheet.size
		tints.append(_tone(MID.lerp(LIGHT, 0.6).lerp(SHADE, clampf(at.y * 0.42 + at.x * 0.12, 0, 1))))
	RenderingServer.canvas_item_add_polygon(to, pts, tints)
	pts.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to, pts, PackedColorArray([EDGE]), 2.2, true)
	# The shade of the rolls on the sheet.
	for side: float in [-1.0, 1.0]:
		var x := middle + side * (half - ROLL)
		var a := Vector2(x, sheet.position.y + 3)
		var b := Vector2(x - side * 9, sheet.end.y - 4)
		var dark := Color(DEEP, 0.5 if side < 0 else 0.3)
		RenderingServer.canvas_item_add_polygon(to, [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)],
				[dark, Color(DEEP, 0), Color(DEEP, 0), dark])
		_roll(to, Rect2(x if side > 0 else x - ROLL, rect.position.y, ROLL, rect.size.y), side, seed_at)


func _tone(c: Color) -> Color:
	return c.darkened(0.1) if held else c


## The sheet from its upper left corner on. Its edges run nearly straight, with a few small tears.
static func _torn(r: Rect2, seed_at: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for row in 2:
		var line := func(x: float) -> float: return 1.5 + 1.1 * sin(x * 0.031 + seed_at + row * 2.0) + 0.6 * sin(x * 0.093 + row)
		var points: Array[Vector2] = []
		var x := 0.0
		var n := 0
		while x < r.size.x:
			points.append(Vector2(x, line.call(x)))
			n += 1
			if _rand(n * 7.3 + row * 91.0 + seed_at) > 0.8 and x > 14 and x < r.size.x - 34:
				# A tear leans to one side and has a small nick beside it.
				var deep := 5.0 + 4.0 * _rand(n * 3.1 + seed_at)
				points.append(Vector2(x + 4, line.call(x) + deep))
				points.append(Vector2(x + 9, line.call(x) + 1.5))
				points.append(Vector2(x + 12, line.call(x) + deep * 0.45))
				x += 15
				points.append(Vector2(x, line.call(x)))
			x += 16
		points.append(Vector2(r.size.x, line.call(r.size.x)))
		if row == 1:
			points.reverse()
		for p in points:
			out.append(Vector2(r.position.x + p.x, r.position.y + p.y if row == 0 else r.end.y - p.y))
	return out


static func _rand(n: float) -> float:
	return absf(fmod(sin(n * 12.9898) * 43758.5453, 1.0))


## One end, rolled towards the reader: a round body and the lip of the sheet on it.
func _roll(to: RID, r: Rect2, side: float, seed_at: float) -> void:
	var lean := 1.4 * sin(seed_at + side)
	var body := PackedVector2Array([Vector2(r.position.x + 1, r.position.y + 2), Vector2(r.position.x + 5, r.position.y - lean),
			Vector2(r.end.x - 4, r.position.y + lean), Vector2(r.end.x, r.position.y + 3), Vector2(r.end.x - 2.4, r.get_center().y),
			Vector2(r.end.x, r.end.y - 3), Vector2(r.end.x - 5, r.end.y + lean), Vector2(r.position.x + 4, r.end.y - lean),
			Vector2(r.position.x, r.end.y - 2), Vector2(r.position.x + 2.4, r.get_center().y)])
	var low := PackedVector2Array()
	for p in body:
		low.append(p + Vector2(4, 6))
	RenderingServer.canvas_item_add_polygon(to, low, PackedColorArray([Color(0.05, 0.02, 0.1, 0.24)]))
	RenderingServer.canvas_item_add_polygon(to, body, PackedColorArray([_tone(MID)]))
	var y0 := r.position.y + 3
	var y1 := r.end.y - 3
	var stops: Array = [[0.13, MID], [0.36, LIGHT], [0.62, LIGHT.lerp(MID, 0.7)], [0.88, SHADE]]
	for k in stops.size() - 1:
		var xa := r.position.x + r.size.x * float(stops[k][0])
		var xb := r.position.x + r.size.x * float(stops[k + 1][0])
		var ca := _tone(stops[k][1])
		var cb := _tone(stops[k + 1][1])
		RenderingServer.canvas_item_add_polygon(to, [Vector2(xa, y0), Vector2(xb, y0), Vector2(xb, y1), Vector2(xa, y1)], [ca, cb, cb, ca])
	var lip := r.position.x + r.size.x * (0.72 if side < 0 else 0.28)
	RenderingServer.canvas_item_add_polyline(to, [Vector2(lip + 1, y0), Vector2(lip - 1, r.get_center().y), Vector2(lip + 0.6, y1)],
			PackedColorArray([Color(EDGE, 0.45)]), 1.3, true)
	body.append(body[0])
	RenderingServer.canvas_item_add_polyline(to, body, PackedColorArray([EDGE]), 2.2, true)
