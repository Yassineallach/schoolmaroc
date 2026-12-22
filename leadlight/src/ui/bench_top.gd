class_name BenchTop
extends Control
## The wood under a page and the things lying on it. A bench tells islands apart.

const WOOD := preload("res://assets/bench/wood.png")
const PROPS := {
	"offcuts": preload("res://assets/bench/offcuts.png"), "slivers": preload("res://assets/bench/slivers.png"),
	"coil": preload("res://assets/bench/coil.png"), "cutter": preload("res://assets/bench/cutter.png"),
	"iron": preload("res://assets/bench/iron.png"), "pencil": preload("res://assets/bench/pencil.png"),
	"nails": preload("res://assets/bench/nails.png"), "leaves": preload("res://assets/bench/leaves.png"),
	"rose": preload("res://assets/bench/rose.png"), "petals": preload("res://assets/bench/petals.png"),
	"stones": preload("res://assets/bench/stones.png"), "feather": preload("res://assets/bench/feather.png"),
	"key": preload("res://assets/bench/key.png"), "dividers": preload("res://assets/bench/dividers.png"),
	"candle": preload("res://assets/bench/candle.png"),
}
## Wood in shadow and in light, then what lies on it, the most telling thing first.
const SCENES: Array[Dictionary] = [
	{"dark": Color("1c120c"), "pale": Color("6b472d"), "props": ["offcuts", "cutter", "coil"]},  # the player's own workshop
	{"dark": Color("1d140d"), "pale": Color("715033"), "props": ["leaves", "coil", "offcuts"]},
	{"dark": Color("20100d"), "pale": Color("70392a"), "props": ["rose", "petals", "slivers"]},
	{"dark": Color("16171a"), "pale": Color("565550"), "props": ["stones", "feather", "nails"]},
	{"dark": Color("150e0d"), "pale": Color("503328"), "props": ["dividers", "key", "slivers"]},
	{"dark": Color("0e131a"), "pale": Color("38465a"), "props": ["candle", "pencil", "dividers"]},
	{"dark": Color("160c10"), "pale": Color("4d2a2f"), "props": ["candle", "iron", "key"]},
]

## The bench of each island. The first six have their own, later ones go back to them.
const SCENE_OF: Array[int] = [1, 2, 3, 4, 5, 6, 1, 2, 4, 5, 3, 1, 2, 4, 3, 5, 3, 6, 5, 2, 1, 3, 5, 4, 1, 5, 3, 4, 5, 1, 6, 3, 2, 5, 4, 3, 5, 6, 4, 6]

const GRID := 20.0  # the bench is searched for free places in squares of this size
const TURNS: Array[float] = [0.18, -0.24, 0.1]

var scene := 0
var _spots := {}  # name -> [middle, scale]
var _wood: ColorRect
var _props: Control


func _init(island := -1) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_wood = ColorRect.new()
	_wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wood.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wood.material = ShaderMaterial.new()
	_wood.material.shader = preload("res://assets/shaders/bench.gdshader")
	_wood.material.set_shader_parameter("wood", WOOD)
	add_child(_wood)
	_props = Control.new()
	_props.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_props.set_anchors_preset(Control.PRESET_FULL_RECT)
	_props.draw.connect(_draw_props)
	add_child(_props)
	resized.connect(func() -> void: set_uniform("extent", size))
	dress(island)


func set_uniform(key: String, value: Variant) -> void:
	(_wood.material as ShaderMaterial).set_shader_parameter(key, value)


func dress(island: int) -> void:
	scene = SCENE_OF[island] if island >= 0 else 0
	for tone in ["dark", "pale"]:
		var c: Color = SCENES[scene][tone]
		set_uniform(tone, Vector3(c.r, c.g, c.b))
	_spots.clear()
	_props.queue_redraw()


func light_from(r: Rect2) -> void:
	set_uniform("light_at", r.get_center())
	set_uniform("pane", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))


## The colours that the pane throws on the bench, one pixel per cell.
func cast(colours: Image) -> void:
	if colours:
		set_uniform("stain", ImageTexture.create_from_image(colours))


