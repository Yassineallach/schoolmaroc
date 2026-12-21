class_name WindowArt
extends Control
## An island's great window, with a shard of glass for every pane restored.

const DARK := Color("4a5660")

var island := 0
var glass_material: ShaderMaterial  # the big view lights the glass, the journal leaves it flat
var _glass: Control


func _ready() -> void:
	_glass = Control.new()
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.material = glass_material
	_glass.draw.connect(_draw_glass)
	add_child(_glass)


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
	draw_colored_polygon(frame, Kit.LEAD)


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
		out.append({"lit": lit, "colour": Kit.GLASS[(n * 3 + island) % Kit.GLASS.size()] if lit else DARK, "strips": strips})
	return out


func _draw_glass() -> void:
	for piece: Dictionary in pieces():
		for quad: PackedVector2Array in piece.strips:
			# Alpha tells the shader whether the light comes through.
			_glass.draw_colored_polygon(quad, Color(piece.colour, 1.0 if piece.lit or glass_material == null else 0.5))
