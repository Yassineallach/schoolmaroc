class_name Feel
extends RefCounted
## How one button feels: it swells a little under the mouse, is pressed flat by a finger and springs
## back past its shape, shakes its head while it is switched off, and may breathe when it is the way on.
## Only its picture moves, not the area to touch.

const REST := 4.2  # seconds between two breaths
const WARM := 0.09  # how much brighter a breath is

static var by_mouse := false  # the last pointer was a mouse, which can hover

var _b: BaseButton
var _down := 0.0
var _over := 0.0
var _breath := 0.0
var _runs := {}  # name of a part -> the tween that moves it


func _init(b: BaseButton) -> void:
	_b = b
	b.offset_transform_enabled = true
	b.offset_transform_visual_only = true
	b.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	b.button_down.connect(_press)
	b.button_up.connect(_release)
	b.mouse_entered.connect(_hover.bind(true))
	b.mouse_exited.connect(_hover.bind(false))
	b.gui_input.connect(_try)


func _run(part: String, id: String, step: Callable) -> void:
	if not _b.is_inside_tree() or Motion.secs(id) <= 0:
		return
	if _runs.has(part) and _runs[part]:
		_runs[part].kill()
	_runs[part] = Motion.play(_b, id, step)


func _press() -> void:
	var from := _down
	_run("down", "press", func(k: float) -> void:
		_down = lerpf(from, 1.0, k)
		_show())


func _release() -> void:
	var from := _down
	_run("down", "release", func(k: float) -> void:
		_down = from * Motion.spring(k)
		_show())


func _hover(on: bool) -> void:
	if on and (not by_mouse or _b.disabled):
		return
	var from := _over
	_run("over", "hover", func(k: float) -> void:
		_over = lerpf(from, 1.0 if on else 0.0, k)
		_show())


func _try(event: InputEvent) -> void:
	if _b.disabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Sound.play("deny", 1.3, -9.0)
		refuse()


func refuse() -> void:
	_run("no", "no", func(k: float) -> void: _b.offset_transform_position.x = 11.0 * Motion.swing(k))


## One slow breath now and then, as long as nobody is at the button.
func breathe() -> void:
	if _runs.has("breath") or not _b.is_inside_tree():
		return
	var t := _b.create_tween().set_loops()
	t.tween_interval(REST)
	t.tween_method(func(k: float) -> void:
		_breath = 0.0 if Motion.still() or _over > 0 or _down != 0 or _b.disabled else sin(PI * k)
		_b.self_modulate = Color.WHITE * (1.0 + WARM * _breath)
		_b.self_modulate.a = 1.0
		_show(), 0.0, 1.0, Motion.TABLE.breath[0])
	_runs["breath"] = t


## Large buttons change by as many pixels as small ones, or a row as wide as the page would leap.
func _show() -> void:
	var s := _b.size.max(Vector2.ONE)
	var flat := Vector2(minf(0.03, 7.0 / s.x), minf(0.09, 9.0 / s.y)) * _down
	var grown := minf(0.045, 11.0 / maxf(s.x, s.y)) * (_over + 0.7 * _breath)
	_b.offset_transform_scale = (Vector2.ONE - flat) * (1.0 + grown)