## Finds places for the props. They stay off everything in "taken", such as cells and bare
## text, and may lie partly under what is in "covers" or past the edge of the screen.
func arrange(taken: Array[Rect2], covers: Array[Rect2]) -> void:
	var wide := int(size.x / GRID)
	var high := int(size.y / GRID)
	if wide < 1 or high < 1:
		return
	var hard := _sums(taken, wide, high)
	var soft := _sums(covers, wide, high)
	var kept := {}
	var laid: Array[Rect2] = []
	for k in SCENES[scene].props.size():
		var id: String = SCENES[scene].props[k]
		var best: Array = []
		var top := 0.0
		if _spots.has(id) and _worth(_body(id, _spots[id]), hard, soft, laid, wide, high) > 0:
			best = _spots[id]  # what lies well stays where it is
		else:
			for scale_by: float in [1.0, 0.8]:
				for y in range(0, high + 1, 2):
					for x in range(0, wide + 1, 2):
						var spot := [Vector2(x, y) * GRID, scale_by]
						var worth := _worth(_body(id, spot), hard, soft, laid, wide, high)
						if worth > top:
							top = worth
							best = spot
				if not best.is_empty():
					break
		if not best.is_empty():
			kept[id] = best
			laid.append(_body(id, best))
	_spots = kept
	_props.queue_redraw()


## The part of a prop that must not be crowded. Its picture has a soft margin round it.
func _body(id: String, spot: Array) -> Rect2:
	var s: Vector2 = (PROPS[id] as Texture2D).get_size() / 2 * spot[1] * 0.86
	return Rect2(spot[0] - s / 2, s)


## Zero where a prop cannot lie, else more for being in full view and far from the others.
func _worth(r: Rect2, hard: PackedInt32Array, soft: PackedInt32Array, laid: Array[Rect2], wide: int, high: int) -> float:
	if _covered(hard, r, wide, high) > 0:
		return 0.0
	var seen := r.intersection(Rect2(Vector2.ZERO, size)).get_area() / r.get_area()
	seen -= _covered(soft, r, wide, high) * GRID * GRID / r.get_area()
	if seen < 0.62:
		return 0.0
	var alone := 600.0
	for other in laid:
		if other.grow(20).intersects(r):
			return 0.0
		alone = minf(alone, other.get_center().distance_to(r.get_center()))
	return 0.2 + seen + alone / 600.0


## Running totals of the covered squares, so that any block is counted in one step.
func _sums(rects: Array[Rect2], wide: int, high: int) -> PackedInt32Array:
	var full := PackedByteArray()
	full.resize(wide * high)
	for r in rects:
		for y in range(maxi(0, int(r.position.y / GRID)), mini(high, ceili(r.end.y / GRID))):
			for x in range(maxi(0, int(r.position.x / GRID)), mini(wide, ceili(r.end.x / GRID))):
				full[y * wide + x] = 1
	var out := PackedInt32Array()
	out.resize((wide + 1) * (high + 1))
	for y in high:
		var line := 0
		for x in wide:
			line += full[y * wide + x]
			out[(y + 1) * (wide + 1) + x + 1] = out[y * (wide + 1) + x + 1] + line
	return out


func _covered(sums: PackedInt32Array, r: Rect2, wide: int, high: int) -> int:
	var x0 := clampi(int(r.position.x / GRID), 0, wide)
	var x1 := clampi(ceili(r.end.x / GRID), 0, wide)
	var y0 := clampi(int(r.position.y / GRID), 0, high) * (wide + 1)
	var y1 := clampi(ceili(r.end.y / GRID), 0, high) * (wide + 1)
	return sums[y1 + x1] - sums[y0 + x1] - sums[y1 + x0] + sums[y0 + x0]


func _draw_props() -> void:
	for id: String in _spots:
		var t: Texture2D = PROPS[id]
		var s := t.get_size() / 2 * float(_spots[id][1])
		_props.draw_set_transform(_spots[id][0], TURNS[SCENES[scene].props.find(id)])
		_props.draw_texture_rect(t, Rect2(-s / 2, s), false)
	_props.draw_set_transform(Vector2.ZERO)
