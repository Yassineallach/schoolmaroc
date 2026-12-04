## The game's button. On top of Button:
## - taps closer than DEBOUNCE seconds apart count once (no double Submit / double Buy);
## - one_press buttons work once and then ignore taps until the screen is rebuilt;
## - arm(seconds) keeps a button unusable for a moment while a fill sweeps across it,
##   so a tap meant for the previous screen cannot hit it by accident.
extends Button

const DEBOUNCE := 0.1

var one_press := false
var _last := -10.0
var _used := false
var _arm_left := 0.0
var _arm_total := 0.0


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


## Blocks taps for `seconds` while a lighter fill grows from left to right.
func arm(seconds: float) -> void:
	_arm_total = maxf(seconds, 0.01)
	_arm_left = _arm_total
	set_process(true)
	queue_redraw()


func _process(dt: float) -> void:
	if _arm_left <= 0.0:
		set_process(false)
		return
	_arm_left = maxf(_arm_left - dt, 0.0)
	queue_redraw()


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
