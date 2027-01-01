class_name Motes
extends Control
## Lights that fly from one place on the screen to another, such as from a great window to the
## count of its panes. The first to arrive brings the news.

const MOST := 9
const TAIL := 5  # bits to a tail
const GAP := 0.045  # seconds between one and the next

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _colour := Color.WHITE
var _clock := 0.0
var _home := 0  # how many have arrived
var _arrive := Callable()
var _bows := PackedFloat32Array()  # how far each swings out on its way
var _flying := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


func _ready() -> void:
	set_process(_flying)  # a node starts to process as it enters the tree


func fly(from: Vector2, to: Vector2, colour: Color, arrive: Callable) -> void:
	finish()
	if Motion.still():
		arrive.call()
		return
	_from = from
	_to = to
	_colour = colour
	_arrive = arrive
	_clock = 0.0
	_home = 0
	_flying = true
	_bows.resize(MOST)
	for k in MOST:
		_bows[k] = randf_range(-0.32, 0.32)
	set_process(true)


## The news at once, for a touch that does not wait.
func finish() -> void:
	if not _flying:
		return
	_flying = false
	set_process(false)
	queue_redraw()
	if _home == 0:
		_arrive.call()


func _process(dt: float) -> void:
	_clock += dt
	while _home < MOST and _clock >= _home * GAP + Motion.secs("collect"):
		_home += 1
		if _home == 1:
			_arrive.call()
		if _home % 3 == 1:
			Sound.clink(4 + _home / 3, -11.0)
	if _home == MOST:
		_flying = false
		set_process(false)
	queue_redraw()


func _spot(k: int, t: float) -> Vector2:
	# They linger at first, then are drawn in.
	var way := t * t * (1.6 - 0.6 * t)
	var side := (_to - _from).orthogonal() * _bows[k] * sin(PI * way)
	return _from.lerp(_to, way) + side + Vector2.from_angle(k * 2.4) * 46.0 * sin(PI * minf(1.0, t * 1.4)) * (1.0 - way)


func _draw() -> void:
	if not _flying:
		return
	var core := _colour.lerp(Color("fff3d6"), 0.75)
	for k in range(_home, MOST):
		var t := (_clock - k * GAP) / Motion.secs("collect")
		if t <= 0:
			continue
		var r := 9.0 * minf(1.0, t * 5.0) * (1.0 - 0.3 * t)
		var back := PackedVector2Array()
		for j in TAIL + 1:
			back.append(_spot(k, maxf(0.0, t - 0.16 * j / TAIL)))
		for j in TAIL:
			var left := 1.0 - float(j) / TAIL
			draw_line(back[j], back[j + 1], Color(_colour.lerp(Color.WHITE, 0.25 * left), 0.55 * left), r * 1.3 * left)
		_glow(back[0], r * 3.4, Color(_colour, 0.6))
		_glow(back[0], r * 1.3, core)


func _glow(at: Vector2, r: float, c: Color) -> void:
	draw_texture_rect(Show.spark(), Rect2(at - Vector2.ONE * r, Vector2.ONE * r * 2), false, c)
