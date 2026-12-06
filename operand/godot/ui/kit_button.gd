## The game's button. On top of Button:
## - taps closer than DEBOUNCE seconds apart count once (no double Submit / double Buy);
## - one_press buttons work once and then ignore taps until the screen is rebuilt;
## - arm(seconds) keeps a button unusable for a moment while a fill sweeps across it,
##   so a tap meant for the previous screen cannot hit it by accident.
## - after a press it keeps its pressed look for HOLD_PRESSED seconds: a quick tap on a phone
##   can begin and end within one frame and would otherwise never be seen going down.
extends Button

const DEBOUNCE := 0.1
const HOLD_PRESSED := 0.1

var one_press := false
var _last := -10.0
var _used := false
var _arm_left := 0.0
var _arm_total := 0.0
var _hold_left := 0.0
var _saved := {}                # normal / hover styles while the pressed look is held


func _init() -> void:
	# Connected first, so it runs before any handler a screen adds.
	pressed.connect(_on_own_press)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var now := Time.get_ticks_msec() / 1000.0
		if _used or _arm_left > 0.0 or now - _last < DEBOUNCE:
			accept_event()


func _on_own_press() -> void:
	_last = Time.get_ticks_msec() / 1000.0
	if one_press:
		_used = true
	_hold_pressed()


## Shows the pressed style in place of the normal and hover ones for HOLD_PRESSED seconds.
func _hold_pressed() -> void:
	var pressed := get_theme_stylebox("pressed")
	if pressed == null:
		return
	if _saved.is_empty():
		for st in ["normal", "hover"]:
			_saved[st] = get_theme_stylebox(st)
			add_theme_stylebox_override(st, pressed)
	_hold_left = HOLD_PRESSED
	set_process(true)


func is_holding_pressed() -> bool:
	return _hold_left > 0.0


## Blocks taps for `seconds` while a lighter fill grows from left to right.
func arm(seconds: float) -> void:
	_arm_total = maxf(seconds, 0.01)
	_arm_left = _arm_total
	set_process(true)
	queue_redraw()


func _process(dt: float) -> void:
	if _hold_left > 0.0:
		_hold_left = maxf(_hold_left - dt, 0.0)
		if _hold_left <= 0.0:
			for st in _saved:
				add_theme_stylebox_override(st, _saved[st])
			_saved = {}
	if _arm_left > 0.0:
		_arm_left = maxf(_arm_left - dt, 0.0)
		queue_redraw()
	if _arm_left <= 0.0 and _hold_left <= 0.0:
		set_process(false)


func is_armed() -> bool:
	return _arm_left > 0.0


func _draw() -> void:
	if _arm_left <= 0.0:
		return
	# Grey over the whole button, the colour coming back from the left as time runs out.
	var f := 1.0 - _arm_left / _arm_total
	var r := Rect2(Vector2(size.x * f, 0), Vector2(size.x * (1.0 - f), size.y - 5))
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.2, 0.22, 0.26, 0.7)
	s.set_corner_radius_all(10)
	draw_style_box(s, r)
