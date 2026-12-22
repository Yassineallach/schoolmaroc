class_name CutBox
extends StyleBox
## Backs every panel and button. The colour says what it is cut from: ivory is paper with an
## inked edge, amber is wax, stone is slate. Edges wander a little, as if cut by hand.
## Colours are flat, with a band of light or shade along the edges and a line of ink.

const LINE := Color("17131c")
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
		_shape(to, Transform2D(0, Vector2(5, 7)) * pts, Color(0.04, 0.03, 0.07, 0.42))
	if fill.a > 0:
		_shape(to, pts, fill)
		if fill.a == 1:
			var wax := fill.s > 0.6 and fill.v > 0.5
			var paper := not wax and fill.v > 0.6
			if wax:
				_bands(to, outline(rect.grow(-4)), Color(1, 0.93, 0.7, 0.75), Color(0.5, 0.2, 0.05, 0.4), 3.5)
			elif paper:
				_bands(to, outline(rect.grow(-3)), Color(1, 1, 1, 0.6), Color(0.45, 0.33, 0.2, 0.25), 3.0)
			else:
				_bands(to, outline(rect.grow(-3)), Color(LIGHT, 0.2), Color(0, 0, 0, 0.3), 2.5)
			_line(to, pts, LINE, 3.0)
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


## Light along the upper left edges and shade along the lower right ones.
func _bands(to: RID, pts: PackedVector2Array, light: Color, shade: Color, wide: float) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	var tints := PackedColorArray()
	for i in ring.size():
		var way := (ring[(i + 1) % pts.size()] - ring[(i - 1 + pts.size()) % pts.size()]).normalized().orthogonal()
		tints.append(light if way.dot(Vector2(-0.6, -0.8)) > 0 else shade)
	RenderingServer.canvas_item_add_polyline(to, ring, tints, wide, true)


static func _shape(to: RID, pts: PackedVector2Array, c: Color) -> void:
	RenderingServer.canvas_item_add_polygon(to, pts, PackedColorArray([c]))


static func _line(to: RID, pts: PackedVector2Array, c: Color, wide: float) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to, ring, PackedColorArray([c]), wide, true)
