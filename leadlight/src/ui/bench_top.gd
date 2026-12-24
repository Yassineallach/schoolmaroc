class_name BenchTop
extends Control
## The wood under a page and the things lying on it. A bench tells islands apart. Under a pane
## the air moves too: a branch sways in the light, or a candle burns, and dust drifts by.

const WOOD := preload("res://assets/bench/wood.png")
const GRAIN := preload("res://assets/bench/board.png")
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
## Wood in shadow and in light, the board under the pane, then what lies about, the most telling
## thing first.
const SCENES: Array[Dictionary] = [
	{"dark": Color("1c120c"), "pale": Color("6b472d"), "face": Color("e6bf8a"), "props": ["offcuts", "cutter", "coil"]},  # the player's own workshop
	{"dark": Color("1d140d"), "pale": Color("715033"), "face": Color("e8c288"), "props": ["leaves", "coil", "offcuts"]},
	{"dark": Color("20100d"), "pale": Color("70392a"), "face": Color("e4b08a"), "props": ["rose", "petals", "slivers"]},
	{"dark": Color("16171a"), "pale": Color("565550"), "face": Color("d9c4a0"), "props": ["stones", "feather", "nails"]},
	{"dark": Color("150e0d"), "pale": Color("503328"), "face": Color("d8ac7c"), "props": ["dividers", "key", "slivers"]},
	{"dark": Color("0e131a"), "pale": Color("38465a"), "face": Color("d6b896"), "props": ["candle", "pencil", "dividers"]},
	{"dark": Color("160c10"), "pale": Color("4d2a2f"), "face": Color("d7a587"), "props": ["candle", "iron", "key"]},
]

## The bench of each island. The first six have their own, later ones go back to them.
const SCENE_OF: Array[int] = [1, 2, 3, 4, 5, 6, 1, 2, 4, 5, 3, 1, 2, 4, 3, 5, 3, 6, 5, 2, 1, 3, 5, 4, 1, 5, 3, 4, 5, 1, 6, 3, 2, 5, 4, 3, 5, 6, 4, 6]

## The knife lies at the edge of the board by the words, the brush at the other one.
const KNIFE := preload("res://assets/bench/knife.png")
const BRUSH := preload("res://assets/bench/brush.png")
const GRID := 20.0  # the bench is searched for free places in squares of this size
const SPECKS := 22
const WICK := Vector2(-3, -8)  # from the middle of the picture of the candle
const TURNS: Array[float] = [0.18, -0.24, 0.1]

var scene := 0
var _spots := {}  # name -> [middle, scale]
var _by_edge: Array = []  # [picture, middle, scale, turn]
var _wood: ColorRect
var _props: Control
var _air: ColorRect  # null on a bench where nothing moves
var _specks: Control
var _dust: Array[Dictionary] = []
var _clock := 0.0


