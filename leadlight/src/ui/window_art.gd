class_name WindowArt
extends Control
## An island's great window, with a shard of glass for every pane restored.

const DARK := Color("4a5660")
const METAL := {"silver": Color("8f9ba5"), "gold": Color("b07f33")}

var island := 0
var glass_material: ShaderMaterial  # set by the big view, which moves its light
var _glass: Control
var _edges: Control


func _ready() -> void:
	_glass = Control.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.material = glass_material if glass_material else Kit.glass_material()
	_glass.draw.connect(_draw_glass)
	add_child(_glass)
	_edges = Control.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	_edges.draw.connect(_draw_edges)
	add_child(_edges)


## Height of the window for a width of 1.
static func shape(i: int) -> float:
	var s := IslandBuilder.window_size(i)
	return (s.y + 0.3) / (s.x * 2 + 0.3)


func _scale() -> float:
	var s := IslandBuilder.window_size(island)
	return minf(size.x / (s.x * 2 + 0.3), size.y / (s.y + 0.3))


func _base() -> Vector2:
	var k := _scale()
	return Vector2(size.x / 2, minf(size.y, (IslandBuilder.window_size(island).y + 0.3) * k) - 0.1 * k)


func _draw() -> void:
	var s := IslandBuilder.window_size(island)
	var frame := PackedVector2Array()
	for side in [-1, 1]:
		for t in 41:
			var v := sin(PI / 2 * (t / 40.0 if side == -1 else 1.0 - t / 40.0))
			frame.append(_base() + Vector2(side * (IslandBuilder.arch(v) * s.x + 0.12), -v * (s.y + 0.12) + (0.1 if v == 0 else 0.0)) * _scale())
	draw_colored_polygon(frame, metal())
	_light(self, frame, 1.0)


func show_island(i: int) -> void:
	island = i
	for part: Control in [self, _glass, _edges]:
		if part:
			part.queue_redraw()


## Lead, or silver and then gold once the window is whole.
func metal() -> Color:
	return METAL.get(Levels.window_state(island), Kit.LEAD)


## Light on the edges that face the upper left and shade on the others. "raised" is 1 round
## the outside of the frame and -1 round a shard, where the lead stands above the glass.
func _light(ci: Control, pts: PackedVector2Array, raised: float) -> void:
	var tints := PackedColorArray()
	var ring := pts.duplicate()
	ring.append(pts[0])
	var middle := Vector2.ZERO
	for p in pts:
		middle += p / pts.size()
	var shine := metal().lightened(0.45) if metal() != Kit.LEAD else Kit.LEAD_SHINE
	for i in ring.size():
		var out := (ring[(i + 1) % pts.size()] - ring[(i - 1 + pts.size()) % pts.size()]).orthogonal().normalized()
		if out.dot(ring[i] - middle) < 0:
			out = -out
		var up := out.dot(Vector2(-0.6, -0.8)) * raised
		tints.append(Color(shine, up) if up > 0 else Color(0, 0, 0, -up * 0.75))
	ci.draw_polyline_colors(ring, tints, clampf(_scale() * 0.035, 1.5, 6.0), true)


func _draw_edges() -> void:
	for piece: Dictionary in pieces():
		_light(_edges, piece.outline, -1.0)


## Each shard as its colour and its strips of glass, in this control's space.
func pieces() -> Array:
	var out: Array = []
	var ids := Levels.visible_ids(island)
	var shards := IslandBuilder.shards(island, 16 if glass_material else 5)
	for n in shards.size():
		var pts := PackedVector2Array()
		var mid := Vector2.ZERO
		for q: Vector2 in shards[n]:
			mid += q / shards[n].size()
		for q: Vector2 in shards[n]:
			var p := q + (mid - q).normalized() * 0.07
			pts.append(_base() + Vector2(p.x, -(p.y - 0.35)) * _scale())
		var strips: Array[PackedVector2Array] = []
		var m := pts.size()
		for j in m / 2 - 1:
			var quad := PackedVector2Array([pts[j], pts[m - 1 - j], pts[m - 2 - j], pts[j + 1]])
			if quad[2].distance_to(quad[3]) < 0.5:
				quad.remove_at(3)
			strips.append(quad)
		var lit := Save.is_solved(ids[n])
		out.append({"lit": lit, "colour": Kit.glass_code((n * 3 + island) % Kit.GLASSES) if lit else Color(DARK, 0.5), "strips": strips, "outline": pts})
	return out


func _draw_glass() -> void:
	for piece: Dictionary in pieces():
		for quad: PackedVector2Array in piece.strips:
			_glass.draw_colored_polygon(quad, piece.colour)
