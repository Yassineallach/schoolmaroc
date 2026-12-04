## A drag slider: dark rounded track with a coloured fill and the value in a coloured box on
## the right. Tap anywhere on the track or drag along it. `changed` fires while dragging
## (for live feedback such as volume), `released` once the finger lifts (to save).
extends Control

signal changed(value: int)
signal released(value: int)

const BOX_W := 84.0

var value := 50
var min_value := 0
var max_value := 100
var colour := Color("fe5f55")
var _drag := false


func _init() -> void:
	custom_minimum_size = Vector2(380, 48)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


func _track() -> Rect2:
	return Rect2(0, 6, size.x - BOX_W - 10, size.y - 12)


func _draw() -> void:
	var track := _track()
	draw_style_box(_sb(Color(0, 0, 0, 0.55)), track)
	var f := float(value - min_value) / float(max(max_value - min_value, 1))
	if f > 0.0:
		draw_style_box(_sb(colour), Rect2(track.position, Vector2(maxf(track.size.x * f, 18.0), track.size.y)))
	var box := Rect2(size.x - BOX_W, 0, BOX_W, size.y)
	var bs := _sb(colour)
	bs.border_width_bottom = 4
	bs.border_color = colour.darkened(0.38)
	draw_style_box(bs, box)
	var font := get_theme_font("font", "Label")
	var fs := 24
	var txt := str(value)
	var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(font, Vector2(box.get_center().x - w / 2.0, box.get_center().y + fs * 0.35), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)


func _sb(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(8)
	return s


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_drag = true
			_set_from(e.position.x)
		elif _drag:
			_drag = false
			released.emit(value)
		accept_event()
	elif e is InputEventMouseMotion and _drag:
		_set_from(e.position.x)
		accept_event()


## Sets the value from a position along the track (clamped to the range).
func _set_from(x: float) -> void:
	var track := _track()
	var f := clampf((x - track.position.x) / maxf(track.size.x, 1.0), 0.0, 1.0)
	set_value(roundi(lerpf(min_value, max_value, f)))


func set_value(v: int) -> void:
	v = clampi(v, min_value, max_value)
	if v == value:
		return
	value = v
	queue_redraw()
	changed.emit(value)
