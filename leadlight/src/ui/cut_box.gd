class_name CutBox
extends StyleBox
## Backs every panel and button. The colour says what it is cut from: ivory is paper, amber is wax,
## stone is slate. Edges wander a little, as if cut by hand, and a black ink line of uneven width
## runs round them.

const LINE := Color("17131c")
const LIGHT := Color(1, 0.98, 0.92)

var fill := Color.TRANSPARENT
var rim := Color.TRANSPARENT  # a drawn frame, for the chosen one and for high contrast
var rim_width := 0
var lifted := false  # casts a shadow on what is below
var trim := 0.0  # empty space above and below, so that slim paper is still easy to touch
var runs_off := false  # the lower edge lies past the screen


func _draw(to: RID, rect: Rect2) -> void:
	rect = rect.grow_individual(0, -trim, 0, -trim)
	if rect.size.x < 4 or rect.size.y < 4:
		return
	if runs_off:
		rect.size.y += 24
	var pts := outline(rect)
	if lifted:
		_cast(to, rect, Vector2(6, 9), 4.0, 0.15)
	if fill.a == 1:
		var wax := fill.s > 0.6 and fill.v > 0.5
		var paper := not wax and fill.v > 0.6
		if not lifted:
			_cast(to, rect, Vector2(2.5, 4), 1.5, 0.12)
		# The ink line is what shows between two outlines, so it swells and thins as a pen does.
		_shape(to, pts, LINE)
		_line(to, pts, LINE, 1.2)
		var inner := outline(rect.grow(-1.7), 57.0)
		if wax:
			_wash(to, inner, rect, fill.lerp(Color("ffd272"), 0.42), fill.lerp(Color("c4581c"), 0.36))
			_bands(to, outline(rect.grow(-4), 57.0), Color(1, 0.95, 0.74, 0.5), Color(0.5, 0.2, 0.05, 0.16), 2.0)
		elif paper:
			_wash(to, inner, rect, fill.lerp(Color.WHITE, 0.5), fill.lerp(Color("e2cfae"), 0.3))
		else:
			_wash(to, inner, rect, fill.lerp(Color("7f93ad"), 0.14), fill.lerp(Color("0d0a18"), 0.24))
			_bands(to, outline(rect.grow(-4), 57.0), Color(LIGHT, 0.16), Color(0, 0, 0, 0.16), 1.6)
		# Only lines are drawn smooth here, so one covers the steps of the inner outline.
		_line(to, inner, LINE, 1.2)
	elif fill.a > 0:
		_shape(to, pts, fill)
	if rim_width:
		_line(to, outline(rect.grow(-rim_width * 0.5)), rim, rim_width)


## Corners are round and the sides bend by a unit or two. "turn" gives another hand.
static func outline(rect: Rect2, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var least := minf(rect.size.x, rect.size.y)
	var round_by := minf(9.0, least * 0.25)
	var seed_at := roundf(rect.size.x) * 0.37 + roundf(rect.size.y) * 0.71 + turn
	var bend := minf(1.0, least / 60.0)
	var a := rect.position
	var b := rect.end
	var corners: Array[Vector2] = [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	for i in 4:
		var from := corners[i]
		var to := corners[(i + 1) % 4]
		var long := from.distance_to(to) - 2 * round_by
		var way := (to - from).normalized()
		var inward := Vector2(-way.y, way.x)
		var steps := maxi(1, int(long / 22))
		for k in steps + 1:
			var t := float(k) / steps
			var s := t * long + i * 131.0 + seed_at
			var dent := (0.9 + 0.75 * sin(s * 0.037) + 0.5 * sin(s * 0.111 + 1.3)) * bend
			out.append(from + way * (round_by + long * t) + inward * dent)
		var middle := to - way * round_by + inward * round_by
		for k in [1, 2]:
			out.append(middle + (-inward).rotated(PI / 2 * k / 3.0) * (round_by - 0.5 * bend))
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


## A soft shadow: a few faint shapes, each a little larger.
static func _cast(to: RID, rect: Rect2, off: Vector2, spread: float, dark: float) -> void:
	for k in 3:
		var r := rect.grow(spread * (k - 1))
		r.position += off
		if r.size.x > 4 and r.size.y > 4:
			_shape(to, outline(r), Color(0.05, 0.02, 0.1, dark))


## Fades from one colour at the top left to another at the bottom right.
static func _wash(to: RID, pts: PackedVector2Array, rect: Rect2, from: Color, till: Color) -> void:
	var tints := PackedColorArray()
	for p in pts:
		var at := (p - rect.position) / rect.size
		tints.append(from.lerp(till, clampf(at.y * 0.8 + at.x * 0.2, 0, 1)))
	RenderingServer.canvas_item_add_polygon(to, pts, tints)


static func _shape(to: RID, pts: PackedVector2Array, c: Color) -> void:
	RenderingServer.canvas_item_add_polygon(to, pts, PackedColorArray([c]))


static func _line(to: RID, pts: PackedVector2Array, c: Color, wide: float) -> void:
	var ring := pts.duplicate()
	ring.append(pts[0])
	RenderingServer.canvas_item_add_polyline(to, ring, PackedColorArray([c]), wide, true)
