class_name CutBox
extends StyleBox
## Backs every panel and button. The colour says what it is cut from: ivory is paper with an
## inked edge, amber is wax, stone is slate. Edges wander a little, as if cut by hand.

const PAPER := preload("res://assets/bench/paper.png")
const LIGHT := Color(1, 0.98, 0.92)

var fill := Color.TRANSPARENT
var rim := Color.TRANSPARENT  # a drawn frame, for the chosen one and for high contrast
var rim_width := 0
var lifted := false  # casts a shadow on what is below
var runs_off := false  # the lower edge lies past the screen


func _draw(to: RID, rect: Rect2) -> void:
	if rect.size.x < 4 or rect.size.y < 4:
		return
	if runs_off:
		rect.size.y += 24
	var pts := outline(rect)
	if lifted:
		for k in 4:
			_shape(to, _moved(outline(rect.grow(3.0 - k * 2.0)), Vector2(4, 6)), Color(0, 0, 0, 0.13))
	if fill.a > 0:
		var wax := fill.s > 0.6 and fill.v > 0.5
		var paper := not wax and fill.v > 0.6
		if fill.a < 1:
			_shape(to, pts, fill)
		else:
			_shape(to, pts, fill, PAPER)
			if wax:
				_wax(to, rect)
			elif not paper:
				_edge_light(to, pts, 0.16, 0.35)
			var ink := Color(Kit.INK, 0.78 if fill.is_equal_approx(Kit.IVORY) else 0.42) if paper else fill.darkened(0.5)
			_line(to, pts, ink, 2.4 if paper else 2.0)
	if rim_width:
		_line(to, outline(rect.grow(-rim_width * 0.5)), rim, rim_width)


## Corners are cut small and the sides bend by a unit or two.
static func outline(rect: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cut := minf(5.0, minf(rect.size.x, rect.size.y) * 0.2)
	var seed_at := roundf(rect.size.x) * 0.37 + roundf(rect.size.y) * 0.71
	var bend := minf(1.0, minf(rect.size.x, rect.size.y) / 60.0)
	var a := rect.position
	var b := rect.end
	var sides: Array = [[Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y)], [Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut)],
			[Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y)], [Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)]]
	for i in 4:
		var from: Vector2 = sides[i][0]
		var to: Vector2 = sides[i][1]
		var long := from.distance_to(to)
		var inward := (to - from).normalized().orthogonal() * -1.0
		var steps := maxi(1, int(long / 22))
		for k in steps + 1:
			var t := float(k) / steps
			var s := t * long + i * 131.0 + seed_at
			var dent := (1.0 + 0.75 * sin(s * 0.037) + 0.5 * sin(s * 0.111 + 1.3)) * bend
			out.append(from.lerp(to, t) + inward * dent)
	return out


## A pressed seal: light on the upper left lip, shade on the lower right.
func _wax(to: RID, rect: Rect2) -> void:
	for k in 3:
		_edge_light(to, outline(rect.grow(-1.5 - k * 1.6)), 0.34 - k * 0.1, 0.22 - k * 0.06)


func _edge_light(to: RID, pts: PackedVector2Array, light: float, shade: float) -> void:
	var tints := PackedColorArray()
	var ring := pts.duplicate()
	ring.append(pts[0])
	for i in ring.size():
		var way := (ring[(i + 1) % pts.size()] - ring[(i - 1 + pts.size()) % pts.size()]).normalized().orthogonal()
		var up := way.dot(Vector2(-0.6, -0.8))
		tints.append(Color(LIGHT, light * up) if up > 0 else Color(0, 0, 0, -up * shade))
	RenderingServer.canvas_item_add_polyline(to, ring, tints, 3.0, true)


static func _moved(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0, by) * pts


static func _shape(to: RID, pts: PackedVector2Array, c: Color, paper: Texture2D = null) -> void:
	if paper == null:
		RenderingServer.canvas_item_add_polygon(to, pts, PackedColorArray([c]))
		return
	var uvs := PackedVector2Array()
	for p in pts:
		uvs.append(p / 256.0)
	RenderingServer.canvas_item_add_polygon(to, pts, PackedColorArray([c]), uvs, paper.get_rid())


static func _line(to: RID, pts: PackedVector2Array, c: Color, wide: float) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to, ring, PackedColorArray([c]), wide, true)