func _init(island := -1, alive := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_wood = ColorRect.new()
	_wood.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wood.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wood.material = ShaderMaterial.new()
	_wood.material.shader = preload("res://assets/shaders/bench.gdshader")
	_wood.material.set_shader_parameter("wood", WOOD)
	_wood.material.set_shader_parameter("grain", GRAIN)
	add_child(_wood)
	_props = Control.new()
	_props.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_props.set_anchors_preset(Control.PRESET_FULL_RECT)
	_props.draw.connect(_draw_props)
	add_child(_props)
	if alive:
		_breathe()
	resized.connect(func() -> void:
		set_uniform("extent", size)
		_light_air())
	dress(island)


func _breathe() -> void:
	_air = ColorRect.new()
	_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.set_anchors_preset(Control.PRESET_FULL_RECT)
	_air.material = ShaderMaterial.new()
	_air.material.shader = preload("res://assets/shaders/bench_air.gdshader")
	_air.material.set_shader_parameter("twigs", preload("res://assets/bench/twigs.png"))
	add_child(_air)
	_specks = Control.new()
	_specks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_specks.set_anchors_preset(Control.PRESET_FULL_RECT)
	_specks.draw.connect(_draw_specks)
	add_child(_specks)
	for _i in SPECKS:
		_dust.append({"p": Vector2(randf(), randf()), "v": Vector2(randf_range(4, 11), randf_range(-5, 3)),
				"beat": randf_range(0.35, 0.8), "phase": randf() * TAU, "r": randf_range(1.3, 2.7)})


func _process(dt: float) -> void:
	if _air == null or Motion.still() or not is_visible_in_tree():
		return
	_clock += dt
	_air.material.set_shader_parameter("clock", _clock)
	_specks.queue_redraw()


func _by_candle() -> bool:
	return "candle" in SCENES[scene].props


## Where the wick is. A candle that finds no place on the bench stands just past its corner.
func _wick() -> Vector2:
	if not _spots.has("candle"):
		return Vector2(-0.03, -0.05) * size
	var turn := TURNS[SCENES[scene].props.find("candle")]
	return _spots["candle"][0] + WICK.rotated(turn) * float(_spots["candle"][1])


func _light_air() -> void:
	if _air == null:
		return
	var m: ShaderMaterial = _air.material
	m.set_shader_parameter("extent", size)
	m.set_shader_parameter("over", 0.0 if Save.settings.left_handed else 1.0)  # over the wood below the rules
	var reach := size.y * (0.62 if _spots.has("candle") else 0.95)
	m.set_shader_parameter("candle", Vector4(_wick().x, _wick().y, reach, 0) if _by_candle() else Vector4.ZERO)
	_specks.queue_redraw()


## Dust that catches the light now and then, and the flame of the candle.
func _draw_specks() -> void:
	if not Motion.still():
		var room := size + Vector2(20, 20)
		for d in _dust:
			var at: Vector2 = (d.p * room + d.v * _clock + Vector2(0, 5.0 * sin(_clock * 0.7 + d.phase))).posmodv(room) - Vector2(10, 10)
			var seen := sin(_clock * d.beat + d.phase) - 0.25
			if seen > 0:
				_specks.draw_circle(at, d.r, Color(1.0, 0.9, 0.7, 0.55 * seen), true, -1, true)
	if _by_candle() and _spots.has("candle"):
		var by: float = _spots["candle"][1]
		var lean := 0.0 if Motion.still() else 0.5 * sin(_clock * 5.3) + 0.3 * sin(_clock * 8.9 + 1.0)
		for part: Array in [[Color("c9551a"), 1.0], [Color("f7a62f"), 0.78], [Color("fff0b8"), 0.46]]:
			var shape := PackedVector2Array()
			for k in 25:
				var t := k / 24.0 * TAU
				var y := -cos(t)  # -1 at the tip
				var x := sin(t) * (0.5 + 0.28 * y)
				var high: float = (34.0 + 2.5 * lean) * part[1]
				shape.append(_wick() + Vector2(x * 24.0 * part[1] + lean * 4.0 * pow((1.0 - y) / 2.0, 2) * part[1], (y - 0.75) * high * 0.5) * by)
			_specks.draw_colored_polygon(shape, part[0])


func set_uniform(key: String, value: Variant) -> void:
	(_wood.material as ShaderMaterial).set_shader_parameter(key, value)


func dress(island: int) -> void:
	scene = SCENE_OF[island] if island >= 0 else 0
	for tone in ["dark", "pale", "face"]:
		var c: Color = SCENES[scene][tone]
		set_uniform(tone, Vector3(c.r, c.g, c.b))
	_spots.clear()
	_props.queue_redraw()
	_light_air()


## The island round the board: a soft picture, or the colours of its sky without one.
func look_out(picture: Texture2D, sky: Dictionary) -> void:
	set_uniform("island", picture)
	set_uniform("seen", 1.0 if picture else 0.0)
	for key: String in ["top", "low"]:
		var c := Color(sky[key])
		set_uniform(key, Vector3(c.r, c.g, c.b))
	set_uniform("words", -1.0 if Save.settings.left_handed else 1.0)
	set_uniform("shade", Vector2(0.3, 0.2) if Save.settings.high_contrast else Vector2(0.56, 0.40))
	set_uniform("open", 1.0)


## "r" is the pane, "slab" the board it lies on.
func light_from(r: Rect2, slab: Rect2) -> void:
	set_uniform("slab", Vector4(slab.position.x, slab.position.y, slab.size.x, slab.size.y))
	set_uniform("light_at", r.get_center())
	set_uniform("pane", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	if _air:
		_air.material.set_shader_parameter("wood", Vector2(slab.position.x, slab.end.x))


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
	_light_air()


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


## Lays the two tools into the strips between the glass and what stands beside the board. Each
## strip is [left, right], and "words" says which one the knife goes to.
func lay_tools(strips: Array[Vector2], words: int) -> void:
	_by_edge.clear()
	for k in 2:
		var room := strips[k].y - strips[k].x
		if room < 46:
			continue
		var side := -1.0 if k == 0 else 1.0
		var middle := Vector2((strips[k].x + strips[k].y) / 2, size.y * (0.6 if k == words else 0.36))
		_by_edge.append([KNIFE if k == words else BRUSH, middle, clampf(room / 62, 0.8, 1.08), side * (0.03 if k == words else 0.05)])
	_props.queue_redraw()


func _draw_props() -> void:
	for t: Array in _by_edge:
		var s: Vector2 = t[0].get_size() / 2 * t[2]
		_props.draw_set_transform(t[1], t[3])
		_props.draw_texture_rect(t[0], Rect2(-s / 2, s), false)
	for id: String in _spots:
		var t: Texture2D = PROPS[id]
		var s := t.get_size() / 2 * float(_spots[id][1])
		_props.draw_set_transform(_spots[id][0], TURNS[SCENES[scene].props.find(id)])
		_props.draw_texture_rect(t, Rect2(-s / 2, s), false)
	_props.draw_set_transform(Vector2.ZERO)
